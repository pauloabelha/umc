# Directed reader-face observer

The 60 mm location bin tells a builder where to look. It cannot tell
whether the ball passed through the opening. A 1.044 mm synthetic
sample pair can have its endpoint inside a 25 mm lateral window but
cross the plane outside it (25.05 mm). Another pair of the same length
does the opposite (24.95 mm). The current isolated gate's *output*
observer uses the second sample for its aperture check. Neither synthetic
pair asserts an error in a previously archived physical trajectory.

This observer-only prototype compares a chord across samples of the
same body against the inlet frame. It reports a time bracket, not the
true between-tick location; near-edge and ambiguous-contact cases can
be marked uncertain. The illustrative aperture in the tests is not a
measured inlet acceptance envelope. A final return witness must use the
installed reader's valid aperture and incoming motion, independently
show actual branching and state change, and fail with the return cut.
Nothing here modifies the simulator, previously archived receipts, or
the state of a marble.

Run from the repo root: `node --test research/shared-toggle/port-crossing-audit/crossing.test.mjs`.
