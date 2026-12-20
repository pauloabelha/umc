import Tag

/-!
# Alignment of two-symbol deletions

A queue segment can meet the deletion stride in either phase. In an aligned
segment the first letter of each pair fires. With one extra letter on the
left, the second letter of each pair fires and the last deletion consumes
a letter from the next segment. The proofs keep the untouched suffix explicit.
-/
namespace Cocke

variable {α : Type}

/-- Concatenate n copies of w in order. -/
def copies (w : List α) : Nat → List α
  | 0 => []
  | n + 1 => w ++ copies w n

@[simp] theorem copies_one (a : α) (n : Nat) :
    copies [a] n = List.replicate n a := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [copies, ih, List.replicate_succ, List.cons_append, List.nil_append]

@[simp] theorem copies_two (a b : α) (n : Nat) :
    copies [a,b] n = pairs a b n := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [copies, ih, pairs, List.cons_append, List.nil_append]

@[simp] theorem copies_four (a b : α) (n : Nat) :
    copies [a,b,a,b] n = pairs a b (2*n) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [show 2*(n+1) = 2*n + 1 + 1 by omega]
    simp only [copies, ih, pairs, List.cons_append, List.nil_append]

@[simp] theorem paired_replicate (a : α) (n : Nat) :
    paired (List.replicate n a) = pairs a a n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [List.replicate_succ, pairs]
    exact congrArg (a :: a :: ·) ih

theorem replicate_even (a : α) (n : Nat) :
    List.replicate (2*n) a = pairs a a n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [show 2*(n+1) = 2*n + 1 + 1 by omega, List.replicate_succ,
      List.replicate_succ, ih, pairs]

theorem pairs_add (a b : α) (m n : Nat) :
    pairs a b (m+n) = pairs a b m ++ pairs a b n := by
  induction m with
  | zero => simp [pairs]
  | succ m ih => rw [Nat.succ_add, pairs, ih, pairs]; rfl

variable {P : Tag α} {a : α}

/-- Aligned run. Every pair (a,b) contributes exactly the word for a. -/
theorem drain (h : a ≠ P.stop) (b : α) (n : Nat) (xs : List α) :
    Runs P (pairs a b n ++ xs) (xs ++ copies (P.rule a) n) := by
  induction n generalizing xs with
  | zero => simpa [pairs, copies] using (Runs.refl (P := P) xs)
  | succ n ih =>
    have first := Runs.one h b (pairs a b n ++ xs)
    rw [List.append_assoc] at first
    simpa only [pairs, copies, List.cons_append, List.append_assoc] using
      first.trans (ih (xs ++ P.rule a))

/-- An aligned header can yield a different word from the remaining pairs. -/
theorem drain_head {c : α} (hc : c ≠ P.stop) (h : a ≠ P.stop)
    (d b : α) (n : Nat) (xs : List α) :
    Runs P (c :: d :: (pairs a b n ++ xs)) (xs ++ P.rule c ++ copies (P.rule a) n) := by
  have first := Runs.one hc d (pairs a b n ++ xs)
  rw [List.append_assoc] at first
  exact first.trans (drain h b n (xs ++ P.rule c))

/-- Offset run. The header c fires first. In each pair (b,a) the letter a
    then fires, and the last deletion crosses the boundary of the segment. -/
theorem drain_shift {c : α} (hc : c ≠ P.stop) (h : a ≠ P.stop)
    (b last : α) (n : Nat) (xs : List α) :
    Runs P (c :: (pairs b a n ++ last :: xs)) (xs ++ P.rule c ++ copies (P.rule a) n) := by
  induction n generalizing c xs with
  | zero => simpa [pairs, copies] using Runs.one hc last xs
  | succ n ih =>
    have first := Runs.one hc b (a :: (pairs b a n ++ last :: xs))
    rw [List.cons_append, List.append_assoc, List.cons_append] at first
    simpa only [pairs, copies, List.cons_append, List.append_assoc] using
      first.trans (ih h (xs ++ P.rule c))

#print axioms drain
#print axioms drain_head
#print axioms drain_shift
end Cocke
