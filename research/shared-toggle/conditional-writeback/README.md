# Old value survives a shared inlet and changes what the marble does

Fixed command: set selected bit to one, report caller and old data.
Both old-data routes enter exactly the same physical inlet. Old one
flips a separate value latch before merging; old zero bypasses the
capture entry. At convergence the payload is still untouched and the
only live tag identifies caller/address. At the common read switch,
old zero takes the restore route, scans for the tag, writes the selected
memory and clears the tag. Old one scans through its own read ports and
clears the tag without any payload contact. The distinct fixed exits
identify the caller and old data. The runtime only follows literal wires.

188 sites: 56 memory, 128 caller/address tags, 4 value latch;
564 wires; 32 persistent calls; 148–308 transits. A cut at the capture
output stops old one while old zero with the same caller and address
still completes. No unbounded-memory, toy-scale, minimality or
simulation-physics claim. Initial topology and first observer failures
are archived; see AMENDMENT.md. This establishes value's causal use
despite the same continuation inlet, not a generic programmable core.

```sh
sha256sum -c frozen.sha256
PYTHONDONTWRITEBYTECODE=1 python3 probe.py | cmp - <(gzip -dc receipts.json.gz)
```
