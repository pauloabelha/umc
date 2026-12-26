# Interval event-order monitor: frozen criteria
Before replay, treat each sampled first-detection tick k as the closed
window [k-1,k] in solver tick units. This is a diagnostic uncertainty
model, not evidence of intersample event existence or sensor accuracy.
No trace repair and no invented readiness. A strict relation is certified
only when every admissible timestamp pair has the requested positive gap.
The chronological chain checker accepts exactly when at least one
assignment lies in all windows and respects all specified gaps; a
possible chain is not a certified chain. For opposite ordering in the
same sampled tick, retain ambiguity rather than infer simultaneity.
Replay all 72 existing event-order rows and all 100 readiness rows
without combining runs. Test exhaustive bounded integral windows and
a counterexample in which two adjacent possible edges are jointly
impossible. No independent hardware or new solver trials.
