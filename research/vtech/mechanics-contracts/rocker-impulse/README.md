# The contact impulse and the hinge response are different facts

This is a fresh diagnostic of the same proposed T-gate simulation, not
a measured stock part. We reproduced all 42 frozen launch cases from
the ramp-lip series. The source archive hashes were checked first,
then the earlier angular and all-contact observers reapplied before
adding instrument_impulses.py. The only code change is read-only
contact and source-piece identity instrumentation; world integration,
geometry, joint, drives, material and exit observer are unchanged.
The 42 independent releases use 1/960 s direct per-tick simulation.
No marble or mechanism reset occurs during a trial.

## Result

| Observation | 42 sampled cases |
|---|---:|
| Correct original logical exit | 42 |
| First positive stored rocker normal impulse on divider | 42 |
| First positive impulse also exceeds 1e-8 N s | 42 |
| Solver contact precedes positive impulse | 4–9 ticks |
| First board positive impulse after divider | 13–78 ticks |
| First angle departure >0.01 rad after divider | 2–71 ticks |
| First opposite-side zero crossing after divider | 27–99 ticks |
| Angular departure before first board impulse | 34 |
| Angular departure in same sampled tick as first board impulse | 6 |
| Angular departure after first board impulse | 2 |

All first solver-contact ticks and original logical exit times match the
earlier frozen observations. Across first positive impulses the recorded
normal moment-arm sign is **into the current stop**, 14.808–24.706 mm
after reflecting negative-pose cases. The recorded normal impulses are
3.267e-5 to 2.884e-3 N s, and both stored tangent impulse coordinates
are zero at first positive contact. The observer uses the API's
flipped flag to retrieve the normal and contact point in the rotor
collider's local frame, source piece index and offset to convert to
hinge-local lever arm. Verification checks the contact point lies on
the outward-facing surface; this is a moment computed from sampled
manifold data, not an independent measurement of total angular impulse.

Yet **28 of 42** first positive samples show angular velocity
toward the opposite stop. Signed angular velocity relative to the
current stop spans -4.477 to +5.279 rad/s. First positive sample angle
deviation is at most 0.002493 rad. In 22 cases an inlet-floor solver
contact remains active at that tick, but there are zero other bodies
with a positive stored normal impulse. These observations rule out
using the isolated incident moment as the net rotor response. In
particular a board strike is not necessary for the initial departure
in this solver. We have not instrumented the joint's stop reaction or
solver subiterations; do not claim a specific rebound mechanism or
physical impulse sign from the finite-step net angular velocity.

Example, x=86,y=73,z=5,r=11 mm, initial left:
first predictive rocker contact tick 510, first positive divider
contact 518, first >.01 rad departure 521, first board positive
contact 532, zero crossing 545, correct left exit at tick 678.
The first divider positive impulse is 0.001749859 N s, outward
local normal (-1,0,0), hinge-local divider point y=22.3354 mm.
Its geometrically computed normal moment is into the negative
stop while observed angular velocity at that tick is +3.33658 rad/s.

This is a counterexample to an additional candidate shortcut
("first divider moment determines the sign of net angular velocity"),
not a contradiction of the previous conditional geometric result
about the isolated incident impulse. It exposes the unresolved joint
constraint/contact transition. Stop reaction, compliance, numerical
stabilization, simultaneous constraint solving and friction need a
coupled model and actual measurements; the data do not identify
which explains the response.

## Reproduce / verify

In an isolated copy of the archived rocker fixture, verify the source
hashes in ../rocker-readiness/source.sha256; apply its instrument.py,
then ../ramp-lip/instrument_all_contacts.py, then instrument_impulses.py.
Run node impulses.mjs from that copy with the pinned dependencies.
Archive impulses.json by deterministic gzip (mtime=0) as
impulses.json.gz. python verify.py independently checks the raw
receipt stream through the original logical exit and reconstructs
summary.json, including earlier receipt SHA identity, contact geometry,
milestone counts and all timing comparisons. The manifest verifies.
No Lean dynamics claim is made for this sampled experiment. No new
physical trial or proof of stock behavior.
