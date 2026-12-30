"""Model check every concatenation of successful guarded routines. This
requires the separate mathematical proof that the active pair obeys guards.
Fork contacts alone determine commits. Sorter/relay delays are arbitrary."""
def inspect(k):
    # Ordinary red reads 0^k 1^k in cyclic order. Checkpoint reads 1^k.
    start=(0,0,0) # mask, witness next (-1 dead), red position
    g={}; path={start:()};todo=[start]
    for v in todo:
        bits,w,p=v
        e=[]
        if w>=0:
            t=-1 if bits>>w & 1 else (w+1)%k
            e.append(('w'+str(w),(bits^(1<<w),t,p)))
        for j in ((0,k) if p==0 else (p,)):
            i=j%k
            if (bits>>i & 1)==j//k:
                label='checkpoint' if p==0 and j==k else 'r'+str(j)
                e.append((label,(bits^(1<<i),w,(j+1)%(2*k))))
        g[v]=e
        for l,y in e:
            if y not in path: path[y]=path[v]+(l,); todo.append(y)
    def cycles(remove):
        E={v:[(l,y) for l,y in e if not(remove and l=='checkpoint')] for v,e in g.items()}
        R={v:{v}|{y for l,y in e} for v,e in E.items()}
        for z in E:
            for x in E:
                if z in R[x]:R[x]|=R[z]
        out=set()
        for x in E:
            s=frozenset(y for y in R[x] if x in R[y])
            labels={l for v in s for l,y in E[v] if y in s}
            red=any(not l.startswith('w') for l in labels)
            witness=x[1]<0 or any(l.startswith('w') for l in labels)
            if red and witness:out.add(s)
        return out
    assert cycles(False)
    bad=cycles(True)
    assert bool(bad)==(k==1)
    print(k,'fork(s), reachable states',len(g),'edges',sum(map(len,g.values())),
          'fair SCCs after deleting future checkpoints',len(bad))
    if bad:
        print('Negative control: path to ordinary fair cycle',min((path[x] for s in bad for x in s),key=len))
if __name__=='__main__':
    if not __debug__:raise RuntimeError('Assertions required')
    for k in (1,2):inspect(k)
