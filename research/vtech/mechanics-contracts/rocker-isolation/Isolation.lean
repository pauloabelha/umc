import Std
/-! Exact slab-separation certificate for the proposed nominal rocker.
The continuous rotation projection and ball shape relation are stated
as premises; this proves a conservative sufficient separation test. -/
namespace UMC.Mechanics.Isolation

/-- The nominal board half-width and half-height are 45 and 2 mm.
The farthest divider corner lies at x=2, y=25 mm from the hinge.
Both radii are strictly below 46 mm. -/
theorem swept_radius_arithmetic :
    (45^2+2^2 : Nat) < 46^2 ∧ (2^2+25^2 : Nat) < 46^2 := by decide

/-- Every point in the rocker has x in this conservative slab, and
every point in the ball has x within radius of its center. The
intervals cannot intersect on the left. Units are any common unit. -/
theorem left_separated {hinge reach center radius point : Int}
    (rocker : hinge-reach ≤ point)
    (ball : point ≤ center+radius)
    (clear : center+radius < hinge-reach) : False := by omega

theorem right_separated {hinge reach center radius point : Int}
    (rocker : point ≤ hinge+reach)
    (ball : center-radius ≤ point)
    (clear : hinge+reach < center-radius) : False := by omega

/-- Nominal geometry at either outlet plane. Board/divider sweep
already included in the 46 mm envelope, 11 mm accounts for the ball. -/
theorem at_left_outlet {x point : Int} (hx : x ≤ 0)
    (rocker : 90-46 ≤ point) (ball : point ≤ x+11) : False := by
  omega

theorem at_right_outlet {x point : Int} (hx : 180 ≤ x)
    (rocker : point ≤ 90+46) (ball : x-11 ≤ point) : False := by
  omega

/-- Persistent isolation follows only under an explicit outward
half-space invariant, not from the first exit alone. -/
theorem isolated_if_outward {T : Type} (center : T → Int)
    (outward : ∀ t, center t ≤ 0 ∨ 180 ≤ center t) :
    ∀ t point, ¬ ((90-46 ≤ point ∧ point ≤ 90+46) ∧
      (center t-11 ≤ point ∧ point ≤ center t+11)) := by
  intro t p h
  rcases outward t with hleft | hright
  · exact at_left_outlet hleft h.1.1 h.2.2
  · exact at_right_outlet hright h.1.2 h.2.1

theorem clearance_now_not_later :
    ∃ x₀ x₁ p : Int,
      x₀ ≤ 0 ∧ 90-46 ≤ p ∧ p ≤ 90+46 ∧ x₁-11 ≤ p ∧ p ≤ x₁+11 := by
  exact ⟨0,90,90,by decide,by decide,by decide,by decide,by decide⟩

#print axioms swept_radius_arithmetic
#print axioms left_separated
#print axioms right_separated
#print axioms at_left_outlet
#print axioms at_right_outlet
#print axioms isolated_if_outward
#print axioms clearance_now_not_later
end UMC.Mechanics.Isolation
