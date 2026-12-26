#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
export LEAN_PATH=.
python export.py
lean -o Core.olean Core.lean
lean -o Graph.olean Graph.lean
lean -o Fixture.olean Fixture.lean
for f in Arcs/*.lean; do
  prlimit --as=4000000000 lean -o "${f%.lean}.olean" "$f"
done
lean -o Check.olean Check.lean
lean Native.lean
