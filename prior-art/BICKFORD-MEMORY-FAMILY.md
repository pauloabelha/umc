# Bickford in the shared extensible-memory interface

`BickfordMemoryFamily.widening` instantiates the optional literal-widening
law of MemoryFamily directly from the native primitive/wire executor and
`BickfordExtension.widen_advance`. Its survival predicate excludes a
capacity-exhausted destination. The shared `literal_extension` theorem
therefore preserves the actual old primitive trace on a larger board.

The ordinary source family also instantiates MemoryFamily.Family:

- A source configuration has a fixed finite-state index (Fin n), natural
  head address, Boolean tape, and an explicit finite nonblank-support bound.
- A move performs the actual source write and updates the support bound
  locally to max(old bound, previous head+1).
- The required extent is max(head+1, support bound). The symbolic source
  does not provide a future extent or a precomputed execution trace.
- Loading at sufficient width crops only the initial tape and compiles its
  physical native rings. `crop_view_supported` establishes that the crop
  and zero extension reconstruct the source configuration.
- `configuration_step` aligns each ordinary source move with the shared
  Pitt natural-address source; `cropped_step` proves the same local move
  in the finite Bickford source tape.
- The family local-step obligation is discharged by the native
  `board_simulation.localStep` first-exit theorem. It does not invoke
  an already proved arbitrary-prefix theorem.

The common MemoryFamily.every_finite_prefix theorem now independently
constructs a sufficiently large width for every finite ordinary source
prefix and supplies native primitive/wire traces at every larger width.
This is an abstract uniform family under a fixed program, not a fixed
stored-program interpreter or an energized physical implementation.

This family concerns successful *ordinary* one-sided source moves.
It has no further ordinary step at a halt or unavailable left neighbor.
Those distinct terminal observations are handled by the previously proved
native observable refinement, not by identifying absence of an ordinary
step with successful computation.

Lean 4.24.0 checked `BickfordMemoryFamily.lean`. The audited results use
standard axioms only (propext, Quot.sound).
