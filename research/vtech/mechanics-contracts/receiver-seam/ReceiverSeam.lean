import Std
/-! Conditional separation predicates for a moving rocker, a connected
receiver, and the earlier internal proof cut. Coordinates are integer
millimetres (or consistent exact subunits); this is projection arithmetic,
not a theorem about the full hybrid trajectory. -/
namespace UMC.Mechanics.ReceiverSeam

/-- A receiver beyond the expanded right guard cannot contact before
the bare-fixture guard is crossed. No claim of eventual catch. -/
theorem right_guard_noninterference {x p r guard receiverMin : Int}
    (pre : x ≤ guard) (gap : guard+r < receiverMin)
    (ball : p ≤ x+r) (receiver : receiverMin ≤ p) : False := by omega

theorem left_guard_noninterference {x p r guard receiverMax : Int}
    (pre : guard ≤ x) (gap : receiverMax < guard-r)
    (ball : x-r ≤ p) (receiver : p ≤ receiverMax) : False := by omega

/-- Contact with a plane at 200 mm is possible at centre 189 mm,
before the 193 mm bare-fixture guard, for a radius-11 sphere. -/
theorem right_early_contact :
    ∃ x p : Int, x < 193 ∧ p = 200 ∧ p = x+11 := by
  exact ⟨189,200,by decide,rfl,by decide⟩

/-- For the nominal connected geometry the conservative right
receiver begins no earlier than 179 mm, and the moving rocker ends
no later than 136 mm. Centre [148,167] clears both, regardless of
the marble's y/z coordinates. The fixed outlet floor may still act. -/
theorem right_corridor_rocker_clear {x p : Int}
    (hx : 148 ≤ x) (ball : x-11 ≤ p) (rocker : p ≤ 136) : False := by omega

theorem right_corridor_receiver_clear {x p : Int}
    (hx : x ≤ 167) (ball : p ≤ x+11) (receiver : 179 ≤ p) : False := by omega

/-- Mirror corridor with 1 mm conservative receiver margin. -/
theorem left_corridor_rocker_clear {x p : Int}
    (hx : x ≤ 32) (ball : p ≤ x+11) (rocker : 44 ≤ p) : False := by omega

theorem left_corridor_receiver_clear {x p : Int}
    (hx : 13 ≤ x) (ball : x-11 ≤ p) (receiver : p ≤ 1) : False := by omega

theorem corridors_nonempty :
    (∃ x : Int, 148 ≤ x ∧ x ≤ 167) ∧
    (∃ x : Int, 13 ≤ x ∧ x ≤ 32) := by
  exact ⟨⟨148,by decide,by decide⟩,⟨32,by decide,by decide⟩⟩

/-- A safe intermediate cut is not a proof against later return.
The centre may re-enter the swept moving-rocker slab. -/
theorem corridor_not_persistent :
    ∃ x₀ x₁ p : Int, 148 ≤ x₀ ∧ x₀ ≤ 167 ∧
      44 ≤ p ∧ p ≤ 136 ∧ x₁-11 ≤ p ∧ p ≤ x₁+11 := by
  exact ⟨148,130,130,by decide,by decide,by decide,by decide,by decide,by decide⟩

#print axioms right_guard_noninterference
#print axioms left_guard_noninterference
#print axioms right_early_contact
#print axioms right_corridor_rocker_clear
#print axioms right_corridor_receiver_clear
#print axioms left_corridor_rocker_clear
#print axioms left_corridor_receiver_clear
#print axioms corridors_nonempty
#print axioms corridor_not_persistent
end UMC.Mechanics.ReceiverSeam
