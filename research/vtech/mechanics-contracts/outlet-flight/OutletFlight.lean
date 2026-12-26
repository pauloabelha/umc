import Std
/-! Conditional non-contact flight outside the nominal single-rocker
fixture. Integer coordinates use any common exact length unit.
The linear displacement model states zero horizontal force, not the
whole contact dynamics. -/
namespace UMC.Mechanics.OutletFlight

/-- Out-floor horizontal half-width is 21 + 6 / sqrt(1773) mm,
strictly less than 22 since sqrt(1773) > 6. -/
theorem floor_margin_arithmetic : (6 : Nat)^2 < 42^2+3^2 := by decide

/-- The inner walls are bounded by 9.5 mm half-width:
half thickness <= 2 mm and projected half-depth = 7.5 mm.
Coordinates doubled to avoid fractions. -/
theorem wall_bounds_arithmetic :
    (-2 : Int) ≤ 127-19 ∧ 233+19 ≤ 362 := by decide

/-- At the first public outlet the center may still overlap the
projected fixture interval. A projection overlap is not contact. -/
theorem first_exit_not_fixture_clear :
    ∃ x p : Int, x ≤ 0 ∧ -1 ≤ p ∧ p ≤ 181 ∧
      x-11 ≤ p ∧ p ≤ x+11 := by
  exact ⟨0,0,by decide,by decide,by decide,by decide,by decide⟩

/-- Once entirely beyond the expanded fixture, every point of the
ball remains disjoint under nonnegative outward displacement. -/
theorem left_free_segment {x d r lo p : Int}
    (hd : 0 ≤ d) (h : x+r < lo)
    (body : lo ≤ p) (ball : p ≤ x-d+r) : False := by omega

theorem right_free_segment {x d r hi p : Int}
    (hd : 0 ≤ d) (h : hi < x-r)
    (body : p ≤ hi) (ball : x+d-r ≤ p) : False := by omega

/-- Ballistic x(t)=x0-v*t on the left with outward speed v >= 0.
No horizontal impulse or acceleration may occur over this segment. -/
theorem left_ballistic {x v t p : Int}
    (hv : 0 ≤ v) (ht : 0 ≤ t) (hx : x ≤ -13)
    (body : -1 ≤ p) (ball : p ≤ x-v*t+11) : False := by
  exact left_free_segment (Int.mul_nonneg hv ht) (by omega) body ball

theorem right_ballistic {x v t p : Int}
    (hv : 0 ≤ v) (ht : 0 ≤ t) (hx : 193 ≤ x)
    (body : p ≤ 181) (ball : x+v*t-11 ≤ p) : False := by
  exact right_free_segment (Int.mul_nonneg hv ht) (by omega) body ball

/-- This fixture theorem cannot imply a ready downstream receiver:
the receiver may simply have no admissible input. -/
theorem separation_not_receiver_admission :
    ∃ x : Int, x ≤ -13 ∧ ¬ (0 ≤ x ∧ x ≤ 180) := by
  exact ⟨-13,by decide,by decide⟩

#print axioms floor_margin_arithmetic
#print axioms wall_bounds_arithmetic
#print axioms first_exit_not_fixture_clear
#print axioms left_free_segment
#print axioms right_free_segment
#print axioms left_ballistic
#print axioms right_ballistic
#print axioms separation_not_receiver_admission
end UMC.Mechanics.OutletFlight
