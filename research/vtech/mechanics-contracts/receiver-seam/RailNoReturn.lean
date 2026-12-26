import Std
/-! Ideal single-floor Coulomb-friction projection, in consistent exact
integer speed units. Here u is the rolling-equivalent outward component
-r*omega_z (with the appropriate mirrored sign). For a sphere the
linear and angular increments share one tangential impulse. The model
below deliberately overapproximates their ratio, but requires that
friction oppose existing slip and not overshoot rolling. No wall,
external longitudinal force or reverse impulse is assumed. -/
namespace UMC.Mechanics.RailNoReturn

structure Motion where
  v : Int
  u : Int
  deriving DecidableEq

def InEnvelope (lo hi : Int) (s : Motion) : Prop :=
  lo ≤ s.v ∧ s.v ≤ hi ∧ lo ≤ s.u ∧ s.u ≤ hi

inductive FrictionStep : Motion → Motion → Prop
  | slowTranslation (s : Motion) (a b : Int)
      (ha : 0 ≤ a) (hb : 0 ≤ b) (noOvershoot : a+b ≤ s.v-s.u) :
      FrictionStep s ⟨s.v-a,s.u+b⟩
  | speedTranslation (s : Motion) (a b : Int)
      (ha : 0 ≤ a) (hb : 0 ≤ b) (noOvershoot : a+b ≤ s.u-s.v) :
      FrictionStep s ⟨s.v+a,s.u-b⟩
  | coast (s : Motion) : FrictionStep s s

/-- The translation/rolling hull is invariant for every allowed
friction update, regardless of impulse split. -/
theorem envelope_step {lo hi : Int} {s t : Motion}
    (hs : InEnvelope lo hi s) (h : FrictionStep s t) :
    InEnvelope lo hi t := by
  cases h <;> simp only [InEnvelope] at hs ⊢ <;> omega

inductive Run : Motion → Motion → Prop
  | nil (s : Motion) : Run s s
  | cons {s t u : Motion} : FrictionStep s t → Run t u → Run s u

theorem envelope_run {lo hi : Int} {s t : Motion}
    (hs : InEnvelope lo hi s) (r : Run s t) :
    InEnvelope lo hi t := by
  induction r with
  | nil => exact hs
  | cons step rest ih => exact ih (envelope_step hs step)

/-- Positive lower speed remains positive for every finite prefix.
This does not establish a continuous contact law or progress under an
arbitrary collision model. -/
theorem positive_translation {lo hi : Int} {s t : Motion}
    (hl : 0 < lo) (hs : InEnvelope lo hi s) (r : Run s t) :
    0 < t.v := by
  exact Int.lt_of_lt_of_le hl (envelope_run hs r).1

/-- A nonnegative-speed ballistic/drift segment cannot decrease the
outward coordinate. Units for v*dt and position are consistent. -/
theorem no_backward_drift {x v dt : Int}
    (hv : 0 ≤ v) (hd : 0 ≤ dt) : x ≤ x+v*dt := by
  have hn := Int.mul_nonneg hv hd
  omega

/-- If overshoot is admitted, a friction-only sign assertion is not
enough to prevent longitudinal reversal. -/
theorem overshoot_counterexample :
    ∃ s : Motion, ∃ a : Int, 0<s.v ∧ 0<s.u ∧ 0≤a ∧
      s.u<s.v ∧ s.v-a<0 := by
  exact ⟨⟨2,1⟩,3,by decide,by decide,by decide,by decide,by decide⟩

#print axioms envelope_step
#print axioms envelope_run
#print axioms positive_translation
#print axioms no_backward_drift
#print axioms overshoot_counterexample
end UMC.Mechanics.RailNoReturn
