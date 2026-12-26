import Std

/-! Exact rational endpoint arithmetic for the ideal isolated corner.
Dynamics and the friction law are mathematical model assumptions, not
kernel proofs of continuous mechanics or of the Rapier solver. -/
namespace UMC.Mechanics.EdgeRegime

theorem cosine_enclosures :
    9970^2 * 170 < 169 * 10000^2 ∧
    169 * 10000^2 < 9971^2 * 170 ∧
    9949^2 * 100 < 99 * 10000^2 ∧
    99 * 10000^2 < 9950^2 * 100 ∧
    9797^2 * 25 < 24 * 10000^2 ∧
    24 * 10000^2 < 9799^2 * 25 := by decide

theorem initial_sine_small : 1000^2 < 170 * 77^2 := by decide

-- Multiply normal acceleration by the positive common denominator
-- 7 * 10000 * 109 for the lower bound and 7 * 10000 * 111 for the upper.
-- N/m=(17/7)g*cos(theta) - v_lip²/r - (10/7)g*cos(theta_lip).
def lowerNormalNumerator (cosine : Int) : Int :=
    17 * 9810 * cosine * 109 - 676000 * 7 * 10000
      - 10 * 9810 * 9971 * 109

def upperNormalNumerator (cosine : Int) : Int :=
    17 * 9810 * cosine * 111 - 640090 * 7 * 10000
      - 10 * 9810 * 9970 * 111

theorem lowerNormalMonotone {a b : Int} (h : a ≤ b) :
    lowerNormalNumerator a ≤ lowerNormalNumerator b := by
  unfold lowerNormalNumerator
  omega

theorem normal_lip_positive :
    3500 * 10000 * 109 < 9810 * 9970 * 109 - 676000 * 10000 := by decide

theorem normal_at_sine_tenth :
    3500 * 7 * 10000 * 109 < lowerNormalNumerator 9949 := by decide

theorem normal_at_sine_fifth :
    3100 * 7 * 10000 * 109 < lowerNormalNumerator 9797 ∧
    upperNormalNumerator 9799 < 3700 * 7 * 10000 * 111 := by decide

theorem positive_contact_through_interval {c : Int} (h : 9797 ≤ c) :
    0 < lowerNormalNumerator c := by
  have hm := lowerNormalMonotone h
  have hp := normal_at_sine_fifth.1
  omega

-- Required friction F/m=(2/7)g*sin(theta).
-- At sine 1/10, F/m < N/m / 10 when N/m > 3500.
-- At sine 1/5, F/m > N/m / 10 when N/m < 3700.
theorem static_cone_at_tenth : 2 * 9810 < 7 * 3500 := by decide
theorem static_cone_fails_at_fifth : 7 * 3700 < 4 * 9810 := by decide

theorem positive_impulse_after_lip_witness : 459 < 465 := by decide

#print axioms cosine_enclosures
#print axioms initial_sine_small
#print axioms lowerNormalMonotone
#print axioms normal_lip_positive
#print axioms normal_at_sine_tenth
#print axioms normal_at_sine_fifth
#print axioms positive_contact_through_interval
#print axioms static_cone_at_tenth
#print axioms static_cone_fails_at_fifth
#print axioms positive_impulse_after_lip_witness

end UMC.Mechanics.EdgeRegime
