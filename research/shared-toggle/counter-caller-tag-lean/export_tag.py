"""Export the exact bus(2,3), and check all four embedded uses."""
from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path
import argparse
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "conditional-writeback"))
with redirect_stdout(StringIO()):
    from bus import bus, link
    from kernel import Network
    from probe import compile

EXIT = ("r00", "r01", "r10", "r11", "f0", "f1", "f2")
ENTRY = (".read .zero", ".read .positive", ".arm", ".clear .zero", ".clear .positive")

def index(site):
    return int(site.rsplit(".",1)[1])

def position(loc):
    if isinstance(loc,str):
        return 64 + EXIT.index(loc)
    return 2 * index(loc[0]) + (0 if loc[1] == "line" else 1)

def compile_tag(mark):
    g = Network({}, {})
    reads, blind = bus(g, "T", mark, 2, 3)
    for lane, (_, exits) in enumerate(reads):
        for old, out in enumerate(exits):
            g.join(out, f"r{lane}{old}")
    for j, path in enumerate(blind):
        link(g,path,f"f{j}")
    assert g.count == 32 and len(g.wires) == 96
    return g, [entry for entry,_ in reads+blind]

G, entries = compile_tag(False)
assert compile_tag(True)[0].wires == G.wires
archived, reqs, _, _ = compile((False,False))
edge_count = 0
memory_gen = Network({}, {})
mem_reads, mem_writes = bus(memory_gen,"M",False,2,2)
assert memory_gen.count == 28

def translated(loc, offset):
    return (index(loc[0]) + offset, loc[1])
for caller in range(2):
    for addr in range(2):
        lbl = f"T{caller}{addr}"
        cells = [site for site in archived.bits if site.startswith(lbl+".")]
        first = index(cells[0])
        assert len(cells) == len(G.bits)
        rel = {index(site)-first:site for site in cells}
        assert index(reqs[2*caller+addr][0]) == first + index(entries[2][0])
        for (site, out), dest in G.wires.items():
            real_dest = archived.wires[rel[index(site)],out]
            if isinstance(dest,str):
                pair_number = 2*caller + addr
                if dest in ("r00", "r10"):
                    lane = 0 if dest == "r00" else 1
                    expect = "NO_TAG" if pair_number == 3 else translated(entries[lane],first+32)
                elif dest == "r01":
                    expect = translated(mem_writes[caller][0],28*addr)
                elif dest == "r11":
                    expect = translated(entries[4],first)
                elif dest == "f0":
                    expect = translated(mem_reads[caller][0],28*addr)
                else:
                    expect = f"caller{caller}:old{0 if dest == 'f1' else 1}"
                assert (translated(real_dest,0) if isinstance(real_dest,tuple) else real_dest) == expect
            else:
                assert real_dest == (rel[index(dest[0])],dest[1])
                edge_count += 1
        assert all(archived.bits[rel[index(site)]] == bit for site,bit in G.bits.items())
assert edge_count == 4 * (96 - 7)

parser = argparse.ArgumentParser()
parser.add_argument("mode", choices=("wiring","trace"))
args = parser.parse_args()

def tree(targets, lo, hi, level):
    indent = " " * level
    if hi-lo <= 3:
        reduction = str(targets[hi-1])
        for i in range(hi-2,lo-1,-1):
            reduction = f"if i == {i} then {targets[i]} else {reduction}"
        print(indent + reduction)
    else:
        mid = (hi+lo)//2
        print(indent + f"if i < {mid} then")
        tree(targets,lo,mid,level+2)
        print(indent + "else")
        tree(targets,mid,hi,level+2)

if args.mode == "wiring":
    print("/- Generated from the archived literal bus(2,3) primitive graph. -/")
    print("namespace UMC.CallerTag.Table")
    print("def entry : Array Nat := #[" + ", ".join(map(str,map(position,entries))) + "]")
    print("def destination (i : Nat) : Nat :=")
    print("  if i ≥ 96 then 71 else")
    terminals = [position(G.wires[(site,out)]) for site in G.bits for out in ("L",0,1)]
    tree(terminals,0,len(terminals),4)
    print("end UMC.CallerTag.Table")
else:
    print("/- Generated from the archived literal tag graph; all visits kernel-checked. -/")
    print("import CallerTag\n\nnamespace UMC.CallerTag\n\nset_option maxRecDepth 3500")
    for mark in (False,True):
        g, inputs = compile_tag(mark)
        for name, entry in zip(ENTRY, inputs):
            out, end, trace = g.execute(entry,g.bits)
            desc = ", ".join(f"({index(s)}, {str(p == 'switch').lower()}, {str(bool(b)).lower()})"
                             for s,p,b,_ in trace)
            print(f"example : observeTrace {len(trace)} (begin ({name}) {str(mark).lower()}) =")
            print(f"    [{desc}] := rfl")
            literal = sum(int(bit) << index(s) for s,bit in end.items())
            print(f"example : run {len(trace)} (begin ({name}) {str(mark).lower()}) =")
            print(f"    some ⟨{position(out)}, {literal}⟩ := rfl")
    print("\nend UMC.CallerTag")
