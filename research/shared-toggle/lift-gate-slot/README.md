# Empty gate clearance: two different failures

Using Node and the repository's Rapier 0.20.0:

```sh
node research/shared-toggle/lift-gate-slot/scaled.mjs > scaled.json
sha256sum -c research/shared-toggle/lift-gate-slot/raw.sha256
node research/shared-toggle/lift-gate-slot/probe.mjs > default-replay.json
cmp default-replay.json research/shared-toggle/lift-gate-slot/default-failed.json
```

Both replays reproduced byte-for-byte. The 32 scaled runs cross two step
rates, two spring targets, two solver scales and four collider layouts.

The original follower intersects solid supports in the geometric sweep and
remains stopped at about -41.9 mm at both solver scales. The underside
linkage independently clears all support swept volumes: minimum certified
axis gap 1.000 mm with the widened slot and 0.894 mm with the narrow slot.
Nevertheless the widened build sticks near -30.2 mm under preload with
Rapier's default length unit; its positive contact distances and nonzero
support impulses identify forces before geometric contact.

At the 0.06 m solver length unit, both new slot widths reproduce the bare
slider exactly at each rate, with zero support impulse. With preload, the
empty barrier reaches the +1 mm stop, with its top 30 mm above the slot
datum. The narrow option also clears in this model, so widening is not
required by this zero-ball evidence. The original follower still fails:
solver scaling is not a substitute for moving it.

No ball, drive pad, tray, docking or hardware was tested. Next: use the
narrow slot first, engage the follower through contact from its correct
side, and verify an actual supported tray entry with matched pad/rail cuts
before claiming any closed-loop handoff. The solver scale is local to this
diagnostic; no earlier results gain a pass and no simulator setting changed.
