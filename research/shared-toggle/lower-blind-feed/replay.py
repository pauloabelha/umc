from pathlib import Path
import json
import subprocess
import sys

root = Path(sys.argv[1]).resolve()
pin = "b3cedc2ab8b4e445432c2450eff29bd9556c1db4"
assert subprocess.check_output(["git", "-C", str(root), "rev-parse", "HEAD"], text=True).strip() == pin
folder = root / "research/shared-toggle/one-arm"
path = folder / "_lower_feed.mjs"
source = subprocess.check_output(
    ["git", "-C", str(root), "show", f"{pin}:research/shared-toggle/one-arm/bench.mjs"], text=True)
source = source[:source.index("const hz=Number(process.argv[2])")]
substitutions = {
    "async function trial(hz,bit,word,cut) {": "async function trial(hz,bit,cut,height) {",
    "v==='X'?bit:0": "v==='Z'?bit:0",
    "[.09,.26,.09+z[v]]": "[.09,height,.09+z[v]]",
}
for old, new in substitutions.items():
    assert source.count(old) == 1
    source = source.replace(old, new)
source = source[:source.index("  const calls=[];")] + """
  try { return drop('ZB'); } finally { world.dispose(); }
}
for (const height of [.12,.15,.18,.21,.24,.26])
  for (const hz of [960,1920])
    for (const [bit,cut] of [[0,false],[1,false],[1,true]])
      console.log(JSON.stringify({height,hz,bit,cut,hit:await trial(hz,bit,cut,height)}));
"""
try:
    with path.open("x") as f:
        f.write(source)
    rows = list(map(json.loads, subprocess.check_output(["node", str(path)], text=True).splitlines()))
finally:
    if path.exists() and path.read_text() == source:
        path.unlink()
assert len(rows) == len({tuple(r[k] for k in ("height", "hz", "bit", "cut")) for r in rows}) == 36
for r in rows:
    b, c, h = r["bit"], r["cut"], r["hit"]
    desired = "common" if not b else "short" if c else "long"
    r["passed"] = (
        h["flips"] == [0, 0, 1] and
        all(abs(a) >= .35 for a in h["before"] + h["after"]) and
        h["before"][2] * (2*b-1) > 0 and h["after"][2] * (1-2*b) > 0 and
        all(a*z > 0 for a, z in zip(h["before"][:2], h["after"][:2])) and
        len(h["arms"]) == len(h["outs"]) == 1 and
        h["arms"][0]["dir"] == 2*b-1 and h["outs"][0]["name"] == desired and
        0 < h["arms"][0]["t"] < h["outs"][0]["t"] <= 1.75
    )
for row in rows:
    print(json.dumps(row, separators=(",", ":")))
