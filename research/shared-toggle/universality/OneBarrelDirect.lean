import OneBarrelSimulation
import Direct

/-! Direct universality over actual abstract barrel transitions; no fixed Minsky graph. -/
open FixedNeighbor FixedNeighbor.SignedReplay
namespace MarbleRelay.OneBarrel

section Generic
variable {D : Type} {v : Device D} {n : Nat} (M : Cocke.Machine n)

theorem direct (ok : Works v) (d : Nat → Delay (Direct.Cell (2*n)) D)
    (c f : Cocke.Ordinary.Config n) :
    (∃ j, Cocke.Ordinary.Run M j c f ∧ M f.state (f.tape f.head) = none) ↔
      ∃ k z, run v (Direct.board M) d k (ready (Direct.inlet c) (Direct.memory c.tape)) =
        some z ∧ z.pos = Direct.sink f ∧ Direct.inspect z.bits = f.tape := by
  rw [Direct.universal, Direct.observed]
  exact (observe ok (Direct.board M) d (ready (Direct.inlet c) (Direct.memory c.tape))
    (Direct.sink f) (fun s => Direct.inspect s = f.tape)).symm

/-- A nonhalting direct program admits every finite number of calls.
    This also rules out a run that simply gets stuck before its sink. -/
theorem direct_divergence (ok : Works v) (d : Nat → Delay (Direct.Cell (2*n)) D)
    (c : Cocke.Ordinary.Config n) :
    (¬ ∃ j f, Cocke.Ordinary.Run M j c f ∧ M f.state (f.tape f.head) = none) ↔
      ∀ k, ∃ z, run v (Direct.board M) d k
        (ready (Direct.inlet c) (Direct.memory c.tape)) = some z := by
  rw [live ok]
  exact Direct.divergence M c

end Generic

variable {n : Nat}

/-- Specialize the other compiler so its entire dependency tree can be
    checked separately from the seven-state graph. -/
theorem pair_direct (M : Cocke.Machine n) (d : Nat → Delay (Direct.Cell (2*n)) Order)
    (c f : Cocke.Ordinary.Config n) :
    (∃ j, Cocke.Ordinary.Run M j c f ∧ M f.state (f.tape f.head) = none) ↔
      ∃ k z, run pair (Direct.board M) d k (ready (Direct.inlet c) (Direct.memory c.tape)) =
        some z ∧ z.pos = Direct.sink f ∧ Direct.inspect z.bits = f.tape :=
  direct M pair_works d c f

/-- All raw terminal states of the concrete barrel model, with no
    hypothetical device or decoder premise. The complete bit store is exact. -/
theorem pair_terminal_exact (M : Cocke.Machine n)
    (d : Nat → Delay (Direct.Cell (2*n)) Order)
    (c : Cocke.Ordinary.Config n) (z : Option (Int × Nat))
    (s : Store (Direct.Cell (2*n))) :
    (∃ k x, run pair (Direct.board M) d k
      (ready (Direct.inlet c) (Direct.memory c.tape)) = some x ∧
      x.pos = .terminal z ∧ x.bits = s) ↔
    ∃ j f, Cocke.Ordinary.Run M j c f ∧ M f.state (f.tape f.head) = none ∧
      z = some (f.head, f.state.val) ∧ s = Direct.memory f.tape := by
  rw [← Direct.terminal_exact M c z s]
  simpa using (observe pair_works (Direct.board M) d
    (ready (Direct.inlet c) (Direct.memory c.tape)) (.terminal z) (· = s))

theorem pair_progress (M : Cocke.Machine n)
    (d : Nat → Delay (Direct.Cell (2*n)) Order) (c : Cocke.Ordinary.Config n) :
    (¬ ∃ j f, Cocke.Ordinary.Run M j c f ∧ M f.state (f.tape f.head) = none) ↔
      ∀ k, ∃ z, run pair (Direct.board M) d k
        (ready (Direct.inlet c) (Direct.memory c.tape)) = some z :=
  direct_divergence M pair_works d c

#print axioms pair_terminal_exact
#print axioms pair_progress
#print axioms direct
#print axioms direct_divergence
#print axioms pair_direct
end MarbleRelay.OneBarrel
