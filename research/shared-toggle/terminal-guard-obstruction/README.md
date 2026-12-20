# A local q2 blank is not a short-word signal

Frozen sweep: 336 starting words (lengths 2–4, same four-rule source),
33,649 q2 observations through first positive ready or actual table halt.
All completed with the expected source step or explicit table halt.
There is at least one collision for each symmetric radius 0 through 16.

* **Same state, head and tick:** singleton 0 at ray entry and ordinary
  word 00 in-flight both have state q2, head 35, current blank at tick 4.
  The ordinary run reaches its correct first ready image at tick 152.
* **Ordinary transition, radius 5:** singleton 0 one step into its ray
  and ordinary word 20 at tick 159 have local window `10AAy000000`.
  Word 20 reaches its correct first ready image at tick 337.
* **Radius 16 at the same head address:** singleton 2 at ray entry
  (tick 182) and word 303 at tick 950 both have q2, head 35, and window
  `yyAyyyAAyyyyAyAA00000000000000000`. The latter still has a legal
  explicit-halt computation in progress (actual table halt at tick 1302).

A stateless guard limited to the tested observations cannot stop those
singleton configurations on sight and also leave those corresponding live
configurations untouched. This is not an impossibility theorem for all
radii, timed/deferred triggers, different programs, or altered machines.
In particular radius 16 uses a live halt-head trace, not an ordinary
source transition. No end-to-end halt/output proof or mechanical guard
was implemented. A future mechanism could distinguish **authorized
checkpoint entry** from scratch by a physical continuation channel, then
test for a second symbol at that boundary and carry a bit until onward
dispatch; proving this needs both explicit phase transport and a real
component route, not the observer used for this audit.

Replay:

```sh
sha256sum -c frozen.sha256
PYTHONDONTWRITEBYTECODE=1 python3 verify.py /path/to/umc | cmp - receipt.json
```

### Post-hoc boundary cues

`outside.jsonl` records the nearest unequal offsets on either side
as `[offset, singleton-symbol, live-symbol]`. The 00 case differs
first at +1 (0/A), with no left difference. The 20 case differs at
−6 and +6 (both 0/1). The 303 case differs at −27 (0/y) and +17
(0/A). These cues explain why the specific counterexamples do not rule
out all wider windows. This post-hoc diagnostic does not change the
frozen comparison or posit that a larger window suffices in general.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 compare_outside.py /path/to/umc | cmp - outside.jsonl
```
