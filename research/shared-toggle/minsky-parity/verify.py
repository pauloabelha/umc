import sys,json
from pathlib import Path
sys.path.insert(0,str(Path(sys.argv[1])/'research/shared-toggle/minsky-array-terminal'))
from minsky import TABLE,encode
base_rules='A:C c;a:c c c c;B:S;b:s;C:D1 D0;c:d1 d0;S:T1 T0;s:t1 t0;D1:A1 a1;d1:a1 a1;D0:a0 A0 a0;d0:a0 a0;T1:B1 b1;t1:b1 b1;T0:B0 b0;t0:b0 b0'
rules=dict((k,tuple(v.split())) for k,v in (r.split(':') for r in base_rules.split(';')))
for a in 'A0 a0 B0 b0 A1 a1 B1 b1'.split():rules[a]=(a,a)
rules['H']=None
alphabet=tuple(rules)
number={a:i for i,a in enumerate(alphabet)}
indexed=tuple(None if p is None else tuple(number[a] for a in p) for p in rules.values())
for w,target,expected_ticks in (
 ('A a B b','A0 a0 B0 b0',[0,2062,6565,24717,69583,249316,476308]),
 ('A a B b b b','A1 a1 B1 b1',[0,2854,7861,14961,36157,85433,199235,425945])):
    word=tuple(w.split())
    finish=tuple(target.split())
    source=[word]
    while source[-1]!=finish:
        prev=source[-1]
        assert len(prev)>=2 and rules[prev[0]] is not None and len(source)<12
        source.append(prev[2:]+rules[prev[0]])
    tape,h,q,program,counts=encode(indexed,tuple(number[a] for a in word))
    tape={i:x for i,x in tape.items() if x!='0'}
    sizes=dict(zip(counts,alphabet))
    p=len(program)
    original={i:x for i,x in enumerate(program) if x!='0'}
    result=[]
    for t in range(600001):
        x=tape.get(h,'0')
        if q==2 and x=='y' and h>=p and not any(i<0 or p<=i<h for i in tape):
            if {i:x for i,x in tape.items() if i<p}==original:
                suffix=''.join(tape.get(i,'0') for i in range(h,max(tape)+1))
                blocks=suffix.split('A')
                if all(len(b) in sizes and b=='y'*len(b) for b in blocks):
                    decoded=tuple(sizes[len(b)] for b in blocks)
                    assert decoded==source[len(result)],(t,decoded,source[len(result)])
                    result.append([t,h,decoded])
                    if len(result)==len(source):
                        break
        cmd=TABLE[x][q-1]
        assert cmd is not None, ('early halt',t)
        y,d,n=cmd
        if y=='0': tape.pop(h,None)
        else: tape[h]=y
        h += 1 if d=='R' else -1
        q=int(n)
    assert [r[0] for r in result]==expected_ticks,result
    print(json.dumps(dict(input=word,results=result,prefix=p,min_source_length=min(map(len,source)))))
