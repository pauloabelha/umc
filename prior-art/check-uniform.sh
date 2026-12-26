#!/usr/bin/env bash
# Run with LEAN_PATH initialized for the built PriorArt library.
set -euo pipefail
if [[ $# != 4 ]]; then echo 'usage: check-uniform.sh graph.json layout.json uniform-artifact.json output-directory' >&2; exit 2; fi
G=$(realpath "$1"); L=$(realpath "$2"); A=$(realpath "$3"); O=$(realpath -m "$4")
mkdir -p "$O"
sha256sum "$G" "$L" "$A" > "$O/inputs.sha256"
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
for factor in control arith decd move bits ram-ready ram-path; do
  lean --run "$HERE/CheckMarbly8Uniform.lean" "$G" "$L" "$A" "$factor" | tee "$O/$factor.log"
done
sha256sum -c "$O/inputs.sha256"
echo 'All seven static factors accepted on the same immutable bytes (uniform_factors).'
