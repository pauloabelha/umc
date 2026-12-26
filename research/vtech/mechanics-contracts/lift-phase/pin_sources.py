"""Check recursive local imports against pinned source Git objects."""
import argparse,hashlib,json,re,subprocess
from pathlib import Path
ap=argparse.ArgumentParser()
ap.add_argument('repo',type=Path)
ap.add_argument('--commit',default='4fac0cf3b1f9212f0f02c173bac342e6f7508ca2')
a=ap.parse_args()
repo=a.repo.resolve()
todo=[repo/'src/simulator/catalog.js',repo/'src/backends/physical.js']
seen={}
while todo:
    f=todo.pop().resolve()
    rel=f.relative_to(repo).as_posix()
    if rel in seen:continue
    raw=f.read_bytes()
    pinned=subprocess.check_output(['git','-C',str(repo),'show',f'{a.commit}:{rel}'])
    if raw!=pinned:raise ValueError('Source mismatch '+rel)
    seen[rel]=hashlib.sha256(raw).hexdigest()
    for dep in re.findall(r"""(?:from\s*|import\s*)['"](\.[^'"]+)['"]""",raw.decode()):
        todo.append(f.parent/dep)
print(json.dumps(dict(commit=a.commit,files=dict(sorted(seen.items()))),indent=2))
