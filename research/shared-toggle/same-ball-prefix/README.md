# Appending the third stage does not preserve the original timing

Move the original connector ahead of both extra assemblies in the
body list, retaining the original list as a literal prefix. The
active and collision-isolated solid extensions still first differ at
tick 4542 and crest 3 ticks early (8834 instead of 8837), just as in
the original insertion order. The first new active manifold is at
tick 8822 (not a solver point); the isolated extension shows no new
observed pair. Only the active extension reaches the third crest.

This rules out the narrow fix “append rather than interpose the third
stage in the startup list.” It does not prove how Rapier internally
registers handles, nor isolate broadphase, solver, or island behavior.
It neither relaxes the one-tick acceptance gate nor demonstrates
a return. For any future modular simulator remedy, require the
same physical world and continuous marble identity, unchanged
upstream trajectory within the frozen gate, and normal downstream
contact; no snapshot teleport, velocity resets or detector-driven
activation may count as a physical mechanism.

From the UMC root:
```sh
D=/path/to/this/directory
(cd "$D"; sha256sum -c frozen.sha256)
bash "$D/replay.sh" | cmp - "$D/receipt.json"
```
