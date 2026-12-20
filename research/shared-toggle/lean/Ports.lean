import Neighbor
import UMCFormal

/-!
# The shared switch at a numbered inlet

Both universality constructions run on `FixedNeighbor.step`. Decode a port
and apply the same two-inlet primitive used by the small latch model and
the single-inlet impossibility theorem. The result is the graph's actual
next position and store, for every wiring and every bank.
-/

namespace UMCFormal
open FixedNeighbor

def entryOfPort (p : Nat) : Entry :=
  if p % 2 == 1 then .line else .switch

def outletNumber : Exit → Nat
  | .zero => 0
  | .one => 1
  | .line => 2

/-- Odd ports toggle blindly. Even ports expose the old bit. -/
theorem step_primitive {C T : Type} [DecidableEq C] (w : Wire C T)
    (c : C) (p : Nat) (s : Store C) :
    step w (.inlet c p) s =
      let i := p / 2
      let (e, next) := primitive (entryOfPort p) ((s c).read 1024 i)
      some (w c i (outletNumber e), replace s c ((s c).put 1024 i next)) := by
  simp only [step, outlet, changed, entryOfPort]
  generalize (p % 2 == 1) = odd
  generalize (s c).read 1024 (p / 2) = old
  cases odd <;> cases old <;> rfl

#print axioms step_primitive
end UMCFormal
