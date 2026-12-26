#!/usr/bin/env python3
"""Compare critical moved declaration sources against the pre-refactor commit."""
from pathlib import Path
import re
import subprocess

root = Path(__file__).resolve().parents[4]
base = "9b935ae518567356553f3c0330639624b4974ab5"
shared = "research/shared-toggle/"
u = shared + "universality/"
p = shared + "signed-prefix/"
groups = [
    (p+"Prefix.lean", p+"PrimitiveTrace.lean", ("Steps", "Steps.append")),
    (u+"Reflection.lean", p+"PrimitiveTrace.lean", ("Steps.terminal_only", "Steps.factor_terminal")),
    (u+"Binary.lean", u+"BinaryMachine.lean", ("Action", "Machine", "Examples.writer")),
    (u+"BinaryTape.lean", u+"OrdinaryTape.lean", ("Config", "Bounded", "step", "Run")),
    (u+"OneBarrelNetwork.lean", u+"OneBarrelSimulation.lean",
     ("Works", "pair", "pair_works", "State", "Delay", "ready", "pass", "contract", "run", "project", "agreement", "lift", "observe", "live")),
    (u+"OneBarrelNetwork.lean", u+"OneBarrelDirect.lean", ("direct", "direct_divergence")),
    (u+"OneBarrelCapacity.lean", u+"OneBarrelDirect.lean", ("pair_direct",)),
    (u+"OneBarrelNetwork.lean", u+"OneBarrelFixed.lean", ("Board", "board_iff", "extend", "Interprets", "transfer", "universal", "finite_universal")),
    (u+"Passage.lean", u+"PassageCore.lean", ("iterate", "follow", "project")),
    (u+"Direct.lean", u+"Direct.lean", ("inspect", "one", "last", "simulate", "stop", "reflect", "observed", "universal", "divergence")),
    (u+"Full.lean", u+"Full.lean", ("report", "probe", "Decodes", "stops", "universal", "finite_universal")),
    (u+"Flag.lean", u+"Flag.lean", ("flag", "flagGraph", "set_ok", "ask_ok")),
    (u+"Design.lean", u+"Design.lean", ("inlet", "sink", "route", "board", "instruction_exact")),
    (u+"Dispatch.lean", u+"Dispatch.lean", ("memory", "circuit", "call_exact")),
    (u+"OneBarrel.lean", u+"OneBarrel.lean", ("moveC", "moveH", "tick", "start", "collect", "meetings", "reuse_cost")),
]
def declaration(text, name):
    code = re.sub(r"/-.*?-/|--[^\n]*", "", text, flags=re.S)
    pattern = r"(?m)^(?:(?:private|protected)\s+)*(?:def|abbrev|inductive|structure|theorem|lemma)\s+"
    start = re.search(pattern+re.escape(name)+r"(?=\s|\()", code)
    if start is None:
        raise ValueError(name)
    tail = code[start.start():]
    # Comments and top-level commands surrounding unchanged declarations may have moved.
    following = re.search(r"(?m)^(?:\s*\n)*(?:(?:private|protected)\s+)*(?:def|abbrev|inductive|structure|theorem|lemma|variable|open|section|namespace|end|set_option|#print|@\[)\b", tail[start.end()-start.start():])
    if following:
        tail = tail[:start.end()-start.start()+following.start()]
    return " ".join(tail.split())

def main():
    count = 0
    for source, target, names in groups:
        before = subprocess.check_output(["git","show",f"{base}:{source}"],cwd=root,text=True)
        after = (root/target).read_text()
        for name in names:
            left,right=declaration(before,name),declaration(after,name)
            if left!=right:
                raise ValueError(f"Source body changed: {source}:{name}\n{left}\n{right}")
            count+=1
    print(f"PASS: {count} critical declaration signatures and bodies unchanged (whitespace/comments ignored).")

if __name__=="__main__":
    main()
