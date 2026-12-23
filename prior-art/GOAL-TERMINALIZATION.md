# Designated goals and strict completed traversals

## Source boundary

Ani et al., [Trains, Games, and Complexity](https://arxiv.org/html/2005.03192v2), §§1.2, 1.5 and the proof of Theorem 2.2 (Figure 6), distinguish reaching a designated location from finishing a gadget simulation. In Figure 6 the goal has a continuation back to the start. Consequently we must distinguish designated arrival from termination. Figure 6's drawn goal followed by the start is also a warning about observation granularity: if both labels are identified in one connection class, class-level reachability counts that class at initialization. We do not claim to reconstruct a separately observable point on that wire; our theorem treats a goal in the quotient location space and explicitly handles zero-step arrival. Our earlier strict quotient theorem applies only to completed transactions ending at inlet-free classes; it cannot directly equate reaching an internal goal with that completion. Section 1.5 also requires distinct mapped input/output locations and states that a zero-player simulation is a one-player simulation. We do not assert that our fixed-boundary counterexample disproves that statement: the public interruption history at an internally revisited inlet may violate the intended simulation/interface convention.

## Derived reduction

For any deterministic branchless circuit C and designated position g, construct C_g by copying all components unchanged and redirecting each *fixed output wire* whose destination is g to a fresh terminal tagged success. Keep every preexisting exit as a distinct non-success terminal. Initialization at g becomes success at time zero. This is a static rewiring: there is no state-dependent observer, runtime interception, extra computational step or alteration of the components. If g is an inlet, unused copies of the original inlet may remain physically available but are no longer reachable through any incoming wire in C_g.

Theorem (bounded reachability). C reaches g within N primitive crossings iff C_g exits at success within N crossings. Every successful trace corresponds to an original first-hit trace of exactly the same length and retained state. In particular this is valid for N=0, an internal location with a continuation, partial components, and infinite native runs that eventually visit the goal. If the original run never reaches g this construction cannot succeed. The result says nothing about the physical delay or geometry of the replacement wires.

Proof: before g, the one-step function of C_g is the original one-step function followed only by the position relabeling (including undefined transitions and all retained-state updates). Induct on the length of the first-hit trace. Conversely, induction on a successful terminalized trace gives its original first-hit witness; a terminalized success cannot take one more step. Extract the earliest original reach from a finite reaching trace, preserving the bound. For canonical branchless class routing, the class-to-position map is injective, so testing the designated position is exactly testing the designated class.

## Checked declarations

- `GoalTerminalization.advance_before`: primitive-level commutation before arriving.
- `GoalTerminalization.FirstHit.terminal_trace`, `terminal_trace_firstHit`: exact length and final retained state in both directions.
- `GoalTerminalization.bounded_reach_iff`: bounded reduction, with zero allowed.
- `GoalTerminalization.class_destination_injective`, `class_bounded_reach_iff`: canonical class interpretation.
- `Regression.original_continues`, `exact_first_arrival`, `initial_goal`, `distinct_failure`: an actual looping component keeps toggling after its original goal; the redirected circuit stops exactly at first arrival, with the correct state. Non-goal exits remain distinguishable.

This repairs a precise observation gap in the research scaffold; it is an elementary terminalization reduction, **not a new universality theorem or a full resolution of Chung et al.'s open question**. An eventual connection to ordinary quotient histories can now use a terminal success position after rewiring, taking care of the zero-step case. It does not preserve post-goal traces, and does not establish equivalence of the original unrestricted gizmo language. A prospective stateless inlet-wrapper construction is an independent question: it would change the boundary rather than preserve the fixed one. We should test that construction against the terminating separation before adding a stronger claim to either paper.
