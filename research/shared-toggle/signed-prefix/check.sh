#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
# Prerequisites: minsky-cell-lean/check.sh, then fixed-neighbor/check.sh.
# Signed.olean is generated here from the previously audited Signed source.
(cd ../fixed-neighbor && LEAN_PATH=../minsky-cell-lean:. lean -o Signed.olean Signed.lean)
export LEAN_PATH=../minsky-cell-lean:../fixed-neighbor:.
lean -o Replay.olean Replay.lean
lean -o PrimitiveTrace.olean PrimitiveTrace.lean
lean -o Prefix.olean Prefix.lean
lean -o Capacity.olean Capacity.lean
lean Witness.lean
