#!/usr/bin/env python3
"""Finite tests of the nested-cone criterion with anonymous marbles and batch gates.

Run python3 check_batches.py. Python 3.10+, standard library, assertions enabled.
A block address is a tuple of child numbers. Each site is (threshold, cycle).
One firing consumes threshold chips and sends the entire batch to the selected
outlet. A destination is None (absorb), (-1,i) (parent), (0,i) (same block)
or (k,i) (child k, numbered from 1). The root is exceptional, with no parent.
"""
from itertools import product
from collections import Counter
from random import Random

def lever(a,b):return (1,(a,b))
def gate(a,m=2):return (m,(a,))

# A state is a mask of selected sites in one block. A witness of static
# nonreachability is a forward-closed subset disjoint from every sink.
def closed_automaton(k,root,tail):
    def needs(block):
        choices={}
        for mask in range(1<<len(block)):
            req={a:0 for a in range(-1,k+1)}
            legal=True
            for i,(_,outlets) in enumerate(block):
                if mask>>i&1:
                    for dest in outlets:
                        if dest is None:
                            legal=False
                            break
                        d,j=dest
                        req[d]|=1<<j
            if legal and not req[0]&~mask:choices[mask]=req
        return choices
    need=needs(tail)
    def pairs(parent,child):
        return {(a,b,z) for a,req in parent.items() for b in child
                if not need[b][-1]&~a for z in range(1,k+1) if not req[z]&~b}
    def viable(parent,p):
        a_z={(a,z) for a,b,z in p}
        return {a for a in parent if all((a,z) in a_z for z in range(1,k+1))}
    ok=set(need)
    while True:
        arcs=pairs(need,ok)
        new=viable(need,arcs)
        if new==ok:break
        ok=new
    root_need=needs(root)
    first=pairs(root_need,ok)
    layers={():viable(root_need,first)}
    def dead(address,i):
        if address not in layers:
            head,z=address[:-1],address[-1]
            if head not in layers:dead(head,0)
            p=first if not head else arcs
            layers[address]={b for a,b,y in p if a in layers[head] and y==z}
        return any(a>>i&1 for a in layers[address])
    return dead

def decide(root,tail,initial,dead,policy,rng):
    q=len(tail)
    held=Counter({((),i):v for i,v in enumerate(initial)})
    used=Counter()
    entries={}
    radius=0
    for step in range(20000):
        ready=[]
        for (a,i),cnt in held.items():
            if not cnt:continue
            if dead(a,i):return 'dead',step,radius
            if cnt>=(tail if a else root)[i][0]:ready.append((a,i))
        if not ready:return ('parked' if sum(held.values()) else 'all'),step,radius
        key=lambda v:(len(v[0]),v)
        if policy=='deep':v=max(ready,key=key)
        elif policy=='near':v=min(ready,key=key)
        else:v=rng.choice(ready)
        a,i=v
        size,wire=(tail if a else root)[i]
        target=wire[used[v]%len(wire)]
        used[v]+=1
        held[v]-=size
        if target is None:continue
        d,j=target
        if d==-1:
            assert a
            b=a[:-1]
        elif d==0:b=a
        else:b=a+(d,)
        held[b,j]+=size
        if d>0:
            radius=max(radius,len(b))
            inner=entries.setdefault(b,[0]*q)
            inner[j]+=size
            # A first comparison can only be caused by a new child entry.
            for r in range(1,len(b)):
                outer=entries[b[:r]]
                if all(x<=y for x,y in zip(outer,inner)):
                    return 'nested',step+1,radius
    raise AssertionError(('decision test exceeded harness cap',root,tail,initial,policy))

