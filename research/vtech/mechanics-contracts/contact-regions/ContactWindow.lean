import Std

/-! Sampled discrete-time contact-window contracts. Their physical validity
must be proved separately. A window is relative to an inlet release event.
Disjoint windows are sufficient for ordered contact ticks, not a theorem
of spatial separation, no impulse coupling, readiness, or dynamics. -/
namespace UMC.Mechanics.ContactWindow

def InWindow (launch first last tick : Nat) : Prop :=
  launch + first ≤ tick ∧ tick ≤ launch + last

theorem ordered {launchA launchB firstA lastA firstB lastB a b : Nat}
    (ha : InWindow launchA firstA lastA a)
    (hb : InWindow launchB firstB lastB b)
    (h : launchA + lastA < launchB + firstB) : a < b := by
  unfold InWindow at ha hb
  omega

theorem separated_by {launchA launchB firstA lastA firstB lastB a b gap : Nat}
    (ha : InWindow launchA firstA lastA a)
    (hb : InWindow launchB firstB lastB b)
    (h : launchA + lastA + gap ≤ launchB + firstB) :
    a + gap ≤ b := by
  unfold InWindow at ha hb
  omega

/-- A uniform conditional sample-derived envelope for the nominal model:
relative active solver contact ticks 496..669. The theorem applies only
if both contact windows are known. A short release gap may itself violate
admissibility; this is not a physical timing qualification. -/
theorem conditional_gap {delay a b : Nat}
    (ha : InWindow 0 496 669 a)
    (hb : InWindow delay 496 669 b)
    (hd : 174 ≤ delay) : a < b :=
  ordered ha hb (by omega)

theorem conditional_margin {delay a b : Nat}
    (ha : InWindow 0 496 669 a)
    (hb : InWindow delay 496 669 b)
    (hd : 173 ≤ delay) : a + (delay - 173) ≤ b := by
  unfold InWindow at ha hb
  omega

/-- One exact sampled case: second launch before first public exit, yet
the two contact intervals are ordered. Evidence linked by verify.py. -/
theorem launch_before_exit_example :
    288 < 712 ∧ ∀ a b, InWindow 0 498 637 a →
      InWindow 288 498 639 b → a < b := by
  constructor
  · decide
  · intro a b ha hb
    exact ordered ha hb (by decide)

#print axioms ordered
#print axioms separated_by
#print axioms conditional_gap
#print axioms conditional_margin
#print axioms launch_before_exit_example
end UMC.Mechanics.ContactWindow
