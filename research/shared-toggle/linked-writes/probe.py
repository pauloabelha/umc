import ast,json,sys
from pathlib import Path
root=Path(sys.argv[1])/'research/shared-toggle'
sys.path.insert(0,str(root/'minsky-array-terminal'))
from minsky import TABLE,encode
fixture = ast.parse((root/'minsky-parity/verify.py').read_text())
a=next(a for a in fixture.body if isinstance(a,ast.Assign) and isinstance(a.targets[0],ast.Name) and a.targets[0].id=='base_rules')
base=dict((k,tuple(v.split())) for k,v in (r.split(':') for r in ast.literal_eval(a.value).split(';')))

def program(swap):
    rules={}
    for namespace,bit,dest in [('Q',0,('Y','X') if swap else ('X','Y')),('X',1,('E00','E01')),('Y',0,('E10','E11'))]:
        def rename(token):
            return dest[int(token[1])]+':'+token[0] if token in ('A0','a0','B0','b0','A1','a1','B1','b1') else namespace+':'+token
        for h,body in base.items():
            rules[rename(h)]=tuple(map(rename, ('C','c','c','c') if bit and h=='A' else body))
    for n in ('E00','E01','E10','E11'):
        for s in 'AaBb':
            rules[n+':'+s]=(n+':'+s,)*2
    rules['H']=None
    return rules

def word(n,a,b):
    return tuple(n+':'+x for x in ['A']+['a']*a+['B']+['b']*b)

def run(swap,m,table):
    rules=program(swap)
    dest='X' if m==int(swap) else 'Y'
    start=word('Q',1,2*m+1)
    mid=word(dest,1,1)
    end=word('E00' if dest=='X' else 'E10',3 if dest=='X' else 1,1)
    split=6+m
    count=split+(8 if dest=='X' else 6)
    trace=[start]
    for i in range(count):
        w=trace[-1]
        assert len(w)>=2 and rules[w[0]] is not None
        trace.append(w[2:]+rules[w[0]])
    assert trace[split]==mid and trace[-1]==end
    assert mid not in trace[:split] and end not in trace[:-1]
    out=dict(swap=swap,m=m,tagSteps=count,split=split,minQueue=min(map(len,trace)),first=list(mid),second=list(end))
    if not table: return out
    index={head:i for i,head in enumerate(rules)}
    arr=tuple(None if p is None else tuple(map(index.__getitem__,p)) for p in rules.values())
    tape,h,q,prog,counts=encode(arr,tuple(map(index.__getitem__,start)))
    tape={i:x for i,x in tape.items() if x!='0'}
    shapes=dict(zip(counts,rules))
    p=len(prog)
    original={i:x for i,x in enumerate(prog) if x!='0'}
    obs=[]
    for tick in range(30_000_001):
        x=tape.get(h,'0')
        if q==2 and x=='y' and h>=p and not any(i<0 or p<=i<h for i in tape) and {i:x for i,x in tape.items() if i<p}==original:
            b=''.join(tape.get(i,'0') for i in range(h,max(tape)+1)).split('A')
            if all(len(j) in shapes and j=='y'*len(j) for j in b):
                decoded=tuple(shapes[len(j)] for j in b)
                if decoded!=trace[len(obs)]: return dict(out,table='mismatch',tick=tick,got=decoded,checkpoints=obs)
                obs.append(tick)
                if len(obs)==len(trace): return dict(out,table='second-reentry',moves=tick,checkpoints=obs)
        if tick==30_000_000: break
        c=TABLE[x][q-1]
        if c is None: return dict(out,table='halt-before-reentry',tick=tick,checkpoints=obs)
        y,d,j=c
        if y=='0': tape.pop(h,None)
        else: tape[h]=y
        h+=1 if d=='R' else -1
        q=int(j)
    return dict(out,table='step-cap',checkpoints=obs)

for swap,m,use_table in [(False,0,True),(False,1,True),(True,0,True),(True,1,False)]:
    print(json.dumps(run(swap,m,use_table),sort_keys=True),flush=True)
