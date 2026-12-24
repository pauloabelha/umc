"""Optional audit of the four archived circuits on revision 56ce4a6.

Run with 'python3 check_certificates.py /path/to/umc' in a trusted local
checkout. This executes the repository's native_examples.py. The script
calls the same language routines but tests all masks and all stores.
"""
import contextlib
import io
import itertools
import json
from pathlib import Path
import runpy
import sys

if __name__ == "__main__":
    if not __debug__ or len(sys.argv) != 2:
        raise SystemExit("Usage with assertions enabled: python3 check_certificates.py /path/to/umc")
    base = Path(sys.argv[1]).resolve() / "prior-art"
    with contextlib.redirect_stdout(io.StringIO()):
        api = runpy.run_path(str(base / "selective-insulation" / "native_examples.py"))
    tried = total = checks = 0
    for name, archive in api["result"].items():
        data = json.loads((base / "certificates" / (name+".json")).read_text())
        c = data["circuit"]
        states = list(itertools.product(*(range(s["component"]["stateCount"]) for s in c["sites"])))
        for kind in ("declared", "expanded"):
            public = archive[kind+"_interface"]
            answer = archive[kind+"_result"]
            feasible = []
            for k in range(len(public)+1):
                for w in itertools.combinations(public, k):
                    total += 1
                    tried += int(k <= answer["min_protected"])
                    D, H = api["language_tables"](c, public, states, set(w))
                    bad = [api["bad_word"](D, H, s) is not None for s in states]
                    checks += len(bad)
                    if not any(bad):
                        feasible.append(w)
            least = feasible[0]
            assert [w for w in feasible if len(w) == len(least)] == answer["min_masks"]
            assert all(set(least) <= set(w) for w in feasible)
            print(name, kind, "least mask", least)
    print(f"First feasible layer search tried {tried}/{total} masks across eight interfaces.")
    print(f"Full enumeration passed all {checks} mask and store combinations.")
