"""Check timing-audit receipts against unchanged historical witnesses."""
import json
from pathlib import Path

here = Path(__file__).parent
def load(path):
    return json.loads(path.read_text())['entries']

old_tandem = load(here.parent / 'tandem-exact-clearance/receipts.json')[1]
old_third = load(here.parent / 'third-ferry/receipts.json')
observed = load(here / 'receipts.json')
keys = 'mouth rotor out plane inlet secondRotor secondOut'.split()
assert all(old_tandem[key] == observed[0][key] for key in keys)
for old, current in zip(old_third, observed[1:3], strict=True):
    assert old == {key: value for key, value in current.items() if key != 'arm'}
