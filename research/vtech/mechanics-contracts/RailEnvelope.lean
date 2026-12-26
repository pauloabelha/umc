import Std

/-! Exact rational arithmetic for a deliberately ideal straight, level rail.
Length 300 mm is a source-model research dimension, not a stock measurement.
Speed n/d mm/s; time p/q seconds. Constant speed/no-loss and retained contact
are model premises, not conclusions of this proof. -/
namespace UMC.Mechanics.IdealRail

def Admit (n d : Nat) : Prop :=
  0 < d ∧ 400*d ≤ n ∧ n ≤ 500*d

def TimeAtMost (n d p q : Nat) : Prop := p*n ≤ 300*d*q

/-- No division or floating-point approximation: tau = 300*d/n seconds.
Nonzero speed and denominator are consequences of the inlet envelope. -/
theorem time_defined {n d : Nat} (h : Admit n d) :
    0 < 300*d ∧ 0 < n := by
  unfold Admit at h
  omega

/-- Bounds on tau, 3/5 <= tau <= 3/4 seconds, by cross multiplication. -/
theorem duration_bounds {n d : Nat} (h : Admit n d) :
    3*n ≤ 5*(300*d) ∧ 4*(300*d) ≤ 3*n := by
  unfold Admit at h
  omega

/-- x(tau) = 300 mm for the constant-speed analytic model. -/
theorem exact_exit (n d : Nat) :
    n*(300*d) = 300*(d*n) := by ac_rfl

/-- For any rational nonnegative time p/q before tau, position is still before
the outlet. The strict comparison is exactly rational time ordering after
clearing denominators. -/
theorem before_exit {n d p q : Nat}
    (h : p*n < (300*d)*q) :
    n*p < 300*(d*q) := by
  simpa [Nat.mul_comm p n, Nat.mul_assoc] using h

theorem nonvacuous : Admit 400 1 ∧ Admit 500 1 := by simp [Admit]

/-- Receiver speed envelope 300..700 mm/s contains this rail's full entry/exit
speed interval under the no-loss hypothesis. Geometry/spin/settling not proved. -/
theorem speed_compatible {n d : Nat} (h : Admit n d) :
    300*d ≤ n ∧ n ≤ 700*d := by
  unfold Admit at h
  omega

/-- Receiver requiring at least 450 mm/s cannot accept the entire envelope. -/
theorem strict_receiver_counterexample :
    ∃ n d, Admit n d ∧ n < 450*d := by
  exact ⟨400,1,by simp [Admit],by decide⟩

#print axioms time_defined
#print axioms duration_bounds
#print axioms exact_exit
#print axioms before_exit
#print axioms nonvacuous
#print axioms speed_compatible
#print axioms strict_receiver_counterexample
end UMC.Mechanics.IdealRail
