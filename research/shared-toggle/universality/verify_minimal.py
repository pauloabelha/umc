#!/usr/bin/env python3
"""Rebuild only the independent direct universality route in a fresh directory.

Requires Lean 4.24.0 on PATH. No fixed interpreter, tag compiler, generated
Minsky table, external package, or existing .olean enters the build.
"""
from pathlib import Path
from tempfile import TemporaryDirectory
from graphlib import TopologicalSorter
import hashlib
import os
import re
import shutil
import subprocess

HERE = Path(__file__).resolve().parent
SHARED = HERE.parent
FILES = {
    "Core": SHARED / "minsky-cell-lean/Core.lean",
    "Neighbor": SHARED / "fixed-neighbor/Neighbor.lean",
    "PrimitiveTrace": SHARED / "signed-prefix/PrimitiveTrace.lean",
    **{m: HERE / (m + ".lean") for m in (
        "BinaryMachine", "OrdinaryTape", "Flag", "Dispatch", "Design", "Direct",
        "Relay", "OneBarrel", "PassageCore", "OneBarrelSimulation",
        "OneBarrelDirect", "Footprint",
    )},
    "UniversalityWitness": HERE.parents[2] / "prior-art/UniversalityWitness.lean",
}
ROOTS = ("OneBarrelDirect", "Footprint", "UniversalityWitness")
CLAIMS = (
    "Direct.universal", "Direct.terminal_exact", "Direct.divergence",
    "Direct.footprint", "Direct.instruction_exact",
    "MarbleRelay.OneBarrel.meetings", "MarbleRelay.OneBarrel.reuse_cost",
    "MarbleRelay.OneBarrel.pair_works", "MarbleRelay.OneBarrel.pair_direct",
    "MarbleRelay.OneBarrel.pair_terminal_exact", "MarbleRelay.OneBarrel.pair_progress",
    "UMC.UniversalityWitness.native_writes", "UMC.UniversalityWitness.native_never_stuck",
    "UMC.UniversalityWitness.concrete_write_run",
)
REPORT = re.compile(r"'([^']+)' (?:depends on axioms: \[([^\]]*)\]|does not depend on any axioms)")
ALLOWED = {"propext", "Quot.sound"}

def run(args, cwd, env):
    result = subprocess.run(args, cwd=cwd, env=env, text=True, capture_output=True, check=True)
    if result.stdout:
        print(result.stdout, end="")
    return result.stdout

def main():
    graph = TopologicalSorter()
    for module, path in FILES.items():
        source = path.read_text()
        code = re.sub(r"/-.*?-/|--[^\n]*", "", source, flags=re.S)
        code = re.sub(r"^\s*#print\s+axioms\b", "", code, flags=re.M)
        if re.search(r"\b(?:sorry|admit|native_decide|axiom)\b", code):
            raise ValueError(f"Unchecked proof token: {module}")
        deps = re.findall(r"^import\s+([\w.]+)", source, re.M)
        if not set(deps) <= FILES.keys():
            raise ValueError(f"Unexpected import in {module}: {deps}")
        graph.add(module, *deps)
    with TemporaryDirectory(prefix="umc-direct-") as temp:
        work = Path(temp)
        env = dict(os.environ, LEAN_PATH=str(work))
        version = run(["lean", "--version"], work, env)
        if not re.search(r"version 4\.24\.0[,)]", version):
            raise ValueError("Lean 4.24.0 required")
        for module in graph.static_order():
            source = FILES[module]
            target = work / f"{module}.lean"
            shutil.copyfile(source, target)
            print(f"{module}: {len(source.read_text().splitlines())} lines, SHA256 {hashlib.sha256(source.read_bytes()).hexdigest()}")
            run(["lean", "-j1", "-DwarningAsError=true", "-o", f"{module}.olean", target.name], work, env)
        # Fresh imported declarations; reject forbidden axioms or omitted reports.
        audit = work / "Audit.lean"
        audit.write_text("".join(f"import {m}\n" for m in ROOTS)
                         + "".join(f"#print axioms {c}\n" for c in CLAIMS))
        output = run(["lean", "-j1", "-DwarningAsError=true", audit.name], work, env)
        reports = dict(REPORT.findall(output))
        if reports.keys() != set(CLAIMS):
            raise ValueError(f"Missing or unexpected reports: {reports.keys() ^ set(CLAIMS)}")
        for claim, deps in reports.items():
            if set(filter(None, (a.strip() for a in deps.split(",")))) - ALLOWED:
                raise ValueError(f"Unapproved axioms in {claim}: {deps}")
        print(f"PASS: {len(FILES)} isolated modules; {len(CLAIMS)} claims; only propext/Quot.sound.")
        print("Scope: ideal shared switches and the discrete barrel model, not physical qualification.")

if __name__ == "__main__":
    main()
