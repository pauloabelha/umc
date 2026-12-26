"""Independent reachable-graph and sink-elimination checker for PROTOCOL.md.

Compare full stage counts for k=0,1, deterministically sample k=2, and replay
all fresh S/T survivors through arbitrary repeated calls and idle returns.
No C++ transition code or DFS is imported. The only shared input is the frozen
netlist enumeration and component laws in PROTOCOL.md.
"""
from collections import Counter, deque
from pathlib import Path
import argparse
import random
import subprocess

B,X,D = range(3)
IDLE = -1
HERE=Path(__file__).resolve().parent

def decode(k,index):
    n=3+k
    destinations=n+3
    index,discharge=divmod(index,destinations)
    w=[(discharge,discharge)]
    for _ in range(2+k):
        index,a=divmod(index,destinations)
        index,b=divmod(index,destinations)
        w.append((a,b))
    assert index==0
    return tuple(w)

def test(w,kind,h,bits,collect=False):
    n=len(w)
    old=bits&1
    start=(IDLE if kind==0 else D if kind==1 else B,h,bits,0)
    pending=deque([start]); parent={start:None}; graph={}; ends=set()
    def path(s):
        result=[]
        while s is not None:
            result.append(s)
            s=parent[s]
        return list(reversed(result))
    while pending:
        c,h,b,crossed=s=pending.popleft()
        if h>=n:
            return False,ends,("helper escaped",path(s))
        if c>=n:
            if kind==0 or c!=(n+old if kind==1 else n+2):
                return False,ends,("wrong control exit",path(s))
            if crossed!=1 or (b&1)==old:
                return False,ends,("missing data change",path(s))
            if collect:ends.add((h,b))
            graph[s]=[]
            continue
        if kind==0:
            if collect:ends.add((h,b))
            if h==B:
                graph[s]=[]
                continue
        children=[]
        if c==B and h==B:
            children.append((w[B][0],w[B][0],b,crossed))
        else:
            for who,at in enumerate((c,h)):
                if at in (IDLE,B):
                    continue
                bnew=b; seen=crossed
                if at==X:
                    dest=w[at][who]
                else:
                    if at==D:
                        if kind==0 or who!=kind-1 or crossed:
                            return False,ends,("bad data visit",path(s))
                        seen=1
                    pos=at-D
                    dest=w[at][(b>>pos)&1]
                    bnew=b^(1<<pos)
                children.append((dest,h,bnew,seen) if who==0 else (c,dest,bnew,seen))
        if not children:
            return False,ends,("deadlock",path(s))
        graph[s]=children
        for child in children:
            if child not in parent:
                parent[child]=s
                pending.append(child)
    # Every sink is a successful first exit (or a home idle helper); now prove
    # the reachable graph has no directed cycle by eliminating zero-in-degree vertices.
    indeg=Counter(child for ch in graph.values() for child in ch)
    todo=deque(s for s in graph if indeg[s]==0)
    count=0
    while todo:
        s=todo.popleft(); count+=1
        for child in graph[s]:
            indeg[child]-=1
            if indeg[child]==0:todo.append(child)
    if count!=len(graph):
        bad=next(s for s in graph if indeg[s]>0)
        return False,ends,("reachable cycle residual",path(bad))
    return True,ends,None

def classify(w):
    for kind in (1,2):
        for b in (0,1):
            ok,_,fail=test(w,kind,B,b)
            if not ok:return kind-1,fail
    pending=deque([(B,0),(B,1)])
    seen=set(pending); reach={s:[] for s in pending}
    while pending:
        h,b=pending.popleft()
        for kind in (0,1,2):
            ok,ends,fail=test(w,kind,h,b,True)
            if not ok:return 2,(reach[h,b],(h,b),kind,fail)
            for end in sorted(ends):
                if end not in seen:
                    seen.add(end)
                    reach[end]=reach[h,b]+[(h,b,kind,end)]
                    pending.append(end)
    return 3,None

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("binary")
    ap.add_argument("--full",action="store_true")
    args=ap.parse_args()
    for k in (0,1):
        total=(6+k)**(5+2*k)
        ids=range(total) if args.full else range(min(10000,total))
        counts=Counter(classify(decode(k,i))[0] for i in ids)
        print("independent k",k,"count",len(ids),"stages",[counts[i] for i in range(4)],flush=True)
        if args.full:
            raw=(HERE/"raw-results.txt").read_text().splitlines()
            start=next(j for j,line in enumerate(raw) if line.startswith(f"k {k} range"))
            rejected=[sum(map(int,line.split()[2:])) for line in raw[start+1:start+4]]
            expected=rejected+[int(raw[start].split()[-1])]
            assert [counts[i] for i in range(4)]==expected,(k,counts,expected)
    fresh=[int(line.split()[1]) for line in (HERE/"raw-results.txt").read_text().splitlines() if line.startswith("FRESH ")]
    ids=random.Random(20261224).sample(range(8**9),8192)+fresh
    data="\n".join(map(str,ids))+"\n"
    cpp=subprocess.run([args.binary,"2","--classify"],input=data,text=True,capture_output=True,check=True)
    observed=[tuple(map(int,line.split())) for line in cpp.stdout.splitlines()]
    for i,(j,stage) in zip(ids,observed,strict=True):
        assert i==j
        py,result=classify(decode(2,i))
        assert py==stage,(i,py,stage,result)
        if i in fresh:
            assert stage==2
            print("fresh-only netlist",i,"wires",decode(2,i),"failure",result,flush=True)
    print("independent k 2 sampled",len(ids),"classifications matched; fresh-only designs checked.",flush=True)

if __name__=="__main__":
    main()
