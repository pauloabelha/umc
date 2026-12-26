# Two seats can defeat a mass-count rendezvous

This is a conditional refinement of the previous additive-mass screen,
not a physical barrel qualification. The [official VTech build guide,
529600 Build 1 Level 1, step 1-3](https://www.vtechtoys.com/assets/images/default/brands/marblerush/529600_web_manual_build-1_level-1.pdf#page=4)
visibly identifies the green M-18 trough, yellow base, and supporting
B-05/B-01 parts. Its illustration shows an elongated trough and molded
features, not a dimensioned pivot or verified distinct stable seats.
The [instruction manual](https://www.vtechtoys.com/assets/data/products/%7BC307483F-17EC-46A4-A8D2-B3F07945CBC9%7D/manuals/529600_Marble_Rush_Tip_%26_Swirl_Set.pdf)
also warns to use only supplied projectiles. The hypothetical differing
masses below are mathematical, not a proposal for modifying a child's toy.

## The exact two-seat screen

At a fixed ready position, the static gravitational moment of a marble
is its mass times its horizontal moment arm times gravitational
acceleration. Absorb g in the effective threshold, and denote two
nonnegative role masses by c,w and two seat arms by a,b. The largest
proper load is

    max(c,w) max(a,b)

because a proper load holds at most one role. The smallest full load is

    min(c*a + w*b, c*b + w*a).

For conservative rectangular mass/arm intervals, substitute upper
endpoints in the first expression and lower endpoints in the second.
If the fixed quasistatic threshold ranges in [tL,tH], the complete
criterion is

    max(cH,wH) max(aH,bH) < tL
    tH ≤ min(cL*aL + wL*bL, cL*bL + wL*aL).

The Lean theorem `robust_iff_screen` is an iff for precisely the
seven declared occupancy states and allowed rectangular moment/threshold
intervals; both full and maximal proper witnesses are realized in
that abstract state space. Equality triggers release.

## A failure even with the correct count

Take synthetic masses 5 and 8, arms 12 and 20, and threshold 208
in consistent units. Largest single moment 160; the two possible
pair moments are 196 and 220. Thus neither single releases, but only
one of the possible full arrangements does. Counting two marbles
does not establish a rendezvous. The pair must occupy the correct
positions or the threshold must tolerate both arrangements.

## Generalization (mathematical argument, not a full Lean theorem)

A local exchange changes moment by exactly

    (m_heavy − m_light) (arm_long − arm_short).

For independent nonnegative values and unrestricted distinct-seat
assignments, repeatedly exchanging adjacent inversions moves towards
opposite sorted order for the minimum full assignment and towards same
order for its maximum. For a proper load, fill up to k−1 distinct
roles/seats (nonnegative moments cannot decrease), replace each missing
larger role/seat with a selected smaller one to increase or preserve
the sum, and pair these largest k−1 roles/seats in the same order.
This proves the extrema formulas by finite rearrangement; the Lean
file checks the exchange identity and exact two-seat iff, NOT the
general sorting/combinatorial argument.

Independent enumeration for k=1..5 over sorted multisets with integer
values 0..3: 4,877 mass/arm vector pairs, 4,710,277 proper assignments,
zero disagreements. Additionally 71,280 two-seat interval combinations
(1,995,840 endpoint comparisons), zero disagreements. Accepted screens
are synthetic cases, not a measured success probability.

## Smallest hardware study that could invalidate the assumption

Observe an identified stock M-18 supported exactly as in the build
guide. Record ready pose, pivot center, each retained marble's center,
and the discharge/rearm. Use supplied marbles; record order without
changing the device, and distinguish observed discrete positions from
rolling/sliding continuous configurations. Test one-at-a-time slow
entry first, then permitted normal feed, with no intervention between
release and return. If stable distinct positions cannot be established,
reject this discrete seat model and bound jointly reachable continuous
positions instead. If position varies, the worst and best assignments
need not be reachable: retain all possibilities until constraints are
verified. The scalar screen also omits dynamic impact, friction,
complete discharge, distinct admission, choice of writer, and liveness.
No such experiments were conducted here.

`SeatTorque.lean` checks nine named theorems with Lean 4.24.0 and
standard axioms only. `verify.py`, `PROTOCOL.md`, `summary.json`,
and `lean-audit.txt` preserve the frozen synthetic test.
