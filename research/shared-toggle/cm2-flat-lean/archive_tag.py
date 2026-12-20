"""Recover exact topology directly from the archived conditional-writeback constructor."""
from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path
import json
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "conditional-writeback"))
with redirect_stdout(StringIO()):
    from bus import bus, link
    from kernel import Network

def port(location):
    if isinstance(location, str):
        return location
    name, inlet = location
    return f"{int(name.rsplit('.', 1)[1])}{'T' if inlet == 'line' else 'S'}"

def compile_template(old):
    graph = Network({}, {})
    read, blind = bus(graph, "T", old, 2, 3)
    names = ["read0", "read1", "arm", "clear0", "clear1"]
    for lane, (_, exits) in enumerate(read):
        for bit, exit_port in enumerate(exits):
            graph.join(exit_port, f"out:r{lane}{bit}")
    for i, path in enumerate(blind):
        link(graph, path, f"out:f{i}")
    return {
        "links": {f"{int(name.rsplit('.', 1)[1])}{'T' if out == 'L' else f'S{out}'}": port(dst)
                  for (name, out), dst in graph.wires.items()},
        "entry": dict(zip(names, [port(entry) for entry, _ in read + blind], strict=True)),
        "bits": [int(bit) for bit in graph.bits.values()],
    }

off, on = compile_template(False), compile_template(True)
assert off["links"] == on["links"] and off["entry"] == on["entry"]
assert len(off["links"]) == 96 and len(off["bits"]) == 32
print(json.dumps(off, separators=(",", ":")))
