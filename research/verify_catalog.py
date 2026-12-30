"""Check the paper index, its reading copies and the local links in paper guides."""
from pathlib import Path
import re
import subprocess
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parent
# Original paths are used by build scripts, proof maps and checksum manifests.
COPIES = {
    "when-may-a-marble-stop/When-May-a-Marble-Stop.pdf": "../prior-art/fun-label-cut-edition/FUN.pdf",
    "marble-run-fun/Universal-Computation-in-a-Marble-Run.pdf": "../prior-art/marble-rush-fun-edition/FUN.pdf",
    "compiler-stack/The-Verified-Stack.pdf": "vtech/papers/umc-series/technical/UMC-Technical-Report-The-Verified-Stack.pdf",
    "how-much-can-two-visits-compute/How-Much-Can-Two-Visits-Compute.pdf": "../prior-art/short-call-edition/SHORT-CALLS.pdf",
    "reset-machines/What-Can-a-Reset-Machine-Compute.pdf": "../prior-art/changing-boundaries/BOUNDARIES.pdf",
    "boundary-spectrum/Computational-Power-under-Changes-of-Boundary.pdf": "../prior-art/boundary-spectrum/SPECTRUM.pdf",
    "when-may-a-marble-stop/Where-Does-the-Machine-End.pdf": "../prior-art/student-label-cut-edition/STUDENT.pdf",
    "marble-run-fun/Student-Guide.pdf": "../prior-art/marble-rush-student-expanded-edition/STUDENT.pdf",
    "editions/When-a-Marble-Cannot-Stop.pdf": "../prior-art/fun-edition/FUN.pdf",
    "editions/Selective-Entrance-Insulation.pdf": "../prior-art/fun-selective-edition/FUN.pdf",
    "editions/One-Marble-Many-Behaviors.pdf": "../prior-art/student-edition/UMC-STUDENT.pdf",
    "editions/Where-Does-the-Machine-End-Selective.pdf": "../prior-art/student-selective-edition/STUDENT.pdf",
    "editions/A-Marble-Can-Compute-Anything.pdf": "../prior-art/student-universality-edition/STUDENT.pdf",
    "editions/Can-Marble-Rush-Compute-Anything.pdf": "../prior-art/marble-rush-student-edition/STUDENT.pdf",
    "editions/Two-Meetings-Study-Edition.pdf": "../prior-art/marble-rush-student-study-edition/STUDENT.pdf"
}
GUIDES = {
    "README.md",
    "directed-deterministic-gadgets/README.md",
    "one-pin/README.md",
    "one-wire-three-marbles/README.md",
    "one-marble-two-marbles/README.md",
    *(str(p.relative_to(ROOT)) for p in ROOT.glob("one-*/TODO_VERIFY.md")),
    *(f"{name.split('/')[0]}/README.md" for name in COPIES),
    *(str(p.relative_to(ROOT)) for p in (ROOT / "cairns-2d-probe").glob("*.md")),
    *(str(p.relative_to(ROOT)) for p in (ROOT / "plans").glob("*.md")),
}


def main():
    errors = []
    targets = set()
    for name in sorted(GUIDES):
        page = ROOT / name
        for link in re.findall(r"\]\(([^)]+)\)", page.read_text(encoding="utf-8")):
            url = urlsplit(link)
            if url.scheme or not url.path:
                continue
            target = (page.parent / unquote(url.path)).resolve()
            if not target.exists():
                errors.append(f"{name} links to missing {link}")
            targets.add(target)
    for copy, original in COPIES.items():
        if not (ROOT / copy).is_file() or not (ROOT / original).is_file():
            errors.append(f"Missing copy or original for {copy} and {original}")
        elif (ROOT / copy).read_bytes() != (ROOT / original).read_bytes():
            errors.append(f"Reading copy {copy} differs from {original}")
        if ROOT / copy not in targets:
            errors.append(f"No local link to {copy}")
    # Editors can check the catalogue without a Git checkout. Ignore assets
    # belonging to the TeX templates and diagrams embedded in the manuscripts.
    for pdf in ROOT.rglob("*.pdf"):
        parts = pdf.relative_to(ROOT).parts
        if not {"figures", "template", ".lake"}.intersection(parts) and pdf not in targets:
            errors.append(f"Unlisted PDF {pdf.relative_to(ROOT)}")
    pdfs = sorted(p for p in targets if p.suffix.lower() == ".pdf")
    for pdf in pdfs:
        result = subprocess.run(["pdfinfo", pdf], capture_output=True)
        if result.returncode or not re.search(rb"^Pages:\s+[1-9]", result.stdout, re.M):
            errors.append(f"Unreadable or empty PDF {pdf}")
    if errors:
        raise SystemExit("\n".join(errors))
    print(f"PASS {len(GUIDES)} guides, {len(targets)} local targets, "
          f"{len(pdfs)} PDFs, {len(COPIES)} byte-identical copies")


if __name__ == "__main__":
    main()
