"""Rerun finite tests with byte-for-byte stdout checks. Use normal Python without -O."""
from pathlib import Path
import os
import subprocess
import sys
home = Path(__file__).resolve().parent
if not __debug__ or os.environ.get("PYTHONOPTIMIZE"):
    raise RuntimeError("Python assertions must be enabled")
for file, record in [("submitted/run_review.py","replay.log"), ("Adversaries.py","adversaries.txt"),
                     ("phase_chain.py","phase_chain.txt"), ("feedback.py","feedback.txt")]:
    print("Checking", file, flush=True)
    run=subprocess.run([sys.executable, "-B", str(home/file)], cwd=home,
                       capture_output=True, text=True, env=dict(os.environ,PYTHONDONTWRITEBYTECODE="1"))
    if run.returncode or run.stdout!=(home/record).read_text():
        print(run.stdout)
        print(run.stderr)
        raise RuntimeError("failure or transcript mismatch for "+file)
print("Seven submitted checks and three independent extensions reproduced.")
