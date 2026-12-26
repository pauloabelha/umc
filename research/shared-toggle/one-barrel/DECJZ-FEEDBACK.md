# Closed separate DECJZ countdown

Unlike the replay of a single two-bit example, this theorem composes the
actual fixed S/L wire relation for any nonempty finite register of width
w. Replace only the Continue terminal destination by the original sense
entrance. Was zero remains a terminal. The same marble continues after
each positive decrement; no source interpreter or host-controlled
reentry occurs.

feedback_trace maps every open wire traversal to the closed wiring.
countdown gives a finite execution that halts at Was zero with unchanged
word width and numeric result zero, with inclusive bounds

    value(initial) + 2*w <= crossings <= (value(initial)+2)*w.

This follows by strong induction on the numeric value, using the already
checked direct DECJZ positive and zero cases. The lower bound includes
one positive primitive visit per decrement and exactly 2*w visits for
the zero restore. The theorem is about the ideal S/L netlist, not a
physical qualification or a combined caller-preserving INC/DECJZ
register. The feedback wire must be physically routed separately.

Lean 4.24.0, with the existing universality project build on LEAN_PATH:
compile Decjz.lean to Decjz.olean, then check DecjzFeedback.lean with
-DwarningAsError=true. Standard axiom footprint only, see feedback.log.
