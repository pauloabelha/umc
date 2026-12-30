"""Check only local source files against a clean Lean 4.24.0 toolchain."""
import os
import re
import subprocess
import tempfile
from pathlib import Path

home = Path(__file__).resolve().parent
files = ['Obstacle', 'Presburger', 'Main', 'Checks']
allow = {'propext', 'Classical.choice', 'Quot.sound'}
def require(ok, msg):
    if not ok:
        raise RuntimeError(msg)
def check():
    version = subprocess.check_output(['lean','--version'],text=True).strip()
    print(version)
    require('version 4.24.0,' in version, 'wrong Lean version')
    code = {f:(home/(f+'.lean')).read_text(encoding='utf-8') for f in files}
    cmds = re.findall(r'^#print axioms (\S+)$', '\n'.join(code.values()), re.M)
    require(len(set(cmds))==22, 'expected 22 axiom dependency reports')
    require({'Pin.noJointFormula','Pin.noAxisZero','Pin.PA.finiteResiduals',
        'Pin.U_admissible'} <= set(cmds), 'missing critical theorem')
    with tempfile.TemporaryDirectory() as tmp:
        env = dict(os.environ, LEAN_PATH=tmp)
        def build(f, payload, good=True):
            Path(tmp,f+'.lean').write_text(payload, encoding='utf-8')
            r = subprocess.run(['lean','-t0','-DwarningAsError=true','-o',f+'.olean',f+'.lean'],
                cwd=tmp, env=env, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            if good:
                print('Checking', f)
                print(r.stdout, end='')
                require(r.returncode==0,'build failure')
            else:
                require(r.returncode!=0 and 'error:' in r.stdout and 'omega' in r.stdout,
                    'expected arithmetic proof failure in '+f+'\n'+r.stdout)
                print('Mutation rejected',f,next(l for l in r.stdout.splitlines() if 'error:' in l))
            return r.stdout
        found = {}
        for f in files:
            require(not re.search(r'\b(sorry|admit|axiom|sorryAx|native_decide|unsafe|extern)\b',
                code[f]), 'forbidden token in '+f)
            text = build(f,code[f])
            for name, deps in re.findall(
                r"^'([^']+)' (?:does not depend on any axioms|depends on axioms: \[([^\]]*)\])$",
                text,re.M):
                used = {a.strip() for a in deps.split(',') if a.strip()}
                require(used<=allow, 'unapproved axiom '+name)
                found[name]=used
        require(set(found)==set(cmds), 'missing dependency report')
        print('Reports passing',len(found))
        build('BadStencil',code['Obstacle'].replace('+ 3','+ 1'),False)
        build('BadBinder',code['Checks'].replace('eqTerm (.var 1)','eqTerm (.var 0)'),False)
        print('All checks passed')
if __name__=='__main__':
    check()
