import NondestructiveRead

namespace UMCFormal.TapeCell

open UMCFormal.NondestructiveRead

inductive Control where | q0 | q1
  deriving DecidableEq, Repr
inductive Direction where | left | right
  deriving DecidableEq, Repr
structure Move where
  control : Control
  direction : Direction
  deriving DecidableEq, Repr

/-- Test cell target table, independent of the wiring implementation. -/
def target : Control → Bool → Move × Bool
  | .q0, false => (⟨.q1,.left⟩, false)
  | .q0, true => (⟨.q0,.right⟩, true)
  | .q1, b => (⟨.q1,.right⟩, !b)

def entry : Control → Entry
  | .q0 => .read
  | .q1 => .toggle

/-- Destination labels of three fixed public wires, not an executing decoder. -/
def port : Output → Move
  | .read false => ⟨.q1,.left⟩
  | .read true => ⟨.q0,.right⟩
  | .toggled => ⟨.q1,.right⟩

def receipt : Option Configuration → Option (Move × Bits)
  | some (.exit o, bs) => some (port o, bs)
  | _ => none

def transitCount : Control → Bool → Nat
  | .q0, false => 12
  | .q0, true => 8
  | .q1, _ => 10

theorem implements_table (q : Control) (b : Bool) :
    receipt (run (transitCount q b) (enter (entry q), init b)) =
    some ((target q b).1, init (target q b).2) := by
  cases q <;> cases b <;> rfl

theorem first_public_boundary (q : Control) (b : Bool) (k : Nat)
    (hk : k < transitCount q b) :
    ∃ i p s, run k (enter (entry q), init b) = some (.atPort i p, s) := by
  have h : time b (entry q) = transitCount q b := by cases q <;> cases b <;> rfl
  exact noEarlyExit b (entry q) k (h ▸ hk)

#print axioms implements_table
#print axioms first_public_boundary

end UMCFormal.TapeCell
