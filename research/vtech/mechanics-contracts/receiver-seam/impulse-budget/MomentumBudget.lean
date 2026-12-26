import Std
/-! Conditional longitudinal momentum-budget invariant.
All quantities are integer-scaled exact momentum units. Each measured
contact bound is distinct from the certified residual-error bound.
The proof does not supply physical impulse completeness or calibration. -/
namespace UMC.Mechanics.MomentumBudget

structure StepBound (p q cost : Int) : Prop where
  costNonneg : 0 ≤ cost
  lower : p-cost ≤ q

/-- A conservative contact budget plus a validated residual bound
can be used as the cost of one longitudinal impulse update. -/
theorem with_residual {p q contact error : Int}
    (hc : 0 ≤ contact) (he : 0 ≤ error)
    (lower : p-contact-error ≤ q) :
    StepBound p q (contact+error) := by
  exact ⟨by omega,by omega⟩

inductive Run : Int → Int → Int → Prop
  | nil (p : Int) : Run p p 0
  | cons {p q r c d : Int} :
      StepBound p q c → Run q r d → Run p r (c+d)

theorem run_budget {p q c : Int} (r : Run p q c) :
    0 ≤ c ∧ p-c ≤ q := by
  induction r with
  | nil => omega
  | cons step rest ih =>
    have h := step.costNonneg
    have h' := step.lower
    omega

theorem positive_endpoint {p q c : Int} (r : Run p q c)
    (margin : c < p) : 0 < q := by
  have h := (run_budget r).2
  omega

/-- If the same run is split at any intermediate checkpoint with
nonnegative suffix budget, the full budget protects the prefix. -/
theorem positive_prefix {p q r c d : Int}
    (pre : Run p q c) (suffix : Run q r d)
    (full : c+d < p) : 0 < q := by
  have h := (run_budget suffix).1
  exact positive_endpoint pre (by omega)

/-- Merely observing contact cost below initial momentum does not
certify a positive result if an unaccounted adverse impulse is possible. -/
theorem missing_residual_counterexample :
    ∃ p q contact error : Int, 0<p ∧ 0≤contact ∧ contact<p ∧
      0≤error ∧ p-contact-error≤q ∧ q≤0 := by
  exact ⟨5,0,1,4,by decide,by decide,by decide,by decide,by decide,by decide⟩

#print axioms with_residual
#print axioms run_budget
#print axioms positive_endpoint
#print axioms positive_prefix
#print axioms missing_residual_counterexample
end UMC.Mechanics.MomentumBudget
