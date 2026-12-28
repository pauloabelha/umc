# Shared Bit · keeping one marble in M-18

**Unresolved.** These isolated Rapier experiments test passive changes to
the installed M-03 → M-18 → X handoff. There is no change to the working
assembly or its defaults. None of the candidate additions has a measured
stock equivalent.

A returning C must wait for B. In the D=1 hSSLLL
[height probe](../height-probes.jsonl.gz) at 72 mm, C crossed B.out at tick
215198 and the next B reached merge3.out at 218087. In D=1 hSLSLSSLL,
C cleared a sidewall after entering at 327808. The latter has a
[contact trace](../contact.jsonl.gz). A fix for one failure can worsen the
other. In these words h loads B once, S is Branch and L is Blind.

## Repeat

Run `node verify.mjs` in this folder for a quick archive audit. For full
replay use Bash and the locked Rapier version. Keep stdout
as raw JSONL. For two workers run `node trials.mjs all 0` and
`node trials.mjs all 1`, then concatenate and sort their stdout.

```sh
node trials.mjs | LC_ALL=C sort | cmp - <(gzip -dc trials.jsonl.gz)
node room.mjs | LC_ALL=C sort | cmp - <(gzip -dc room.jsonl.gz)
node trials.mjs validate > /tmp/m18-retention-check.jsonl
```

The [1,524 isolated trials](trials.jsonl.gz) include 405 failures, initial conditions, ticks,
hold and settle measurements, and observed ball positions and exits.
World positions in event records use the original 40 mm lab cells, velocities
are m/s and spins are rad/s. The tray lip is in cells. Plate thicknesses,
heights, neck positions and tapers are in metres. A repeated word counts
as one trial. The offset and extension stages share one setting, counted only once.

| Stage | Trials passed | Best setting in this stage |
|---|---:|---:|
| wall | 71/120 | 7/10 |
| neck | 67/90 | 8/10 |
| both | 69/90 | 8/10 |
| high | 62/90 | 8/10 |
| taper | 87/120 | 11/12 |
| offset | 90/144 | 12/12 |
| extend | 220/312 | 12/12 |
| validate | 53/84 | see below |
| upstream | 4/8 | 2/2 |
| cheeks | 79/90 | 9/10 |
| compact | 58/70 | 6/7 |
| combined | 122/153 | 15/17 |
| balance | 137/153 | 16/17 |

## Common test conditions

Use the unmodified 21.6 mm marbles, 2 g B and 4 g C. Keep gravity,
fields, solver, 960 Hz step and exit observers unchanged. The first
marble must be held with a rearmed tray at 1.5 s. Following arrival
of the second, require B.out and the correct X outlet for **each**
marble and rearming within another 4 s. The existing observer checks
the tray angle within 0.05 rad of rest and speed below 0.15 rad/s.
Only the simulator advances each marble after release.

For wall, neck, both, high and cheeks, begin at the measured merge3.out
position with that ball's linear and angular velocities. Capture the
two failed C arrivals and extrema in lateral position and velocity for
each material from [height probes](../height-probes.jsonl.gz) and
[powered runs](../receipts.jsonl.gz). Keep complete approaches with at
least 64 mm neck height. The second ball uses the first opposite-material
arrival from the hSSLLL reference, translated vertically with the neck.
The entrance has already been crossed in these initial conditions.
These tests cannot establish a full traversal or reproduce the remote
history of a previously moving tray. At four of the ten starting
positions (indices 1, 2, 6 and 7) the estimated ball radius overlaps
the octagonal bore wall by 0.55–1.60 mm in projection. This penetration
from the archived solver is preserved as a stress case. In particular
a new sleeve can induce an initial resolving impulse. The live rail
and full-room tests avoid restarting at that contact.

## Retention and discharge

The [tray](../../m18/dynamics.mjs) has a seven-point profile and six
pairs of walls. The [M-03 collector](../../../m03-t10-model.mjs) is an
estimate based on the S100 guide, PDF p. 4, step 1–6. Its octagonal neck
radius is 23 mm with a 5 mm straight section. For each wall corner (x,y)
maximize y cos θ − x sin θ over the stops 0 ≤ θ ≤ 1.45 rad. The peak with
the original walls is 56.09 mm above the pivot, rounded upward.

* **wall** raises the existing walls along their local up axes by 0, 6,
  10 or 14 mm at constant effective mass (a hollow rib hypothesis).
  Peak height stays below 61.11 mm. Compare 5.0, 5.2 and 5.4 g
  counterweights 28 mm behind and 14 mm below the pivot. Their static
  moments are 140–151.2 g mm, between C alone at 34 mm (136 g mm) and
  a pair at 26 mm (156 g mm). Impact and rolling disturb that balance.
* **neck** adds a fixed, 3 mm thick continuation of the octagonal neck
  at the same 0.2 friction to a lower edge 58, 60 or 62 mm above the
  pivot. Vary the front lip height between 10, 12 and 14 mm. This
  sleeve leaves the aperture unchanged.
* **both** combines the 62 mm sleeve with wall extensions of 4, 7
  or 10 mm (peak 59.38 mm) and hinge damping 0.2, 2 or 6 per second.
