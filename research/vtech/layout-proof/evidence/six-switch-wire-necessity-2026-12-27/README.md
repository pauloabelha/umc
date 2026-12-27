# Every connection matters on the six-switch board

The exact four-exit fixed-wiring counter from the course is a useful
negative-control target. It exposes what the retained temporary state and
the connections do. This is a local necessity result, **not** a minimum
component theorem and not a new physical qualification.

## Experiment

Keep the six switches, two entry ports, four terminals, initial encoding,
and arithmetic contract fixed. Replace exactly one of the 18 outgoing
connections by any other legal destination (12 entrances or 4 terminals).
For each of the 270 alternatives, execute all eight canonical requests
(INC and DECJZ on values 0–3) with the pinned source engine. Passing requires
the exact terminal and all six retained bits, including both copies of
each data bit and both restored markers. A repeated complete
nonterminal state witnesses a deterministic cycle. A fuel timeout is
not counted as a counterexample.

Results: the unmodified circuit visits all 18 connections across 36
crossings. No one-wire replacement passes. In fixed request order the first
counterexample is a wrong terminal for 200 mutations, a wrong final
retained state for 60, and a repeated nonterminal state for 10. The longest
first counterexample has 20 crossings.

The exact finite certificate is checked in Lean 4.24 by
`WireAudit.edge0` through `WireAudit.edge17` and
`WireAudit.allEdges`. The checker counts a failure only for an incorrect
completed state or an actual repeated state; exhaustion by itself returns
false. The theorem checks the literal pose-coordinate table independently
of the JavaScript engine. It uses ordinary `decide`, no custom axioms and
no `sorry`; `allEdges` depends on `propext`. This is a finite
certificate, not a general theorem about rewiring arbitrary circuits.

## L1 independent replay

For each mutation, replay its first failure witness through the pinned
discrete one-barrel engine with two deterministic scheduler orders and
ten seeded policies. Each observable crossing, next entrance, retained
state and contact/debt accounting agrees. There are 3,240 native runs,
23,232 crossings, 158,792 contacts and 3,832 outstanding debt. For cycles,
only the finite prefix to the repeated ideal state is replayed; no
additional physical liveness claim follows. Stock components, clearance,
supports, powered returns and dynamic contracts remain open.

## Reproduction

From this directory:
- `node verify.mjs | gzip -n > replay.json.gz`; compare with
  `results.json.gz` (printed JSON contains the full witnesses).
- `lean -DwarningAsError=true WireAudit.lean` using Lean 4.24.0.
- `sha256sum -c SHA256SUMS`.

The experiment uses the exact course graph from
`../../../papers/umc-course/primitives/fixed-wiring-six.mjs`; the script
checks all three source blob hashes before executing. The canonical board,
book, and CPU proof remain unchanged. Rewiring two or more links, changing
the interface, or using fewer switches may still yield another valid
board. The four-switch guarded DECJZ is a distinct design with fewer
observable exit classes.
