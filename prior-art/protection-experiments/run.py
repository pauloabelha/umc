#!/usr/bin/env python3
"""Reproduce the protection experiments and compare every line of evidence."""

from argparse import ArgumentParser
from difflib import unified_diff
from hashlib import sha256
from pathlib import Path
from subprocess import PIPE, run
from tempfile import TemporaryDirectory
import sys

HERE = Path(__file__).resolve().parent
EVIDENCE = HERE / "evidence"
PIN = "56ce4a67b2a8143b48c8cdad3b105e5c6da17c09"
SOURCES = {
    "label-cut/reviewer_replay.py": "fc64f88b1457ef1a9a93d96879ddc0e60df9345a98b2bea0272e14ff844fef9e",
    "label-cut/reviewer_replay.txt": "27f5287947cdff06a4c7d3d6a567ed76655e9a6b7a6753672c15cbe24409350c",
    "selective-insulation/native_examples.py": "b397998014525bd33e7267a13cf54bc21c7db1f36756306ccd3603de7fec6603",
    "certificates/ani.json": "7af58bd0aeb9a4ad4ba34e617f06592e4ad1a7e6381bd54ede0e61812f5688c4",
    "certificates/bickford.json": "f4d3d42a5687d076156397685f37bc189cc9a0ecfa9d2a44372bd8f9e353af6e",
    "certificates/pitt.json": "0d44e5480a56f0b96fe017390a2bb8053a53e6a7738bcbd522b0693a97c853af",
    "certificates/umc.json": "b3ce4c927deeaf1af0f93ed0f5dc26d4be289eac7c13a0324e1e142088e66586",
}
PATCHED = "7a5ba62fe3671d31ae5135f20e9082b38e7d372868ab8124755b56603999845c"


def copy_sources(source: Path, work: Path) -> None:
    """Copy the seven pinned inputs into an isolated, disposable tree."""
    for name, digest in SOURCES.items():
        path = source / name
        if not path.is_file():
            raise SystemExit(f"Missing {path}. Pass --prior-art pointing to prior-art at {PIN}.")
        data = path.read_bytes()
        if sha256(data).hexdigest() != digest:
            raise SystemExit(f"{path} differs from {PIN}. Use --prior-art with a clean archive.")
        target = work / "prior-art" / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)


def apply_patch(source: Path, dest: Path) -> None:
    """Apply the single recorded hunk exactly, without an external patch tool."""
    patch = (HERE / "complete_table.patch").read_bytes().splitlines(keepends=True)
    if patch[2] != b"@@ -30,15 +30,15 @@\n":
        raise SystemExit("Unexpected hunk header in complete_table.patch")
    before = [line[1:] for line in patch[3:] if line[:1] in (b" ", b"-")]
    after = [line[1:] for line in patch[3:] if line[:1] in (b" ", b"+")]
    lines = source.read_bytes().splitlines(keepends=True)
    if lines[29:44] != before or len(after) != 15:
        raise SystemExit("Patch does not match the archived replay.")
    patched = b"".join(lines[:29] + after + lines[44:])
    if sha256(patched).hexdigest() != PATCHED:
        raise SystemExit("Unexpected digest for the complete table replay.")
    dest.write_bytes(patched)


def check(script: Path, expected: Path, work: Path, *args: Path) -> None:
    print(f"Running {script.name}", flush=True)
    result = run([sys.executable, "-I", "-B", str(script), *map(str, args)],
                 cwd=work, stdout=PIPE, text=True, encoding="utf-8", check=True)
    baseline = expected.read_text(encoding="utf-8")
    if result.stdout != baseline:
        delta = unified_diff(baseline.splitlines(True), result.stdout.splitlines(True),
                             fromfile=expected.name, tofile=script.name)
        raise SystemExit("".join(delta))
    print(result.stdout, end="", flush=True)


def main() -> None:
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--prior-art", type=Path, default=HERE.parent,
                        help="directory holding the seven pinned upstream files")
    args = parser.parse_args()
    if sys.version_info < (3, 10) or not __debug__:
        raise SystemExit("Use Python 3.10 or later with assertions enabled.")
    with TemporaryDirectory(prefix="umc-protection-") as tmp:
        work = Path(tmp)
        copy_sources(args.prior_art, work)
        archive = work / "prior-art" / "label-cut"
        original = archive / "reviewer_replay.py"
        updated = work / "complete_table.py"
        apply_patch(original, updated)
        check(HERE / "check_certificates.py", EVIDENCE / "check_certificates.txt", work, work)
        check(original, archive / "reviewer_replay.txt", work)
        check(updated, EVIDENCE / "complete_table.txt", work)
        for name in ("constant_reset", "witness_bounds", "local_states", "short_calls"):
            check(HERE / f"{name}.py", EVIDENCE / f"{name}.txt", work)
    print("All seven runs matched the recorded evidence.")


if __name__ == "__main__":
    main()
