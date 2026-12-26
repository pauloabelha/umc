# A camera cannot certify an order it cannot resolve

The physical bridge needs reliable evidence that a marble has reached the
correct outlet, that a component is ready again, and that the next arrival
does not race that readiness. One sampled timestamp is not an exact event
time. Represent each observation as a nonempty closed interval [lo,hi]
of integer clock ticks, with uncertainty calibrated separately. The model
here is exact for those **integer timestamp intervals**, not a theorem
about continuous dynamics or about what a camera missed.

For two observed events A and B and a minimum gap g:

- every independent timestamp assignment respects the gap exactly when
  A.hi + g <= B.lo;
- at least one assignment respects it exactly when
  A.lo + g <= B.hi;
- otherwise the relation is impossible.

A conjunction of individually possible edges may be impossible. For
example, event X is at tick 2, Y is in [1,3], and Z is at tick 2.
X can precede Y by one tick, and Y can precede Z by one tick, separately.
Neither is a witness for the whole chain X, Y, Z. Their shared Y cannot
take both values. This matters for the two meetings at a barrel:
observations of the first release, helper write, second release and
rearm cannot be assigned separate, incompatible event times.

For any finite prescribed sequence (not a general concurrent DAG), the
earliest feasible timestamp at each step is max(previous + gap, lo).
Reject if that exceeds hi. The Lean theorem `check_iff` establishes
both soundness and completeness by induction: delaying an earlier event
cannot help a later minimum-gap constraint. Runtime is linear in the
number of events. The `robust_iff` and `possible_iff` endpoint
characterizations require no vacuous interval because the Window type
carries lo <= hi. The seven named, standalone Lean theorems use only
standard axioms. The Python transcription agrees with exhaustive
timestamp assignments across 675 pair and 91,125 chain cases.

## Frozen replay, not new physical data

The [protocol](PROTOCOL.md) applies the deliberately simple [k-1,k] closed
window to the existing **sampled detections**. At one tick of required
separation the 72 earlier first-occurrence histories have 61
departure-first-only, five board-first-only, and six where both orders
remain possible. Of these, 59 and two respectively certify the full
strict chain for every assignment; the remaining 11 are not certified.
The six ambiguous cases do not establish simultaneous physical contact.
These counts pertain to detection labels, not continuous true event
times; all 72 recordings end at exit and have no readiness receipt.

Separately replaying the 100 existing readiness suffixes at 960 Hz,
a hypothetical next release **at the same inlet** 17 ticks after the
observed exit tick certifies none; at 18 ticks it certifies eight, at
23 ticks 98, and at 24 ticks 100, for a diagnostic one-tick separation
criterion. No next arrivals were actually executed, and the original
readiness predicate is only a sampled model observation. The 24-tick
figure is NOT a safe physical clock period: finite sampled persistence,
actual collision/contact dynamics, clock uncertainty, real timing and the
next inlet conditions are still unqualified.

The observer must eventually obtain windows independently from calibrated
images/sensors and show that each window encloses the actual event being
specified. Incomplete/occluded observations stay unknown; failure,
uncertainty, and certified order must remain distinct. Do not append an
unobserved helper write or readiness event. The current proof does not
establish a stock barrel's two distinct releases, threshold, stable
seats, actual rocker behavior, repeated operation or physical progress.

```sh
lean -DwarningAsError=true EventTime.lean
python verify.py > /tmp/event-time.json
cmp summary.json /tmp/event-time.json
sha256sum -c SHA256SUMS
```
