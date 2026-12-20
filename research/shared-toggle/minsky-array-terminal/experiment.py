"""Static finite array and an independent source observer. No macro dispatch."""
from array import array
import hashlib
import json
import resource
import time
from cell import compiler
from minsky import encode,run,TABLE

# Pre-registered fixed finite signed interval and leaf-visit cap.
LO,HI = -8,64
LEAF_CAP = 4_000_000
RULES = ((1,), (1, 2), None)
WORD = (1,1,1)

def port(site, pin): return 2*site + (pin=="switch")

def compile_array(initial):
    graph, inlets, *_ = compiler("0")
    site_to_id = {name:i for i,name in enumerate(graph.bits)}
    C = graph.count
    inlets = [port(site_to_id[s], p) for s,p in inlets]
    # Each output has a fixed compiled neighbor or end terminal.
    # Markers annotate those same edges for observation only.
    wires = array("i",[-9]) * ((HI-LO+1)*C*3)
    marker = array("i",[-1]) * len(wires)
    states_by_symbol = {
        s:bytes(compiler(s)[0].bits.values()) for s in TABLE
    }
    bit = bytearray().join(states_by_symbol[initial.get(i,"0")] for i in range(LO,HI+1))
    witness = []
    for x in range(LO,HI+1):
        offset = (x-LO)*C
        for (s,out), dest in graph.wires.items():
            idx = 3*(offset+site_to_id[s]) + (2 if out=="L" else out)
            if isinstance(dest,tuple):
                to,p = dest
                wires[idx] = port(offset+site_to_id[to],p)
                continue
            if dest == "halt":
                wires[idx] = -1
                witness.append((x,x,3,"halt"))
            else:
                direction, state = dest
                state = int(state)
                y = x + (1 if direction=="R" else -1)
                if y < LO:
                    wires[idx] = -2
                    status = "left_overflow"
                elif y > HI:
                    wires[idx] = -3
                    status = "right_overflow"
                else:
                    wires[idx] = 2*((y-LO)*C) + inlets[state-1]
                    status = "step"
                witness.append((x,y,state,status))
            marker[idx] = len(witness)-1
    assert -9 not in wires
    return bit,wires,marker,witness,C,inlets,states_by_symbol

def execute(initial,head,q,cut=None):
    bit,wires,marker,witness,C,inlets,states = compile_array(initial)
    if cut is not None:
        index=cut
        wires[index] = -9
    start_port = 2*((head-LO)*C)+inlets[q-1]
    pos=start_port
    old_mem=dict(initial)
    records=[]
    seen_addresses={head}
    digest=hashlib.sha256()
    leaves=0
    # Flat evaluator. Only wires and primitive bits determine pos.
    while pos>=0:
        site,pin=divmod(pos,2)
        old=bit[site]
        edge=3*site+(old if pin else 2)
        bit[site]=1-old
        pos=wires[edge]
        leaves+=1
        if leaves>LEAF_CAP:
            raise RuntimeError(f"leaf cap: {leaves}; agreed boundaries {len(records)}; last {records[-1:]}")
        mark=marker[edge]
        if mark<0:
            continue
        # Read-only audit. No writes to evaluator state or pos below.
        x,y,r,status=witness[mark]
        assert x==head
        inst=TABLE[old_mem.get(head,"0")][q-1]
        old_symbol=old_mem.get(head,"0")
        if inst is None:
            target_status="halt"
            expected_y,expected_r=head,q
        else:
            written,move,next_q=inst
            expected_y=head+(1 if move=="R" else -1)
            expected_r=int(next_q)
            old_mem[head]=written
            target_status=("left_overflow" if expected_y<LO else
                           "right_overflow" if expected_y>HI else "step")
        assert (y,r,status)==(expected_y,expected_r,target_status)
        offset=(x-LO)*C
        new_symbol=old_mem.get(x,"0")
        assert bit[offset:offset+C]==states[new_symbol]
        record=(len(records)+1,leaves,x,q,old_symbol,y,r,new_symbol,status,edge)
        digest.update((repr(record)+"\n").encode())
        records.append(record)
        head,q=y,r
        seen_addresses.add(y)
    if cut is not None:
        assert pos==-9
    else:
        assert pos=={"halt":-1,"left_overflow":-2,"right_overflow":-3}[records[-1][-2]]
    expected=bytearray().join(states[old_mem.get(x,"0")] for x in range(LO,HI+1))
    assert bit==expected
    return dict(leaves=leaves,matched_boundaries=len(records),positions=[min(seen_addresses),max(seen_addresses)],
                final_pos=pos,terminal_witness=records[-1],trace_hash=digest.hexdigest(),
                tape="".join(old_mem.get(x,"0") for x in range(LO,HI+1)),
                primitive_sites=len(bit),fixed_wires=len(wires),
                witness=records)

def main():
    initial,head,q,_,_=encode(RULES,WORD)
    result=execute(initial,head,q)
    assert result["matched_boundaries"]==1930  # 1,929 moves then halt detection
    assert result["terminal_witness"][2:5]==(47,3,"0")
    assert result["final_pos"] == -1
    _, source_steps, source_head, source_q, source_tape = run(RULES,WORD,2000)
    assert (source_steps,source_head,source_q)==(1929,47,3)
    assert result["tape"][-LO: -LO+len(source_tape)]==source_tape
    # Left terminal: q1 blank moves left. Right terminal: q2 blank writes y,
    # moves right, and stops beyond the span with its write retained.
    left=execute({},LO,1)
    right=execute({},HI,2)
    assert left["final_pos"]==-2 and right["final_pos"]==-3
    assert left["tape"][0]=="0" and right["tape"][-1]=="y"
    # Cut only the actual first main-run fixed connector, not reference.
    first=result["witness"][0]
    cut=execute(initial,head,q,cut=first[-1])
    assert cut["matched_boundaries"]==1
    print(json.dumps(dict(bounds=[LO,HI],leaf_cap=LEAF_CAP,main=result,
                          left_overflow=left,right_overflow=right,cut=cut),separators=(",",":")))

if __name__=="__main__":
    main()