* **high** leaves the rear two pairs of walls untouched. Raise the
  forward four pairs by 16, 21 or 26 mm. The rear pair still sets
  the 56.09 mm peak. Compare bare, 58 mm and 62 mm discharges.

## Taper and validation

The insert starts 5 mm above the observation plane at the same 23 mm
radius and extends to 58 mm above the pivot. Its narrowest inscribed
radius is 13 cos(π/8) ≈ 12.0 mm. The surface can contact a ball above
merge3.out, so release from rest on either actual rail 140 mm from the
axis. Test ±5 mm and centered lateral coordinates, both inlet orders and
both material orders. Reverse the lateral offset for the second marble.
Keep the 72 mm discharge datum and the 40 mm left rail extension.

* **taper** compares the bare collector at x=−4 mm with 13, 15 and 17 mm
  end radii reached over lengths of 8, 11 or 14 mm.
* **offset** moves the axis to x=−12, −20 or −28 mm behind the pivot to
  reduce premature tipping. Repeat those three lengths at 13 mm radius
  with bare controls at each x.
* **extend** checks x=−8, −12 and −16 mm at 13, 14 or 15 mm radius and
  lengths of 14, 16 or 18 mm. At least 1 mm remains vertical.
* **validate** freezes the 13 mm radius and 14 mm length that gave
  24/24 across x=−8 and −12 mm. The intermediate x=−10 mm failed two
  of twelve original tests. At all three x positions release at ±2.5 mm
  from both 140 and 115 mm. Single pairs succeeded 32/48 times, and
  four successive pairs BC CB CB BC with no reset succeeded 11/24 times.
  C arriving from the right is a stress case outside the room protocol.
  Even restricting single pairs to C from the left and B from the right
  gives 17/24 on the new releases.
* **upstream** begins with each failed C's last merge2.out launch,
  translated horizontally with the feed. B starts at rest on the right
  rail. Require both to cross the actual merge3.out. The bare reference
  failed both. The −12 mm insert passed both, but still failed independent
  validation. Do not promote an isolated passing parameter.

## Stationary receiver cheeks

A compact return trial also lost B laterally with C already at B.out.
Compare fixed cheeks as a separate passive hypothesis. At rest the widest
moving section has half-width (0.60 + 0.035) × 40 = 25.4 mm. Rotation about
z preserves this width. Inner faces at ±26, ±27 and ±28 mm leave 0.6–2.6 mm
side clearance, keeping a sphere center within 17.2 mm of the midplane
inside the original 18 mm receiver wall axes. Fixed 3 mm ledges join the
cheeks to the outer receiver faces. Use 0.1 friction, the original discharge
and balance, and lip heights 10, 12 and 14 mm. Check all ten boundary
specimens before interpreting a powered-room test.

Further qualification needs measured neck clearance, tray profile,
balance and dynamic friction, plus repeated paired arrivals and complete
room traversals without resetting the stored B or the mechanisms.

## Independent compact-room arrivals and combined walls

Use three distinct failed merge3.out states from the
[trimmed return assembly](../../compact-room/physics.jsonl.gz). The B
escapes arose on D=0 hSSLLL and hSLSLSSLL. The C escape arose on D=1
hSSLLL. Include the last B and C arrivals from hLLSS on both starting
bits as positive controls. Compare the nine cheek settings with the
unchanged installation (**compact**). The original installation reproduced
all three escapes and retained
all four positive controls. The nine guard variants caught each failed B
but all discharged the single C prematurely.

Fixed cheeks suppress some escapes but permit a solo C to discharge.
Raised moving walls showed the converse sensitivity. Keep the lip at
10 mm, combine cheeks of each width with 8, 11 and 14 mm moving wall
extensions, and require all seventeen cases to pass at adjacent
widths and heights (**combined**). Clearances follow the same bounds
as the separate designs. Test the center of any contiguous region
against independent real upstream runs before considering promotion.

A single retained C rests near x = 30 mm (120 g mm) in the boundary
records. Two at that station give 180 g mm. Repeat the 17-case screen
with each cheek spacing, unmodified moving walls and 5.4, 5.7 and 6.0 g
counterweights (**balance**). Their 151.2–168 g mm moments approach the
pair limit. Keep a timeout or incomplete discharge as a failure.

## Full-room countercheck

The custom cheeks do not pass the isolated tests. To check how well those
tests predict full runs, install only the cheeks in the unchanged
[compact stack](../../compact-room/index.mjs). Test the reader sequence
hSL with both starts at all three widths. Challenge the central width
with hSSLLL on both starts. These are diagnostic trials of unmeasured
parts. The initial h loads the helper only once.

All six hSL trials in the [full runs](room.jsonl.gz) reached Lexit with
B retained and both phases rearmed. They finished at tick 75217 for D=0
and tick 67619 for D=1. In the hSSLLL challenge, D=0 passed at 209588.
D=1 failed on the second Blind. C reached C.exit at 108565, before B
returned at 110331. Although B came to rest in the tray, H remained in
pose 0. The observer correctly rejected the incomplete route at 111771.
The candidate cannot support unrestricted repeated operations.
