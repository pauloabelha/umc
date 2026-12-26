import Std

/-! Conditional barrier certificate for an isolated rocker. The discrete
inequalities operate on energy quanta. The continuous pose crossing,
isolation, and energy estimates must be supplied by the physical model. -/
namespace UMC.Mechanics.Retention

/-- Every upright witness needs at least the barrier rise from the initial
potential and some nonnegative kinetic energy; cumulative supplied work is
bounded and irreversible loss is nonnegative. -/
theorem upright_impossible {initial height kinetic uprightK work loss budget barrier : Nat}
    (balance : initial + kinetic + work = height + uprightK + loss)
    (rise : initial + barrier ≤ height)
    (bounded : work ≤ budget)
    (margin : kinetic + budget < barrier) : False := by omega

/-- Continuous crossing is an explicit implementation obligation.
The theorem does not infer it from a discretized pose sequence. Each
possible wrong-side endpoint must supply an intervening upright snapshot
with the stated energy law. -/
theorem retains_side {State : Type} (wrongSide : State → Prop)
    (reachable : State → Prop) {potential kinetic budget barrier : Nat}
    (margin : kinetic + budget < barrier)
    (crossing : ∀ s, reachable s → wrongSide s →
      ∃ upHeight upK work loss : Nat,
        potential + kinetic + work = upHeight + upK + loss ∧
        potential + barrier ≤ upHeight ∧ work ≤ budget) :
    ∀ s, reachable s → ¬ wrongSide s := by
  intro s hs hw
  obtain ⟨h,k,w,l,e,r,b⟩ := crossing s hs hw
  exact upright_impossible e r b margin

/-- Equality does not exclude an upright witness. -/
theorem strict_margin_needed :
    ∃ initial height kinetic upK work loss barrier : Nat,
      initial + kinetic + work = height + upK + loss ∧
      initial + barrier ≤ height ∧ kinetic = barrier := by
  exact ⟨0,10,10,0,0,0,10,rfl,Nat.le_refl _,rfl⟩

/-- Even zero initial kinetic energy does not suffice with external work. -/
theorem external_work_matters :
    ∃ initial height work barrier : Nat,
      initial + work = height ∧ initial + barrier ≤ height ∧ 0 < barrier := by
  exact ⟨0,10,10,10,rfl,Nat.le_refl _,by decide⟩

/-- Nominal uniform-box inertia about the source hinge in mg mm².
Scale by 48 to avoid divisions and the 12.5 mm offset fraction. -/
theorem nominal_hinge_inertia :
    (48 * 303000 : Nat) =
      4 * 200 * (90^2 + 4^2) + 4 * 800 * (4^2 + 25^2) +
      12 * 800 * 25^2 := by decide

/-- Nominal center-of-mass height, mm, from two source mass fractions. -/
theorem nominal_com_height : (2 * 1000 * 10 : Nat) = 800 * 25 := by decide

/-- Kinetic energy upper bound in nJ at 6 rad/s, under nominal I.
The right side is twice the kinetic energy in pJ. -/
theorem nominal_kinetic : (2 * 1000 * 5454 : Nat) = 303000 * 6^2 := by decide

/-- Rational Taylor lower bound for the nominal gravity rise at 0.35 rad.
The continuous cos inequality and monotonicity on the allowed angle range
are analytic obligations stated in the accompanying derivation. -/
theorem nominal_barrier_lower_arithmetic :
    (5947 * 24 * 100^4 : Nat) <
      98100 * (12 * 35^2 * 100^2 - 35^4) := by decide

/-- A conservative integer nJ margin; use only if the physical bounds hold. -/
theorem nominal_margin : (5454 + 492 : Nat) < 5947 := by decide

theorem robust_integer_certificate {kinetic work barrier : Nat}
    (k : kinetic ≤ 5454) (w : work ≤ 492) (b : 5947 ≤ barrier) :
    kinetic + work < barrier := by omega

#print axioms upright_impossible
#print axioms retains_side
#print axioms strict_margin_needed
#print axioms external_work_matters
#print axioms nominal_hinge_inertia
#print axioms nominal_com_height
#print axioms nominal_kinetic
#print axioms nominal_barrier_lower_arithmetic
#print axioms nominal_margin
#print axioms robust_integer_certificate
end UMC.Mechanics.Retention
