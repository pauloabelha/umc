#!/usr/bin/env python3
"""Run the common verifier on the interpreter graph only."""
from pathlib import Path
import subprocess
import sys

if __name__ == '__main__':
    command = Path(__file__).resolve().parents[2] / 'verify.py'
    subprocess.run([sys.executable, str(command), '--interpreter-only'], check=True)