def direct(root,tail,initial,radius):
    # A different microstep implementation. Move one free chip at a time
    # into its site, storing partial batches and releasing full ones.
    queue=[((),i) for i,n in enumerate(initial) for _ in range(n)]
    phase={}
    rest={}
    seen=set()
    fires=0
    while queue:
        if len(seen)>=30000:raise AssertionError(('finite replay cap',root,tail,initial,radius))
        snapshot=(tuple(queue),frozenset(phase.items()),frozenset(rest.items()))
        if snapshot in seen:return 'cycle',fires
        seen.add(snapshot)
        v=queue.pop(0)
        a,i=v
        if len(a)>radius:return 'wall',fires
        m,cycle=(root if a==() else tail)[i]
        rest[v]=rest.get(v,0)+1
        if rest[v]<m:continue
        del rest[v]
        t=phase.get(v,0)
        dest=cycle[t]
        phase[v]=(t+1)%len(cycle)
        fires+=1
        if dest is not None:
            sign,j=dest
            if sign<0:b=a[:-1]
            elif not sign:b=a
            else:b=(*a,sign)
            queue.extend([(b,j)]*m)
    return ('parked' if rest else 'all'),fires

def rows(k,q):
    return (None,)+tuple(product(range(-1,k+1),range(q)))

def exhaustive(k):
    # Every ordered pair of rotor outlets and every barrel destination.
    # Both initial phases of the binary rotor occur amongst the ordered pairs.
    root=(lever((1,0),(k,1)),lever(None,None))
    for a,b,c in product(rows(k,2),repeat=3):
        yield k,root,(lever(a,b),gate(c)),[(n,0) for n in range(1,5)]

def random_suite():
    rnd=Random(19283)
    for _ in range(500):
        k=rnd.choice([1,2,3])
        r=rows(k,3)
        tail=(lever(rnd.choice(r),rnd.choice(r)),lever(rnd.choice(r),rnd.choice(r)),
              gate(rnd.choice(r),rnd.choice([2,3])))
        root=(lever((1,0),(k,1)),lever((1,2),None),gate(None))
        yield k,root,tail,[(2,1,0),(3,3,0)]

def check(label,suite):
    dice=Random(1089)
    stats=Counter()
    rmax=smax=0
    for k,root,tail,inputs in suite:
        dead=closed_automaton(k,root,tail)
        for init in inputs:
            runs=[decide(root,tail,init,dead,p,dice) for p in ('near','deep','random')]
            rmax=max(rmax,max(t[2] for t in runs))
            smax=max(smax,max(t[1] for t in runs))
            replay,n=direct(root,tail,init,max(4,2+max(t[2] for t in runs)))
            assert all((x=='all')==(replay=='all') for x,_,_ in runs),(k,root,tail,init,runs,replay)
            if replay=='all':
                assert all(t==n for _,t,_ in runs)
            stats['inputs']+=1
            stats['replay_'+replay]+=1
            for x,_,_ in runs:stats['verdict_'+x]+=1
    print(label,dict(sorted(stats.items())), 'max_depth',rmax,'max_firings',smax)

def one_is_enough():
    # Every site has a directed path back to root. An initial chip enters
    # successive virgin A sites, always taking the first, deeper branch.
    # A second root chip can nevertheless halt on the next root firing.
    root=(lever((1,0),None),)
    tail=(lever((1,0),(-1,0)),)
    dead=closed_automaton(1,root,tail)
    assert not any(dead((1,)*d,0) for d in range(8))
    assert decide(root,tail,(2,),dead,'deep',None)==('nested',2,2)
    # Prefix root -> A1, A1 -> A2, root -> terminal.
    assert root[0][1][1] is None
    print('Negative control: (1) <= (1) at depths 1,2. Another root chip can still halt.')

if __name__=='__main__':
    if not __debug__:raise RuntimeError('Enable Python assertions.')
    one_is_enough()
    check('All two-site unary tails',exhaustive(1))
    check('All two-site binary tree tails',exhaustive(2))
    check('Seeded three-site tails, arity 1 to 3',random_suite())
    print('PASS. Three policies per input. The independent FIFO replay tests finite prefixes only.')
