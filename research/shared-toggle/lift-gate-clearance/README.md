# Empty slider: two independent geometric obstructions

No marbles, carrier or pad. At both 960 and 1920 Hz, the original joint
with zero target returns from −41 mm to world zero in zero gravity.
Under gravity it settles at −13.07 mm in the bare fixture, independent
of starting reference once compared in projected world anchor separation.
Shifting the fixed anchor shifts equilibrium, and a 41 mm target on the
original anchor saturates the +1 mm stop. The apparent faulty reference
in the full fixture is therefore not supported.

| Fixed geometry, gravity present | Settled world Y |
| --- | ---: |
| Intact | −41.93 mm |
| Negative-X wall made non-solid | −41.93 mm |
| Positive-X wall made non-solid or both walls removed | −35.23 mm |
| Floors alone made non-solid | −41.93 mm |
| Both floors made non-solid and both walls removed | −13.07 mm (bare result) |

The contact manifolds show the positive-X wall touching the follower,
and the intake floors touching both barrier and follower. Clearing
one group alone does not restore motion. The next candidate should
move the follower fully past the sidewall and form a full-height slot
through both floors, verify full swept clearance of the moving part
without disabling those supports, and only then reintroduce the pad
and ball. The 13 mm bare sag must be included in closed clearance.
These cuts are evidence of blockage, not acceptable floor removal from
the engine, and neither demonstrate a working handoff nor validate VTech.

Run from repository root:
```sh
d=research/shared-toggle/lift-gate-clearance
out="$(mktemp -d)"
node "$d/probe.mjs" > "$out/raw.json"
node "$d/contacts.mjs" > "$out/contacts.json"
node "$d/floors.mjs" > "$out/floors.json"
(cd "$out" && sha256sum -c "$OLDPWD/$d/raw.sha256")
```
All 40 raw rows (24 anchor + 8 sidewall + 8 combined) were reproduced
byte-for-byte using Node 24.24.0 and Rapier 0.20.0.
