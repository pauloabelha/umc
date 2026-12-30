#!/bin/sh
set -eu
cd "$(dirname "$0")/tests"
export PYTHONDONTWRITEBYTECODE=1
unset PYTHONOPTIMIZE
for script in check_cuts strip check_batches pair controller; do
  echo "===== $script ====="
  python3 "$script.py"
done
sh counter/check.sh
