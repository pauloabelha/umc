#!/usr/bin/env bash
set -eu
d="${1:-certificates}"
python3 checker-negatives.py "$d"
reject() {
  if lean --run CheckMarbly8.lean "$@"; then echo "UNEXPECTED acceptance: $*" >&2; exit 1;
  else echo "PASS rejected $*"; fi
}
for f in alias missing template; do reject "$d/circuit.json" "$d/reject-layout-$f.json" "$d/receipt4.json"; done
reject "$d/circuit.json" "$d/reject-phantom-marker-layout.json" "$d/reject-phantom-marker-receipt.json"
reject "$d/reject-entry.json" "$d/layout.json" "$d/receipt4.json"
reject "$d/circuit.json" "$d/layout.json" "$d/reject-event.json"
reject "$d/reject-branch-wire.json" "$d/layout.json" "$d/receipt7.json"
reject "$d/circuit.json" "$d/layout.json" "$d/reject-final.json"
for f in empty init terminal; do reject "$d/circuit.json" "$d/layout.json" "$d/reject-$f.json" chain; done
