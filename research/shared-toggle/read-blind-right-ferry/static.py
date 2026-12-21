"""Reuse D exact fixed and conservative per-child rotor sweep screen."""
import json, subprocess, sys
from pathlib import Path
here=Path(__file__).resolve().parent
raw=json.load(sys.stdin)
old_code=(here/'../read-blind-powered/screen.py').read_text()
primitives=old_code[old_code.index('def add'):old_code.index('pairs=[]')]
ns={'math':__import__('math'),'itertools':__import__('itertools')}
exec(primitives,ns)
bounds,world,swept=map(ns.get,['bounds','world','swept'])
def zlim(bodies):
    xs=[a[2] for b in bodies for a in (swept(b) if b['motion']!='fixed' else [bounds(world(b))])]
    return [min(x[0] for x in xs),max(x[1] for x in xs)]
first=zlim(raw['mounted']); second=zlim(raw['newBodies'])
space=second[0]-first[1]
screen=json.loads(subprocess.run([sys.executable,str(here/'../read-blind-powered/screen.py')],
    input=json.dumps({**raw,'mounted':raw['extended']}),text=True,check=True,capture_output=True).stdout)
def approved(pair):
    gap=pair['separatingGapM']
    known_f_mate=(pair['first'],pair['second'])==('return segment 0','read-lift/out-floor')
    new_mate=pair['first'] in ['dock-right/in-floor','dock-right/in-wall-1','dock-right/in-wall1'] and pair['second'].startswith('collector/')
    return (known_f_mate or new_mate) and gap>=-1e-12
out=dict(passStrict=space>.00002 and all(map(approved,screen['nearOrOverlapping'])),
         minLongitudinalSeparationM=space,firstLiftZM=first,rightLiftZM=second,
         nearOrOverlapping=screen['nearOrOverlapping'],rightInM=raw['anchor'],rightOutM=raw['terminal'])
print(json.dumps(out,indent=2))
