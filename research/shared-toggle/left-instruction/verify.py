import ast, json, sys
from pathlib import Path
fixture = Path(sys.argv[1]) / 'research/shared-toggle/minsky-parity/verify.py'
tree = ast.parse(fixture.read_text())
rules = dict((a,tuple(b.split())) for a,b in
             (s.split(':') for s in ast.literal_eval(next(x.value for x in tree.body
                if isinstance(x,ast.Assign) and getattr(x.targets[0],'id','')=='base_rules')).split(';')))
def encode(a,b): return ('A',)+('a',)*(2*a+1)+('B',)+('b',)*(2*b+1)
def decode(w):
    p = int(w[0][1])
    j = w.index('B'+str(p))
    assert all(x=='a'+str(p) for x in w[1:j])
    assert all(x=='b'+str(p) for x in w[j+1:])
    assert j%2==0 and (len(w)-j-1)%2==1
    return (j-2)//2,(len(w)-j-2)//2,p
def run(w):
    steps=0
    low=len(w)
    while w[0] not in ('A0','A1'):
        assert len(w)>=2 and steps<200
        w=w[2:]+rules[w[0]]
        steps+=1
        low=min(low,len(w))
    return decode(w),steps,low
def tape_oracle(l,r,write):
    tape={-1-i for i in range(l.bit_length()) if (l>>i)&1}
    tape|={1+i for i in range(r.bit_length()) if (r>>i)&1}
    if write: tape.add(0)
    head=-1
    read=int(head in tape)
    return (sum(2**(head-1-i) for i in tape if i<head),
            sum(2**(i-head-1) for i in tape if i>head),read)
assert rules['A']==('C','c')
n=0; mins=[]; parities=set()
for l in range(16):
    for r in range(16):
        (r1,l1,p),steps,low=run(encode(r,l))
        assert (l1,r1,p)==tape_oracle(l,r,0)
        assert steps==5*r+4*(l//2)+l%2+6
        parities.add(p); mins.append(low); n+=1
wrong=run(encode(1,0))[0]
expected=tape_oracle(1,0,0)
assert wrong!=(expected)
print(json.dumps(dict(cases=n,min_queue=min(mins),parities=sorted(parities),
   negative=dict(left=1,right=0,wrong=list(wrong),expected=list(expected))),sort_keys=True))
