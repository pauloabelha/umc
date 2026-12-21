import hashlib
import json
import sys
from pathlib import Path

raw = Path(sys.argv[1]).read_bytes()
d = json.loads(raw)
cases = d["cases"]
assert len({(r["hz"],r["lane"],r["delay"],r["power"]) for r in cases})==len(cases)==36
act = [r for r in cases if r["power"]]
cut = [r for r in cases if not r["power"]]
def rng(xs):
    values = list(xs)
    return [min(values),max(values)] if values else None
result = dict(rawSha256=hashlib.sha256(raw).hexdigest(),
              activePass=sum(r["passes"] for r in act),disabledPass=sum(r["passes"] for r in cut),
              failures=[r for r in cases if not r["passes"]],
              releaseT=rng(r["release"]["tick"]/r["hz"] for r in act if r["release"]),
              releaseY=rng(r["release"]["worldY"] for r in act if r["release"]),
              releaseVZ=rng(r["release"]["vz"] for r in act if r["release"]),
              releaseDX=rng(r["release"]["dx"] for r in act if r["release"]))
print(json.dumps(result,indent=2))
