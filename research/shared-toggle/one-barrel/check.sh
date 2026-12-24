#!/usr/bin/env bash
# Local traces, full helper state graphs, direct programs and fixed-line runs.
set -euo pipefail
cd "$(dirname "$0")"
export PYTHONDONTWRITEBYTECODE=1
python3 replay.py
python3 many.py
(
    cd ../universality
    lake build >/dev/null
    lake env lean -DwarningAsError=true ../one-barrel/Counter.lean
    lake env lean -DwarningAsError=true ../one-barrel/SorterNecessity.lean
    lake env lean -DwarningAsError=true --run ../one-barrel/DirectDemo.lean
)
python3 line.py
