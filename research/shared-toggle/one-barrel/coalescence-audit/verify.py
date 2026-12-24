"""Independent enumeration of the frozen neighborhood and witness replay."""
from itertools import product
from pathlib import Path
import gzip
import importlib.util
import json

R=Path(__file__).resolve().parent
spec=importlib.util.spec_from_file_location('mutation_verifier', R.parent/'mutation-audit'/'verify.py')
v=importlib.util.module_from_spec(spec)
spec.loader.exec_module(v)

def expected_keys():
    baseline={'S':'D','T':'B','D':'LR','B':'X','X':'CH','C':'B2','H':'DB','L':'0B','R':'1B'}
    result=set()
    for representative,removed in [('L','R'),('L','X'),('R','X'),('C','H')]:
        other={p:o.replace(removed,representative) for p,o in baseline.items()
               if p not in (representative,removed)}
        alphabet='012'+representative+''.join(p for p in other if p not in 'ST')
        for out in product(alphabet,repeat=2):
            core={**other,representative:''.join(out)}
            result.add(tuple(sorted(core.items())))
            for p,o in other.items():
                for i in range(len(o)):
                    for replacement in alphabet:
                        variant={**core,p:o[:i]+replacement+o[i+1:]}
                        result.add(tuple(sorted(variant.items())))
    return result

def main():
    with gzip.open(R/'results.json.gz','rt') as f:
        report=json.load(f)
    records=report['witnesses']
    keys={tuple(sorted(r['wiring'].items())) for r in records}
    assert keys==expected_keys()
    assert len(keys)==len(records)==report['candidates']
    for r in records:
        (v.verify_acceptance if r['accepted'] else v.verify_rejection)(r)
    assert sum(r['accepted'] for r in records)==len(report['accepted'])
    print(f"{len(keys)} distinct candidates; {report['rejected']} rejection traces replayed; {len(report['accepted'])} successful graphs.")

if __name__=='__main__':main()
