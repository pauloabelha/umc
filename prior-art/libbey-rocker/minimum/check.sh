#!/usr/bin/env bash
set -euo pipefail
# Pass a pinned Lean 4.24.0 executable or use PATH. Each representative
# is a separate compiler process to bound peak memory; never native_decide.
lean=${LEAN:-lean}
here="$(cd -- "$(dirname -- "$0")" && pwd)"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
export LEAN_PATH="$out"
run_lean() {
  "$lean" -DwarningAsError=true "$@" 2>&1 | tee -a "$out/receipt.log"
}
cd "$here"
"$lean" --version
case "$("$lean" --version)" in
  *"version 4.24.0"*) ;;
  *) echo "Lean 4.24.0 required" >&2; exit 1;;
esac
for module in LowerBound Routes Normalize Relabel Canonical Witness; do
  run_lean -o "$out/$module.olean" "$module.lean"
done
cd "$here/cases"
for source in Case*.lean; do
  module="$(basename "$source" .lean)"
  run_lean -o "$out/$module.olean" "$source"
done
cd "$here"
run_lean Final.lean
python3 - "$out/receipt.log" <<'PYEND'
import re, sys
allowed={"propext","Classical.choice","Quot.sound"}
log=open(sys.argv[1]).read()
for deps in re.findall(r"depends on axioms: \[([^\]]*)\]",log):
    assert set(deps.split(", ")) <= allowed, deps
assert "'Libbey.LowerBound.minimum_three' depends on axioms:" in log
print("Dependency audit passed; no nonstandard axiom.")
PYEND
