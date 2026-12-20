#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
# A clean build of the prerequisites: (cd ../minsky-cell-lean && bash check.sh).
# The arc .olean files must have been kernel checked by that build.
(cd ../minsky-cell-lean && LEAN_PATH=. lean -o Check.olean Check.lean)
export LEAN_PATH=../minsky-cell-lean:.
lean -o Neighbor.olean Neighbor.lean
lean -o MinskyNeighbor.olean MinskyNeighbor.lean
lean Signed.lean
python compare.py
