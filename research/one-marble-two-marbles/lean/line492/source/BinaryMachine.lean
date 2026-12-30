/-! The finite transition table of a binary Turing machine. -/
namespace Cocke

structure Action (n : Nat) where
  write : Bool
  left : Bool
  next : Fin n
deriving DecidableEq

abbrev Machine (n : Nat) := Fin n → Bool → Option (Action n)

/-- Both constructions in §15 run this same two-state transition table.
    Starting over a blank tape, leave 1 at the origin and the chosen bit to its right. -/
def Examples.writer (bit : Bool) : Machine 2 := fun q read =>
  if q = 0 then some ⟨true, false, 1⟩
  else if read then none else some ⟨bit, true, 1⟩

end Cocke
