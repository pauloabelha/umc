"""Run the pinned bounded terminal example through only flattened wires."""
import json
from pathlib import Path
import resource
import sys
import time
import experiment as board
from minsky import encode, run
from terminal import H,B,C,compiled,decode,shadow,canonical

def main():
    plan=json.loads(Path(__file__).with_name("fixed-plan.json").read_text())
    board.LO,board.HI=plan["bounds"]
    board.LEAF_CAP=plan["leaf_cap"]
    cpu_cap=plan["cpu_seconds_cap"]
    resource.setrlimit(resource.RLIMIT_CPU,(cpu_cap,cpu_cap+1))
    rules=compiled((C,C),True)
    initial,head,q,prefix,codes=encode(rules,(H,B))
    before=time.process_time()
    got=board.execute(initial,head,q)
    elapsed=time.process_time()-before
    assert elapsed<=cpu_cap
    assert got["final_pos"]==-1 and got["matched_boundaries"]==plan["reference_steps"]+1
    assert list(got["terminal_witness"][2:5])==plan["reference_halt"]
    # Absolute origin is zero in the pinned finite inscription.
    actual=got["tape"][-board.LO:].rstrip("0")
    assert actual.startswith(prefix)
    assert decode(actual,len(prefix),codes)==canonical(shadow(rules))==(C,)
    source_log,source_steps,source_head,source_q,source_tape=run(rules,(H,B),60_000)
    assert source_steps==plan["reference_steps"] and source_head==210 and source_q==3
    assert source_tape==actual
    public={k:v for k,v in got.items() if k!="witness"}
    public.update(plan=plan,decoded=["C"],reference_checkpoints=len(source_log),
                  source_tape_exact_match=True,shadow_terminal=list(shadow(rules)))
    print(json.dumps(public,indent=2))
    print(f"array CPU seconds {elapsed:.3f}; peak process RSS {resource.getrusage(resource.RUSAGE_SELF).ru_maxrss} KiB",file=sys.stderr)

if __name__=="__main__":
    main()
