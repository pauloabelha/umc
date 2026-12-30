"""Two travelling marbles. Seven contacts per abstract call.
Test all linear extensions and compose on the spliced, finite controller.
"""
from itertools import combinations, product
from random import Random
from controller import Circuit

ORDERS = [tuple(int(i not in cs) for i in range(6))
          for cs in combinations(range(6), 3)]
def call(bits, entry, order):
    # At the chosen inlet a barrel releases both marbles. Three local
    # events per visitor are the entry sorter, a rotor and the outlet sorter.
    site=[('entry',entry),('entry',entry)]
    for color in order:
        pos=site[color]
        if pos[0]=='entry':
            site[color]=('lever',color ^ pos[1])
        elif pos[0]=='lever':
            i=pos[1]
            site[color]=('arm',i,bits[i])
            bits[i]^=1
        else:
            assert pos[0]=='arm'
            _,i,b=pos
            site[color]=('out',b if color==i else 2)
    assert site[0]==site[1] and site[0][0]=='out'
    return site[0][1]

def compiled():
    r=Random(1024)
    for w in (0,1):
        table=[[(1,1,1),(1,1,1)],[(w,-1,1),None]]
        c=Circuit(); c.compile(table,2)
        for k in range(3):
            physical=[[i,i] for i in c.encode(0,set())]
            port=c.launch[0]; steps=0
            while isinstance(port,int):
                i,s=divmod(port,2)
                order=ORDERS[0] if k==0 else ORDERS[-1] if k==1 else r.choice(ORDERS)
                out=call(physical[i],s,order)
                port=c.spliced[3*i+out]
                steps+=1
                assert steps<2000
            assert port==('halt',1)
            assert physical==[[i,i] for i in c.encode(0, {0,1} if w else {0})]
            assert steps==[1105,810][w]
        print('Writer',w,': 3 schedules each,',steps,'calls,',steps*7,'contacts up to final outlet pair')

def main():
    good=bad=0
    for b,s,order in product((0,1),(0,1),ORDERS):
        v=[b,b]
        assert call(v,s,order)==(2 if s else b) and v==[1-b]*2
        good+=1
        if s==0:
            try: call([b,1-b],s,order)
            except AssertionError: bad+=1
    assert (good,bad)==(80,40)
    print(good,'valid single calls.',bad,'unequal-copy reads split the pair.')
    n=0
    for b,a,s,u,v in product((0,1),(0,1),(0,1),ORDERS,ORDERS):
        bits=[b,b]
        assert call(bits,a,u)==(2 if a else b)
        assert call(bits,s,v)==(2 if s else 1-b)
        assert bits==[b,b]
        n+=1
    print(n,'two-call histories.')
    compiled()
if __name__=='__main__':
    if not __debug__: raise SystemExit("Run without -O")
    main()
