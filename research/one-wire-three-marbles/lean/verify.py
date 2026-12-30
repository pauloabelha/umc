"""Rebuild the projected monitor and check each reported axiom dependency."""
import os
from pathlib import Path
import re
import subprocess
import tempfile


HOME = Path(__file__).resolve().parent
ALLOWED = {"propext", "Classical.choice", "Quot.sound"}
EXPECTED = [
    "WatchedForks." + name
    for name in (
        "closure", "invariant", "fair_forces_checkpoints", "canonical_reset",
        "arbitrary_calls_reset", "simultaneous_reset_false", "fair_path_exists",
    )
]
REPORT = re.compile(
    r"^'([^']+)' (?:does not depend on any axioms|depends on axioms: \[([^\]]*)\])$",
    re.MULTILINE,
)


def check():
    version = subprocess.check_output(["lean", "--version"], text=True).strip()
    print(version)
    if "version 4.24.0," not in version:
        raise RuntimeError("Lean 4.24.0 required")
    source = (HOME / "Monitor.lean").read_text(encoding="utf-8")
    if re.search(r"\b(sorry|admit|axiom|sorryAx|native_decide|unsafe|extern)\b", source):
        raise RuntimeError("Forbidden token in Monitor.lean")
    if re.findall(r"^#print axioms (\S+)$", source, re.MULTILINE) != EXPECTED:
        raise RuntimeError("Unexpected set of monitor checks")
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "Monitor.lean").write_text(source, encoding="utf-8")
        cmd = ["lean", "-t0", "-DwarningAsError=true", "-o", "Monitor.olean", "Monitor.lean"]
        print(" ".join(cmd))
        result = subprocess.run(
            cmd, cwd=tmp, env=dict(os.environ, LEAN_PATH=tmp), text=True,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        )
        print(result.stdout, end="")
        result.check_returncode()
        reports = REPORT.findall(result.stdout)
        if [name for name, _ in reports] != EXPECTED:
            raise RuntimeError("Missing, duplicate or unexpected axiom report")
        for name, deps in reports:
            used = {dep.strip() for dep in deps.split(",") if dep.strip()}
            if used - ALLOWED:
                raise RuntimeError(f"{name} depends on {sorted(used - ALLOWED)}")
        print(f"PASS {len(reports)} axiom dependency reports")


if __name__ == "__main__":
    check()
