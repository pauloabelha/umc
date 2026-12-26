"""Independent replay of the printed worked examples, not a new universality proof."""
from pathlib import Path
from importlib.util import spec_from_file_location, module_from_spec
from collections import Counter
import re
HERE = Path(__file__).resolve().parent
ROOT = Path(__import__("os").environ.get("UMC_ROOT", HERE.parents[1]))
SHARED = ROOT / "research/shared-toggle"
TEX = (HERE / "STUDENT.tex").read_text().replace(r"\bottomrule", "\n")
def imported(name, path):
    spec = spec_from_file_location(name, path)
    mod = module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod
# Exact printed Minsky rows, compared against the independent Lean fixture.
fixture = (SHARED / "minsky-cell-lean/Fixture.lean").read_text().split("def initial")[0]
oracle = [tuple(map(int,x)) for x in re.findall(r"\((\d+),(\d+)\)", fixture)]
symbols = ["0","y","1","A"]
motions = ["L_1","L_2","L_3","L_4","L_7","R_2","R_5","R_6","R_7",r"\mathrm{halt}"]
printed = re.findall(r"^\$q_(\d)\$ & (.*?)\\\\$",TEX,re.M)
assert len(printed)==7 and len(oracle)==28
for j,(q,row) in enumerate(printed):
    assert int(q)==j+1
    expected = [f"${symbols[w]},{motions[m]}$" for m,w in oracle[4*j:4*j+4]]
    assert row.split(" & ") == expected, (q,row,expected)
print("Minsky: all 28 printed table entries match the Lean fixture.")
# Read the five exact Lean flag transactions using the independent replay.
flags = imported("flag_audit", SHARED / "universality/flag_audit.py")
init,wires,send,ask=flags.parse(SHARED / "universality/Flag.lean")
cases=[("SET",0,send,3332,1,18),
       ("ASK 0",0,ask[0],3333,0,10),("ASK 1",0,ask[1],3334,0,10),
       ("ASK 0",1,ask[0],3335,0,6),("ASK 1",1,ask[1],3336,0,6)]
for name,old,entry,exit_,new,cost in cases:
    route,out,bits=flags.trace(wires,entry,init[old])
    assert (out,bits,len(route))==(exit_,init[new],cost)
    label={3332:"E",3333:"M_0",3334:"M_1",3335:"H_0",3336:"H_1"}[out]
    printed_route=f"{name} & {old} & "+",".join(map(str,route))+f" & ${label}$"
    assert printed_route in TEX,printed_route
    print(f"Flag {name}, old {old}: {cost} room calls; complete restoration verified.")
# The exact through trace, against the project's independent local transition executor.
room=imported("replay",SHARED / "one-barrel/replay.py")
states=["BB000","XX000","CX000","BX010","BH010","BD011","BL111","BB111",
        "XX111","CX111","2X101","2H101","2B100"]
for a,b in zip(states,states[1:]):
    assert b in list(room.successors(a)), (a,b)
room.audit_path("T","B00",states[:11])
assert len(states)-1 == 12
for bit in "01":
    for phase,place in [("0","B"),("1","X"),("1","H")]:
        before=place+bit+"0"+phase
        for kind,entry in room.ENTRIES.items():
            for path in room.histories([entry+before]):
                room.audit_path(kind,before,path)
print("Room: displayed trace and every local history satisfy the event and debt contracts.")
# The right-move tag arithmetic, from the literal production family in Binary.lean.
# Old letters carry a fixed source key; new ones have the selected next key.
# This test uses only string rewrites; the expected next configuration is checked afterward.
def twopairs(a,p,n):return [a,p]*n
def block(a,u,n):return [a,"p"]+twopairs(u,"p",n)
def simulate(left,right,w):
    rule={
        "A":["C","p"]+["c","p"]*w,"a":["c","p","c","p"],
        "B":["S"],"b":["s"],"C":["D1","D0"],"c":["d1","d0"],
        "S":["T1","T0"],"s":["t1","t0"],
        "D1":["A1","p"],"D0":["p","A0","p"],
        "d1":["a1","p"],"d0":["a0","p"],
        "T1":["B1","p"],"T0":["B0","p"],
        "t1":["b1","p"],"t0":["b0","p"]
    }
    x=block("A","a",left)+block("B","b",right)
    bit=right%2
    target=block("A"+str(bit),"a"+str(bit),2*left+w)+block("B"+str(bit),"b"+str(bit),right//2)
    for k in range(10000):
        if x==target:
            assert k>0
            return k
        assert len(x)>=2 and x[0] in rule,(left,right,w,x)
        x=x[2:]+rule[x[0]]
    raise AssertionError("did not complete")
for left in range(11):
    for right in range(11):
        for write in range(2):
            simulate(left,right,write)
print("Tag: 242 literal right-move examples, including empty sides, both parity and write bits.")
# Counts and simple source examples from the printed prose.
assert sum((25,45,55)) == 125
assert 25+35==60
assert 65+75==140
assert (5//2,5%2,2*3)==(2,1,6)
assert 2*7*(6+14+3)+2*14*(13+28+7)==1666
print("Arithmetic: direct example and exercise costs, tape arithmetic and bank size checked.")
# New explanatory examples: arithmetic, balance and queue alignment.
for x in range(4):
    bit=x & 1
    after=x ^ 1
    if bit: after ^= 2
    assert after == (x+1)%4
    after=x ^ 1
    if not bit: after ^= 2
    assert after == (x-1)%4
for r in range(5):
    q=list('S'+'s'*r)+['D1','D0']
    while q[0] in ('S','s'):
        q=q[2:]
    assert q[0] == ('D1' if r%2 else 'D0'), (r,q)
for w in [0,1]:
    for n in range(8):
        q=list('Ap'+'ap'*n)
        rules={'A':list('Cp'+'cp'*w),'a':list('cpcp')}
        for _ in range(n+1):
            letter=q[0];q=q[2:]+rules[letter]
        assert q==list('Cp'+'cp'*(2*n+w))
# Tiny conservation example, external inputs (2,0).
for dep in [(2,1),(1,0),(1,1)]:
    dv,du=dep; iv=0; iu=(dv+1)//2
    held=(2-dv,iu-du);out=dv//2+du
    assert min(held)>=0 and sum(held)+out==2
print("New examples: ripple add/subtract, conservation, padded duplication and parity checked.")
