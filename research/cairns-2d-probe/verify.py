"""Rebuild the circulation lemmas and check each reported axiom dependency."""
import os
from pathlib import Path
import re
import subprocess
import tempfile


HOME = Path(__file__).resolve().parent
ALLOWED = {"propext", "Classical.choice", "Quot.sound"}
EXPECTED = [
    "GridPop." + name
    for name in (
        "active_covers", "prod_mono", "transport", "least_after_pop", "surviving_site",
        "warp_contraction", "warp_bounds", "warp_eq", "strip_bound",
        "Integral.move", "Integral.sum", "crossing",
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
    source = (HOME / "Pop.lean").read_text(encoding="utf-8")
    if re.search(r"\b(sorry|admit|axiom|sorryAx|native_decide|unsafe|extern)\b", source):
        raise RuntimeError("Forbidden token in Pop.lean")
    if re.findall(r"^#print axioms (\S+)$", source, re.MULTILINE) != EXPECTED:
        raise RuntimeError("Unexpected set of circulation checks")
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "Pop.lean").write_text(source, encoding="utf-8")
        cmd = ["lean", "-t0", "-DwarningAsError=true", "-o", "Pop.olean", "Pop.lean"]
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
