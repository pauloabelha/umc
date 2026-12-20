"""Export fixed primitive graph independently of Lean fixtures."""
import sys,json,hashlib,re
from pathlib import Path
here=Path(__file__).resolve().parent
sys.path.insert(0,str(here.parent/'minsky-cell'))
from cell import compiler, ENC
g, entries, *_=compiler('0')
names=list(g.bits)
assert all(int(s.rsplit('.',1)[1])==i for i,s in enumerate(names))
exits=['L1','L2','L3','L4','L7','R2','R5','R6','R7','halt']
def encode(p):
    if isinstance(p,str): return 2*g.count+exits.index(p)
    node,port=p
    return 2*int(node.rsplit('.',1)[1])+{'switch':0,'line':1}[port]
w=[tuple(encode(g.wires[n,p]) for p in (0,1,'L')) for n in names]
bits=[]
for s in ENC:
    v=compiler(s)[0]
    assert v.wires==g.wires
    # Independently characterize the ready state by the original physical
    # provenance: main H/L pair agrees with its symbol bit; each duplicator
    # pair is solid (1). Do not use values from a run as the expected output.
    hi,lo=ENC[s]
    expected={n: (True if '.D.' in n else bool(hi if n.startswith('H.') else lo)) for n in names}
    assert set(n.split('.')[0] for n in names)=={'H','L'}
    assert expected==v.bits
    assert sum('.D.' not in n for n in names)==42
    bits.append(''.join(str(int(expected[n])) for n in names))
assert len(w)==1666 and all(0<=p<3342 for row in w for p in row)
assert len(entries)==7 and all(0<=encode(p)<3332 for p in entries)
receipt=json.loads(__import__('gzip').decompress((here.parent/'minsky-cell'/'receipts.json.gz').read_bytes()))
assert receipt['init_00']==g.bits
assert sorted(map(repr,receipt['wiring']))==sorted(map(repr,json.loads(json.dumps(list(g.wires.items())))))
assert receipt['inlets']==json.loads(json.dumps(entries))
# Cross-check the independent Lean fixture against prior Python single calls.
# The check cannot generate or change the Lean fixture.
oracle_src=(here/'Fixture.lean').read_text().split('def oracle',1)[1].split('def initial',1)[0]
oracle=[tuple(map(int,x)) for x in re.findall(r'\((\d+),(\d+)\)',oracle_src)]
observed={}
for row in receipt['cases']:
    if len(row['word'])==1:
        idx=(row['q']-1)*4+list(ENC).index(row['old'])
        assert idx not in observed
        observed[idx]=(exits.index(row['exit']),list(ENC).index(row['new']))
assert len(oracle)==28 and observed==dict(enumerate(oracle))
print('Checked independent oracle against all 28 prior Python singleton receipts.')
data=dict(sites=len(names),wires=w,entries=list(map(encode,entries)),symbols=list(ENC),bits=bits,exits=exits)
raw=(json.dumps(data,separators=(',',':'))+'\n').encode()
(here/'graph.json').write_bytes(raw)
print('graph SHA-256',hashlib.sha256(raw).hexdigest())
def nodes(a, leaf):
    if len(a)==1: return '.leaf '+leaf(a[0])
    m=len(a)//2
    return '.node ('+nodes(a[:m],leaf)+') ('+nodes(a[m:],leaf)+')'
# Pad to power of two so each test is a binary-indexed lookup independent of table.
n=2048
lines=['import Core']
def emit(name,typ,data,leaf):
    refs=[]
    for i in range(0,len(data),32):
        ref=f'{name}_chunk{i//32}'
        refs.append(ref)
        lines.append(f'def {ref} : Tree {typ} := '+nodes(data[i:i+32],leaf))
    def glue(xs):
        if len(xs)==1: return xs[0]
        h=len(xs)//2
        return '.node ('+glue(xs[:h])+') ('+glue(xs[h:])+')'
    lines.append(f'def {name} : Tree {typ} := '+glue(refs))
emit('wires','(Nat × Nat × Nat)',w+[(0,0,0)]*(n-len(w)),str)
lines.append('def inlets : Array Nat := #'+str(data['entries']))
for i,b in enumerate(bits):
    emit(f's{i}','Bool',[c=='1' for c in b]+[False]*(n-len(b)),lambda z:str(z).lower())
(here/'Graph.lean').write_text('\n'.join(lines)+'\n')
