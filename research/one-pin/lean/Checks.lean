import Main

namespace Pin.Control
open PA
/-- Positive control for a fixed spatial point (the pin). -/
def eqTerm (a b : Term) : Formula :=
  .conj (.nonneg (.add a (.neg b))) (.nonneg (.add b (.neg a)))

theorem pin_control (n m : Nat) :
    (eqTerm (.var 0) (.var 3)).eval (tuple n 0 0 m) ↔ U n 0 0 = m := by
  simp only [eqTerm, Formula.eval, Term.eval, tuple, push, U_origin]
  omega

/-- Control for a quantifier, including the index shift under a binder. -/
def twice : Formula := .ex (eqTerm (.var 1) (.add (.var 0) (.var 0)))

theorem quantifier_control (n : Int) :
    twice.eval (tuple n 0 0 0) ↔ ∃ z : Int, n = z + z := by
  simp only [twice, eqTerm, Formula.eval, Term.eval, tuple, push]
  constructor
  · rintro ⟨z,h⟩
    exact ⟨z,by omega⟩
  · rintro ⟨z,h⟩
    exact ⟨z,by omega⟩
end Pin.Control

#print Pin.Admissible
#print Pin.Defines
#print Pin.noJointFormula
#check Pin.noAxisZero
#print axioms Pin.U
#print axioms Pin.least_exists
#print axioms Pin.U_least
#print axioms Pin.U_admissible
#print axioms Pin.U_origin
#print axioms Pin.parabola_admissible
#print axioms Pin.square_bound
#print axioms Pin.axis_unbounded
#print axioms Pin.axis_hit
#print axioms Pin.PA.finiteResiduals
#print axioms Pin.uniformWitness
#print axioms Pin.noAxisZero
#print axioms Pin.noJointFormula
#print axioms Pin.Control.pin_control
#print axioms Pin.Control.quantifier_control

#print axioms Pin.constant_admissible
#print axioms Pin.site_minimum
#print axioms Pin.PA.splitTerm
#print axioms Pin.PA.lowBound
#print axioms Pin.PA.atomic
#print axioms Pin.PA.residualEx
#print axioms Pin.combine_tuple
