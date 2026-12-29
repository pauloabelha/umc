import Std

/-!
A scored Černý wheel. States are numbered from zero.
Every a advances. A b advances and scores only on the last spoke.
-/
namespace MarbleDiscrepancy.Cerny

inductive Letter | a | b deriving DecidableEq
open Letter

/-- The final spoke and total score, starting at q. -/
def run (n : Nat) : Nat → List Letter → Nat × Nat
  | q, [] => (q, 0)
  | q, a :: w => run n (if q + 1 = n then 0 else q + 1) w
  | q, b :: w =>
    if q + 1 = n then ((run n 0 w).1, (run n 0 w).2 + 1) else run n q w

private theorem advance (n q k : Nat) (w : List Letter) (h : q + k < n) :
    run n q (List.replicate k a ++ w) = run n (q + k) w := by
  induction k generalizing q with
  | zero => simp
  | succ k ih =>
    rw [List.replicate_succ, List.cons_append, run, if_neg (by omega),
      ih (q+1) (by omega), show q+1+k = q+(k+1) by omega]

/-- The n spokes form a closed, strongly connected set. -/
theorem wheel (n q : Nat) (h : q < n) :
    (∀ w, (run n q w).1 < n) ∧ ∀ p, p < n → ∃ w, (run n q w).1 = p := by
  constructor
  · intro w
    induction w generalizing q with
    | nil => exact h
    | cons l w ih =>
      cases l <;> by_cases e : q+1 = n <;> simp only [run, e, if_true, if_false] <;>
        apply ih <;> omega
  · intro p hp
    refine ⟨List.replicate (n-(q+1)) a ++ a :: (List.replicate p a ++ []), ?_⟩
    rw [advance _ _ _ _ (by omega), run, if_pos (by omega), advance _ _ _ _ (by omega)]
    simp [run]

/-- Advances are exactly the a's plus the score. Every point completes a lap. -/
private theorem account (n q : Nat) (w : List Letter) :
    w.count a + (run n q w).2 ≤ w.length ∧
    ∃ laps, (run n q w).2 ≤ laps ∧
      q + w.count a + (run n q w).2 = (run n q w).1 + n * laps := by
  induction w generalizing q with
  | nil => exact ⟨by simp [run], 0, by simp [run], by simp [run]⟩
  | cons l w ih =>
    by_cases h : q+1 = n
    · obtain ⟨le, t, ht, eq⟩ := ih 0
      cases l <;> simp [run, h] <;>
        exact ⟨by omega, t+1, by omega, by rw [Nat.mul_succ]; omega⟩
    · cases l with
      | a =>
        obtain ⟨le, t, ht, eq⟩ := ih (q+1)
        simp [run, h]
        exact ⟨by omega, t, ht, by omega⟩
      | b =>
        obtain ⟨le, t, ht, eq⟩ := ih q
        simp [run, h]
        exact ⟨by omega, t, ht, eq⟩

/-- Returning anagrams with unequal scores differ by at least one whole lap
    in advances. Hence one of them scores at least n points. -/
theorem lower (n : Nat) (x y : List Letter) (perm : x.Perm y)
    (hx : (run n 0 x).1 = 0) (hy : (run n 0 y).1 = 0)
    (different : (run n 0 x).2 ≠ (run n 0 y).2) : n * n ≤ x.length := by
  obtain ⟨bx, t, ht, ex⟩ := account n 0 x
  obtain ⟨by', u, hu, ey⟩ := account n 0 y
  have count := List.perm_iff_count.mp perm a
  have len := perm.length_eq
  have ne : t ≠ u := by intro eq; subst u; omega
  rcases (show t < u ∨ u < t by omega) with lt | gt
  · have gap := Nat.mul_le_mul_left n (show t + 1 ≤ u from lt)
    rw [Nat.mul_succ] at gap
    have := Nat.mul_le_mul_left n (show n ≤ u by omega)
    omega
  · have gap := Nat.mul_le_mul_left n (show u + 1 ≤ t from gt)
    rw [Nat.mul_succ] at gap
    have := Nat.mul_le_mul_left n (show n ≤ t by omega)
    omega

/-- r copies of a^k followed by l, one l per copy. -/
def rounds (k : Nat) (l : Letter) : Nat → List Letter
  | 0 => []
  | r+1 => List.replicate k a ++ l :: rounds k l r

private theorem count_rounds (k : Nat) (l : Letter) (r : Nat) (c : Letter) :
    (rounds k l r).count c = r * ((if a = c then k else 0) + if l = c then 1 else 0) := by
  induction r with
  | zero => simp [rounds]
  | succ r ih =>
    cases l <;> cases c <;>
      simp [rounds, List.count_replicate, ih, Nat.succ_mul] <;> omega

private theorem run_rounds (k : Nat) (l : Letter) (r : Nat) :
    run (k+1) 0 (rounds k l r) = (0, if l = b then r else 0) := by
  induction r with
  | zero => simp [rounds, run]
  | succ r ih =>
    rw [rounds, advance _ _ _ _ (by omega), Nat.zero_add]
    cases l <;> simp [run, ih]

private theorem idle (n r : Nat) (w : List Letter) (h : 2 ≤ n) :
    run n 0 (List.replicate r b ++ w) = run n 0 w := by
  induction r with
  | zero => simp
  | succ r ih => rw [List.replicate_succ, List.cons_append, run, if_neg (by omega), ih]

/-- The two words are (a^(n-1) b)^n and b^n a^(n(n-1)). -/
theorem attained (n : Nat) (h : 2 ≤ n) :
    ∃ x y : List Letter, x.Perm y ∧ x.length = n * n ∧
      run n 0 x = (0, n) ∧ run n 0 y = (0, 0) := by
  cases n with
  | zero => omega
  | succ k =>
    refine ⟨rounds k b (k+1), List.replicate (k+1) b ++ rounds k a k, ?_, ?_, ?_, ?_⟩
    · apply List.perm_iff_count.mpr
      intro c
      cases c <;> simp [count_rounds, List.count_replicate, Nat.mul_comm]
    · have len (r : Nat) : (rounds k b r).length = r * (k+1) := by
        induction r with
        | zero => simp [rounds]
        | succ r ih => simp [rounds, ih, Nat.succ_mul]; omega
      exact len _
    · simp [run_rounds]
    · rw [idle _ _ _ h]
      simp [run_rounds]

#print axioms wheel
#print axioms lower
#print axioms attained
end MarbleDiscrepancy.Cerny
