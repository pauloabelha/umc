import OneBarrel

namespace BarrelMutation
open MarbleRelay.OneBarrel

/-- Negative control: first helper phase leaves for the barrel instead of D. -/
def skipWrite (s : Room) : Option Room :=
  match s.helper with
  | .phase =>
    let (p, b) := route s.hPhase .barrel .barrel
    some { s with helper := p, hPhase := b }
  | _ => moveH s

def tickWithoutWrite (s : Room) : Option Room :=
  match s.control, s.helper with
  | .barrel, .barrel => some { s with control := .sorter, helper := .sorter }
  | _, _ => (moveC s).or (skipWrite s)

/-- A correct outlet and a valid receipt do not imply a correct write. -/
theorem wrong_bit_despite_exit :
    travel (fun _ s => tickWithoutWrite s) 8 (start true false .waiting) =
      some ⟨2, false, .sorting⟩ := by decide +kernel

/-- The 14-contact bound is attained from an admissible pending return. -/
def worstOrder : MarbleRelay.Order := fun i => i = 11 || i = 12

theorem sharp_bound :
    follow worstOrder 13 (start true false .sorting) = none ∧
    follow worstOrder 14 (start true false .sorting) = some ⟨2, true, .waiting⟩ ∧
    record listen worstOrder [] 14 (start true false .sorting) =
      some (itinerary true false) := by decide +kernel

#print axioms wrong_bit_despite_exit
#print axioms sharp_bound
end BarrelMutation
