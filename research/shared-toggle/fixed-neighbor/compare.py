"""Cross-check labelled connector model against Python flattening, no routes run."""
import hashlib,json,re,sys
from pathlib import Path
here=Path(__file__).resolve().parent
sys.path.insert(0,str(here.parent/'minsky-array'))
import experiment as old

data=json.loads((here.parent/'minsky-cell-lean'/'graph.json').read_bytes())
lines=(here/'Signed.lean').read_text()
fixed={int(p):(d,int(q)) for p,d,q in re.findall(r'\| (\d+) => (left|right) c (\d+)',lines)}
assert len(fixed)==9
halts=re.findall(r'\| (\d+) => \.terminal \.halt',lines)
assert len(halts)==1
halt_port=int(halts[0])
old.LO,old.HI=-1,1
_,python,_,_,C,inlets,_=old.compile_array({})
assert C==1666
def flat(addr, pos):
    # Lean: even=switch, odd=line. Python flat program: the converse.
    assert 0<=pos<2*C
    return 2*((addr-old.LO)*C)+(pos ^ 1)
assert inlets==[flat(old.LO,i) for i in data['entries']]
predicted=[]
for x in range(old.LO,old.HI+1):
    for outlets in data['wires']:
        for port in outlets:
            if port<2*C:
                predicted.append(flat(x,port))
            elif port==halt_port:
                predicted.append(-1)
            else:
                side,q=fixed[port]
                y=x+(1 if side=='right' else -1)
                predicted.append(-2 if y < old.LO else -3 if y>old.HI else
                                 flat(y,data['entries'][q]))
assert predicted==list(python)
wire_hash=hashlib.sha256(json.dumps(predicted,separators=(',',':')).encode()).hexdigest()
print(f'{len(predicted):,} exact equality checks on fixed wire destinations for [-1,1].')
print(f'Flat wire sequence SHA-256: {wire_hash}')
