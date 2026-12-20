import json,runpy,sys,ast
from pathlib import Path
root=Path(sys.argv[1])/'research/shared-toggle'
sys.path.insert(0,str(root/'minsky-array-terminal'))
from minsky import encode,TABLE
src=root/'linked-writes/probe.py'
m=ast.parse(src.read_text())
# Load unchanged fixed-program constructor, not prior replay's top-level trials.
assert isinstance(m.body[-1],ast.For)
m.body.pop()
ns={'__name__':'linked_constructor'}
exec(compile(m,str(src),'exec'),ns)
rules=ns['program'](False)
for p in ('E00','E01','E10','E11'):
    rules[p+':A']=('H','H','PAD')
    rules[p+':a']=('ONE','ONE')
    rules[p+':B']=('END','END')
for s in ('ONE','END','PAD'):
    rules[s]=(s,s)
rules={s:rules[s] for s in ('H','PAD','ONE','END',*(k for k in rules if k not in ('H','PAD','ONE','END')))}
code={s:i for i,s in enumerate(rules)}
production=tuple(None if p is None else tuple(code[s] for s in p) for p in rules.values())

def experiment(m,capacity):
    w=ns['word']('Q',1,2*m+1)
    wanted=('ONE','END') if m==0 else ('END',)
    trace=[w]
    while trace[-1][0]!='H':
        w=trace[-1]
        assert len(w)>=2 and len(trace)<30
        trace.append(w[2:]+rules[w[0]])
    w=trace[-1]
    assert w[:3]==('H','H','PAD') and w[3:]==tuple(x for s in wanted for x in (s,s))
    tape,h,q,prog,sizes=encode(production,tuple(code[s] for s in trace[0]))
    cap=max(tape)
    tape={i:x for i,x in tape.items() if x!='0'}
    frontier=len(prog)
    shaped=dict(zip(sizes,rules))
    prefix={i:x for i,x in enumerate(prog) if x!='0'}
    seen=[]
    for t in range(60_000_001):
        x=tape.get(h,'0')
        if q==2 and x=='y' and h>=frontier and not any(i<0 or frontier<=i<h for i in tape) and {i:x for i,x in tape.items() if i<frontier}==prefix:
            b=''.join(tape.get(i,'0') for i in range(h,max(tape)+1)).split('A')
            if all(len(j) in shaped and j=='y'*len(j) for j in b) and len(seen)<len(trace):
                got=tuple(shaped[len(j)] for j in b)
                if got!=trace[len(seen)]:
                    return dict(result='checkpoint-mismatch',m=m,capacity=capacity,t=t,got=got,seen=seen)
                seen.append(t)
        ins=TABLE[x][q-1]
        if ins is None:
            data=''.join(tape.get(i,'0') for i in range(frontier,max(tape)+1)).lstrip('0')
            labels=None
            for p in ('yAA','yA'):
                if not data.startswith(p) or not data.endswith('A'): continue
                blocks=data[len(p):-1].split('A')
                allowed={sizes[code[s]]:s for s in ('ONE','END','PAD')}
                if not all(len(b) in allowed and b=='y'*len(b) for b in blocks):continue
                labels=tuple(allowed[len(b)] for b in blocks)
                if labels[:2]==('PAD','PAD'):labels=labels[2:]
                if len(labels)%2 or labels[::2]!=labels[1::2]:labels=None
                else:labels=labels[::2]
                break
            return dict(result='halt-match' if labels==wanted and len(seen)==len(trace) else 'halt-mismatch',
                        m=m,capacity=capacity,t=t,decoded=labels,wanted=wanted,seen=seen,source=len(trace)-1,
                        halt=[h,q,x],tape=data)
        if t==60_000_000:break
        y,move,j=ins
        nh=h+(1 if move=='R' else -1)
        if capacity and not 0<=nh<=cap:
            return dict(result='capacity',m=m,t=t,head=h,next=nh,interval=[0,cap],seen=seen)
        if y=='0':tape.pop(h,None)
        else:tape[h]=y
        h=nh
        q=int(j)
    return dict(result='step-cap',m=m,capacity=capacity,seen=seen)

for m,c in ((0,True),(0,False),(1,False)):
    print(json.dumps(experiment(m,c),sort_keys=True),flush=True)
