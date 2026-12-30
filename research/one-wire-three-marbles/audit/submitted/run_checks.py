"""Run all finite checks without installing third-party dependencies."""
from pathlib import Path
import subprocess,sys
for name in ['symmetry','credit','counter','monitor']:
    target=Path(__file__).resolve().parent/('check_'+name+'.py')
    print('Running '+target.name,flush=True)
    subprocess.run([sys.executable,str(target)],check=True)
