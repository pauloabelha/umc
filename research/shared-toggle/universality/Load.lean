import BatchSize
import Relay

/-!
# A barrel that waits for the last marble

The trigger sees the number of controls and helpers currently in the
barrel. A stream fixes their order of arrival, including which arrives
last. Both the one-barrel and two-barrel constructions use this law.

The three-load criterion below needs monotonicity. The general theorem
about release does not need it. Neither theorem infers real dynamics
from static weights.
-/

namespace MarbleRelay.Batch
open Marble

/-- One control and m helpers, in any order. -/
structure Stream (m : Nat) where
  balls : List Marble
  one : balls.count control = 1
  many : balls.count helper = m

def standard (m : Nat) : Stream m :=
  ⟨control :: List.replicate m helper, by simp [List.count_replicate],
    by simp⟩

abbrev Trigger := Nat → Nat → Bool

def Exact (tip : Trigger) (m : Nat) : Prop :=
  ∀ p n, p ≤ 1 → n ≤ m → (tip p n = true ↔ p = 1 ∧ n = m)

/-- A premature release or an incomplete tip fails the check. -/
def fill (tip : Trigger) (p n : Nat) : List Marble → Bool
  | [] => tip p n
  | .control :: xs => !tip p n && fill tip (p+1) n xs
  | helper :: xs => !tip p n && fill tip p (n+1) xs

variable {m : Nat} {tip : Trigger}

theorem release (ok : Exact tip m) (xs : Stream m) :
    fill tip 0 0 xs.balls = true := by
  have part (ys : List Marble) (p n : Nat)
      (c : p + ys.count control = 1) (h : n + ys.count helper = m) :
      fill tip p n ys = true := by
    induction ys generalizing p n with
    | nil =>
      simp only [List.count_nil,Nat.add_zero] at c h
      exact (ok p n (by omega) (by omega)).mpr ⟨c,h⟩
    | cons a ys ih =>
      have step : tip p n = false := by
        cases e : tip p n with
        | false => rfl
        | true =>
          have both := (ok p n (by omega) (by omega)).mp e
          cases a <;> simp at c h <;> omega
      cases a <;> simp at c h <;>
        simp only [fill,step,Bool.not_false,Bool.true_and] <;> apply ih <;> omega
  exact part _ _ _ (by simp [xs.one]) (by simp [xs.many])

/-- A larger load never turns a positive trigger off. -/
def Monotone (tip : Trigger) : Prop :=
  ∀ ⦃p h q k⦄, p ≤ q → h ≤ k → tip p h = true → tip q k = true

/-- The two maximal proper loads each lack one marble. Testing them
    and the full load suffices for a monotone, count-based trigger. -/
theorem three_loads (pos : 0 < m) (mono : Monotone tip) :
    Exact tip m ↔ tip 1 m = true ∧ tip 0 m = false ∧ tip 1 (m-1) = false := by
  constructor
  · intro ok
    refine ⟨(ok 1 m (by decide) (Nat.le_refl _)).mpr ⟨rfl, rfl⟩, ?_, ?_⟩
    · exact Bool.eq_false_iff.mpr fun h =>
        Nat.zero_ne_one ((ok 0 m (by decide) (Nat.le_refl _)).mp h).1
    · exact Bool.eq_false_iff.mpr fun h =>
        Nat.ne_of_lt (Nat.sub_lt pos (by decide)) ((ok 1 (m-1) (by decide) (Nat.sub_le _ _)).mp h).2
  · rintro ⟨full, helpers, short⟩ p h hp hh
    constructor
    · intro fired
      have control : ¬ p ≤ 0 := fun le =>
        Bool.false_ne_true (helpers.symm.trans (mono le hh fired))
      have all : ¬ h ≤ m-1 := fun le =>
        Bool.false_ne_true (short.symm.trans (mono hp le fired))
      exact ⟨Nat.le_antisymm hp (Nat.lt_of_not_ge control),
        Nat.le_antisymm hh (Nat.le_of_not_lt fun lt => all (Nat.le_sub_one_of_lt lt))⟩
    · rintro ⟨rfl, rfl⟩
      exact full

def additive (threshold heavy light : Nat) : Trigger :=
  fun p h => decide (threshold ≤ p * heavy + h * light)

/-- An additive trigger fixes the group size before any program is chosen. -/
theorem additive_exact {threshold heavy light : Nat}
    (pos : 0 < light) (mass : light ≤ heavy) (hold : heavy < threshold) :
    let m := helpers threshold heavy light
    0 < m ∧ Exact (additive threshold heavy light) m := by
  obtain ⟨h,ok⟩ := threshold_exact pos mass hold
  exact ⟨h,fun p n hp hn => by simp only [additive, decide_eq_true_eq,ok p n hp hn]⟩

#print axioms release
#print axioms three_loads
#print axioms additive_exact
end MarbleRelay.Batch
