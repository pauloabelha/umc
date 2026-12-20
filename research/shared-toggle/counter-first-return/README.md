# Wide return: rejected approach envelope

All eight original starts/time-step combinations reached the northbound leg
after the fourth lift. Each crossed the reader plane approximately +19.97…
+19.99 mm off-center, outside the pre-declared ±15 mm gate. No intact run
qualified. Subsequent samples nevertheless showed the candidate successor
bit word in 8/8 cases: this is a rejected entrance-envelope qualification,
not evidence that every wide approach necessarily jams, bounces, or computes
incorrectly. The first failed seam is the approach alignment at the final
narrow reader, not any of the three passive turns. The wide shell rides the
outer wall around the last turn and retains that lateral offset along the
whole straight. All 8 floor cuts kept the preceding crests and removed the
reader approach; all 16 prefixes remained inside the frozen bounds.

The next candidate narrowed the geometry, not the gate threshold. See
[the taper](../counter-first-return-taper/README.md).

```sh
sha256sum -c frozen.sha256
PREFLIGHT=1 node replay.mjs ../../.. | python static.py | cmp clearance.json -
node replay.mjs ../../.. > /tmp/umc-wide.json
gzip -dc receipt.json.gz | cmp - /tmp/umc-wide.json
node ../counter-first-return-taper/summarize.mjs /tmp/umc-wide.json | cmp summary.json -
```
