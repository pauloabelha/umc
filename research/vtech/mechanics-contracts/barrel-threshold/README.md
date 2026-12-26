# The threshold is not the number of marbles

The [manufacturer’s Tip & Swirl challenge](https://www.vtechtoys.com/marblerush/tip-and-swirl-set-challenges)
asks the child to add marbles until the Green Flip & Tilt Barrel tips.
It does not specify that the stock part releases exactly two participants.
This study addresses the question raised by the direct DECJZ teaching
example: can a threshold of k participants replace our binary rendezvous?

## Conditional local result

Let n = k−2 be the number of padding marbles. There is one control C,
one writer W and n padding roles. Each is admitted at most once in each
meeting. Denote per-role effective scalar loads by intervals C=[cL,cH],
W=[wL,wH], P=[pL,pH] (each padding role). The release threshold is
T=[tL,tH]. All are nonnegative integer quantities in a consistent unit.
Assume a quasistatic device releases exactly when the total admitted
load m satisfies m ≥ t for the actual threshold t. Load uncertainty
is the rectangular interval with additive bounds, not a fitted
distribution.

Exactly four inequalities characterize robust release iff every
intended role is present:

    cL + wL + n pL ≥ tH
    wH + n pH < tL
    cH + n pH < tL
    cH + wH + (n−1) pH < tL       (only when n > 0)

The first guarantees full-load release. The last three exclude the
maximal proper loads: missing C, missing W, or missing at least one
pad. Every smaller proper load fits one of these classes. Conversely,
each inequality is necessary by choosing the adversarial endpoint
of the allowed interval and its corresponding maximal missing-role
state. Thus the certificate is not just sufficient.

For example, dimensionless synthetic intervals C=[300,302],
W=[200,202], P=[100,102], n=2, T=[650,690] pass:
minimum full=700, maximum missing control=406, maximum missing
writer=506, maximum missing pad=606. No units or measured parameters
are asserted. A heavy role can instead make the screen fail even
when the number of participants is nominally right.

## Refinement and the remaining obligations

The Lean model abstracts presence as (control present, writer present,
padding count). Each accepted arrival decreases a finite debt by one.
Padding steps disappear under the projection to the original binary
rendezvous; finite traces project through any sequence of releases.
This is a **weak safety refinement of the admitted-role barrier**, not
a proof of termination under arbitrary schedules. It requires that
the physical admission layer enforce one arrival per distinct role.
For instance masses C=3, W=2 and threshold 5 permit a release if the
same control enters twice (3+3≥5) while W is absent. Just counting
arrivals is insufficient.

The projected barrier may have both required roles while padding is
still absent. The real padding delivery, joint and complete discharge,
return to a ready state, correct role routing (one and only one
writer), progress and repeated two-meeting behavior remain separate
obligations. Actual tipping depends on lever arms, geometry, arrival
impulses, friction, center of mass and reset. An additive, stable
quasistatic mass or torque threshold must be established from a validated
model or hardware before using these inequalities; they are not a
claim about an unmodified M-18. No physical data was manufactured.

## Evidence

- `ThresholdRendezvous.lean`: 13 named theorems, including
  `screen_iff_robust`, `projection_run`, and
  `arrival_decreases_debt`, audited on Lean 4.24.0.
- `verify.py`: 544,000 synthetic interval combinations, 21,760,000
  endpoint comparisons, 152 arrival permutations; zero disagreements.
  1,937 combinations pass, not a statistical estimate.
- `PROTOCOL.md`: preregistered criterion and negative controls.
- `summary.json` and `lean-audit.txt`: exact replay outputs.

Next decisive hardware experiment: record the actual threshold and
discharge for one identified stock barrel, with distinguishable-role
marbles and controlled positions/approach conditions. First measure
single and full proper loads; test intermittent admission, complete
release, duplicate role rejection and automatic return separately.
Stop if the physical behavior cannot be captured by a stable threshold.
