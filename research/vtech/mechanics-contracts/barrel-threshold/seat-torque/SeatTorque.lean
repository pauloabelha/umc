import Std
/-! Exact two-seat, quasistatic moment screen. Moment units are mass times
horizontal arm (gravitational acceleration absorbed in the threshold).
The actual toy need not have distinct stable seats. -/
namespace UMC.Mechanics.SeatTorque

/-- Pairing heavy with long rather than short increases the moment by
the product of the two differences. Exact identity; no floating point. -/
theorem swap_gain (m dm a da : Nat) :
    (m+dm)*(a+da)+m*a = (m+dm)*a+m*(a+da)+dm*da := by
  simp only [Nat.mul_add, Nat.add_mul]
  omega

theorem opposite_pairing_le_same (light heavy short long : Nat)
    (hm : light ≤ heavy) (ha : short ≤ long) :
    heavy*short+light*long ≤ heavy*long+light*short := by
  have he : heavy = light+(heavy-light) := by omega
  have ae : long = short+(long-short) := by omega
  have h := swap_gain light (heavy-light) short (long-short)
  -- Rewrite only the composite expressions in the identity.
  rw [← he, ← ae] at h
  omega

/-- Exactly the possible occupancies: either role alone in either seat,
two roles in different seats, or empty. No double occupancy. -/
inductive Occupancy
  | empty | cShort | cLong | wShort | wLong | direct | crossed
  deriving DecidableEq

def full : Occupancy → Prop
  | .direct | .crossed => True
  | _ => False

def moment (c w a b : Nat) : Occupancy → Nat
  | .empty => 0
  | .cShort => c*a
  | .cLong => c*b
  | .wShort => w*a
  | .wLong => w*b
  | .direct => c*a+w*b
  | .crossed => c*b+w*a

def maxProper (c w a b : Nat) : Nat :=
  max c w * max a b

def minFull (c w a b : Nat) : Nat :=
  min (c*a+w*b) (c*b+w*a)

theorem proper_le_max {c w a b : Nat} {o : Occupancy}
    (h : ¬ full o) : moment c w a b o ≤ maxProper c w a b := by
  cases o with
  | empty => exact Nat.zero_le _
  | cShort => exact Nat.mul_le_mul (Nat.le_max_left _ _) (Nat.le_max_left _ _)
  | cLong => exact Nat.mul_le_mul (Nat.le_max_left _ _) (Nat.le_max_right _ _)
  | wShort => exact Nat.mul_le_mul (Nat.le_max_right _ _) (Nat.le_max_left _ _)
  | wLong => exact Nat.mul_le_mul (Nat.le_max_right _ _) (Nat.le_max_right _ _)
  | direct => exact False.elim (h trivial)
  | crossed => exact False.elim (h trivial)

theorem min_le_full {c w a b : Nat} {o : Occupancy}
    (h : full o) : minFull c w a b ≤ moment c w a b o := by
  cases o <;> simp_all [full,moment,minFull] <;> omega

theorem max_realized (c w a b : Nat) :
    ∃ o, ¬ full o ∧ moment c w a b o = maxProper c w a b := by
  by_cases hm : w ≤ c
  · by_cases ha : b ≤ a
    · exact ⟨.cShort,by simp [full],by simp only [moment,maxProper,Nat.max_eq_left hm,Nat.max_eq_left ha]⟩
    · have hb : a ≤ b := by omega
      exact ⟨.cLong,by simp [full],by simp only [moment,maxProper,Nat.max_eq_left hm,Nat.max_eq_right hb]⟩
  · have hw : c ≤ w := by omega
    by_cases ha : b ≤ a
    · exact ⟨.wShort,by simp [full],by simp only [moment,maxProper,Nat.max_eq_right hw,Nat.max_eq_left ha]⟩
    · have hb : a ≤ b := by omega
      exact ⟨.wLong,by simp [full],by simp only [moment,maxProper,Nat.max_eq_right hw,Nat.max_eq_right hb]⟩

theorem min_realized (c w a b : Nat) :
    ∃ o, full o ∧ moment c w a b o = minFull c w a b := by
  by_cases h : c*a+w*b ≤ c*b+w*a
  · exact ⟨.direct,by simp [full],by simp only [moment,minFull,Nat.min_eq_left h]⟩
  · have h' : c*b+w*a ≤ c*a+w*b := by omega
    exact ⟨.crossed,by simp [full],by simp only [moment,minFull,Nat.min_eq_right h']⟩

theorem moment_mono (o : Occupancy) {cL cH wL wH aL aH bL bH : Nat}
    (hc : cL ≤ cH) (hw : wL ≤ wH) (ha : aL ≤ aH) (hb : bL ≤ bH) :
    moment cL wL aL bL o ≤ moment cH wH aH bH o := by
  have hca := Nat.mul_le_mul hc ha
  have hcb := Nat.mul_le_mul hc hb
  have hwa := Nat.mul_le_mul hw ha
  have hwb := Nat.mul_le_mul hw hb
  cases o <;> simp [moment] <;> omega

/-- Least full moment must meet the largest threshold, and largest
proper moment must strictly miss the smallest threshold. -/
def screen (cL cH wL wH aL aH bL bH tL tH : Nat) : Prop :=
  maxProper cH wH aH bH < tL ∧ tH ≤ minFull cL wL aL bL

theorem robust_iff_screen {cL cH wL wH aL aH bL bH tL tH : Nat}
    (hc : cL ≤ cH) (hw : wL ≤ wH) (ha : aL ≤ aH) (hb : bL ≤ bH)
    (ht : tL ≤ tH) :
    (∀ (o : Occupancy) (m t : Nat),
      moment cL wL aL bL o ≤ m → m ≤ moment cH wH aH bH o →
      tL ≤ t → t ≤ tH → (t ≤ m ↔ full o)) ↔
    screen cL cH wL wH aL aH bL bH tL tH := by
  constructor
  · intro h
    constructor
    · obtain ⟨o,hn,hm⟩ := max_realized cH wH aH bH
      have hr := h o (moment cH wH aH bH o) tL
        (moment_mono o hc hw ha hb) (Nat.le_refl _) (Nat.le_refl _) ht
      have hbad : ¬ tL ≤ moment cH wH aH bH o := fun x => hn (hr.mp x)
      omega
    · obtain ⟨o,hf,hm⟩ := min_realized cL wL aL bL
      have hr := h o (moment cL wL aL bL o) tH
        (Nat.le_refl _) (moment_mono o hc hw ha hb) ht (Nat.le_refl _)
      have hp := hr.mpr hf
      omega
  · intro h o m t hlo hhi htl hth
    rcases h with ⟨hproper,hfull⟩
    constructor
    · intro ht
      by_cases hf : full o
      · exact hf
      · have hp := proper_le_max (c:=cH) (w:=wH) (a:=aH) (b:=bH) hf
        exfalso
        omega
    · intro hf
      have hl := min_le_full (c:=cL) (w:=wL) (a:=aL) (b:=bL) hf
      omega

theorem order_counterexample :
    maxProper 5 8 12 20 = 160 ∧
    moment 5 8 12 20 .direct = 220 ∧
    moment 5 8 12 20 .crossed = 196 ∧
    (160:Nat) < 208 ∧ 208 ≤ 220 ∧ 196 < 208 := by decide

#print axioms swap_gain
#print axioms opposite_pairing_le_same
#print axioms proper_le_max
#print axioms min_le_full
#print axioms max_realized
#print axioms min_realized
#print axioms moment_mono
#print axioms robust_iff_screen
#print axioms order_counterexample
end UMC.Mechanics.SeatTorque
