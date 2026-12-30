#!/bin/sh
set -eu
cd "$(dirname "$0")"
unset PYTHONOPTIMIZE
export PYTHONDONTWRITEBYTECODE=1
python3 unary.py
python3 binary.py
python3 three.py
python3 meter.py
python3 cyclic_meter.py
python3 dyadic.py
python3 periodic.py
