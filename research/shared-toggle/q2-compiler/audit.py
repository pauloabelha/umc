"""Verify the compiled arc oracle against the separately transcribed Minsky table."""
from importlib.util import module_from_spec, spec_from_file_location
from pathlib import Path
from q2 import TARGET, compile
source = Path(__file__).resolve().parent.parent / "interpreter" / "minsky.py"
spec = spec_from_file_location("pinned_minsky", source)
minsky = module_from_spec(spec)
spec.loader.exec_module(minsky)
bits = dict(zip("0y1A", [(0,0),(0,1),(1,0),(1,1)]))
first, first_entry = compile((0,0))
for s, code in bits.items():
    written, direction, state = minsky.TABLE[s][1]
    assert TARGET[code] == (direction + state, bits[written])
    graph, entry = compile(code)
    assert len(graph.bits) == 34 and graph.wires == first.wires and entry == first_entry
print("All four q2 arcs match the pinned table; all four initializations use identical 34-site wiring.")
