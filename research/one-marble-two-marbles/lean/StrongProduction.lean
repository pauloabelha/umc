import Strong
import Machine

/-! A periodic return spine preserving only one bit of evidence.
The spine at layer i is represented by back (i+1). The vertex back 0
is the final mixer. It receives the last compressed return and the
head correction before division. All outgoing totals are unary in
the counter of the sender. -/
namespace StrongProduction
open Dilate Production Strong
variable (S : System)

def graph (x : Node S → Nat) : Node S → Nat
  | .back 0 => ceil S (x (.back 1)) + correction S (x .head)
  | .back (i+1) => gather S x i + S.clauses.length *
      (S.clauses.length * (x (.slow i) + x (.mid i) + x (.fast i))) + ceil S (x (.back (i+2)))
  | u => Production.graph S x u

def candidate (n : Nat) : Node S → Nat
  | .back 0 => ceil S (inbox S n 0) + correction S n
  | .back (i+1) => inbox S n i
  | u => Production.candidate S n u

private theorem sum_mono {A : Type} (l : List A) (f g : A → Nat) (h : ∀ x, f x ≤ g x) :
    (l.map f).sum ≤ (l.map g).sum := by
  induction l with
  | nil => exact Nat.le_refl _
  | cons x l ih => exact Nat.add_le_add (h x) ih

theorem inc : Increasing (graph S) := by
  intro x y h v
  cases v with
  | back j =>
    cases j with
    | zero =>
      exact Nat.add_le_add (ceil_mono S (h _)) ((unary_correction S).2.1 _ _ (h _))
    | succ i =>
      simp only [graph,gather]
      apply Nat.add_le_add _ (ceil_mono S (h _))
      refine Nat.add_le_add (sum_mono _ _ _ ?_) (Nat.mul_le_mul_left _
        (Nat.mul_le_mul_left _ (Nat.add_le_add (Nat.add_le_add (h _) (h _)) (h _))))
      intro j
      exact Nat.div_le_div_right (Nat.add_le_add_right (h _) _)
  | head => exact Production.inc S x y h .head
  | slow i => exact Production.inc S x y h (.slow i)
  | mid i => exact Production.inc S x y h (.mid i)
  | fast i => exact Production.inc S x y h (.fast i)
  | test i j => exact Production.inc S x y h (.test i j)

theorem finite (n : Nat) :
    ∃ xs : List (Node S), ∀ v, 0 < candidate S n v → v ∈ xs := by
  obtain ⟨xs,cover⟩ := finiteCandidate S n
  refine ⟨xs ++ (List.range (n+1)).map Site.back,?_⟩
  intro v hv
  cases v with
  | back j =>
    apply List.mem_append.mpr
    right
    apply List.mem_map.mpr
    refine ⟨j,List.mem_range.mpr ?_,rfl⟩
    cases j with
    | zero => omega
    | succ i =>
      by_cases e : n ≤ i
      · simp [candidate,inbox_zero S e] at hv
      · omega
  | head => exact List.mem_append.mpr (.inl (cover .head hv))
  | slow i => exact List.mem_append.mpr (.inl (cover (.slow i) hv))
  | mid i => exact List.mem_append.mpr (.inl (cover (.mid i) hv))
  | fast i => exact List.mem_append.mpr (.inl (cover (.fast i) hv))
  | test i j => exact List.mem_append.mpr (.inl (cover (.test i j) hv))

theorem tail_fixed (n : Nat) (v : Node S) (ne : v ≠ .head) :
    graph S (candidate S n) v = candidate S n v := by
  cases v with
  | head => contradiction
  | slow i | mid i | fast i =>
    cases i <;> simp [graph,candidate,Production.graph,Production.candidate,X_zero,X_succ]
  | test => rfl
  | back j =>
    cases j with
    | zero => rfl
    | succ i =>
      have same : gather S (candidate S n) i = layer S n i := collected S n i
      rw [graph,same]
      exact (inbox_eq S n i).symm

theorem raw_at_head (n : Nat) :
    graph S (candidate S n) .head = 1 + output S n := rfl

theorem fixed (n : Nat) (h : Valid S n) :
    ∀ v, graph S (candidate S n) v = candidate S n v := by
  intro v
  by_cases e : v = .head
  · subst v
    rw [raw_at_head]
    have high := (tight S n).2.1
    have low := (tight S n).2.2.mpr h
    change 1 + output S n = n
    omega
  · exact tail_fixed S n v e

/-- In any fixed point, the three rails and all clause fees are forced.
    Monotonicity then forces each compressed return to be at least the
    canonical value, by backward induction from the vanishing suffix. -/
theorem lower (n : Nat) (x : Node S → Nat) (start : n = x .head)
    (fx : ∀ u, u ≠ .head → graph S x u = x u) :
    output S n ≤ x (.back 0) / (3*S.clauses.length+1) := by
  have rails (i : Nat) : x (.slow i) = X S.d 1 n i ∧ x (.mid i) = X S.d 2 n i ∧
      x (.fast i) = X S.d 3 n i := by
    induction i with
    | zero =>
      simp only [X_zero]
      exact ⟨(fx _ (by simp)).symm.trans start.symm,(fx _ (by simp)).symm.trans start.symm,
        (fx _ (by simp)).symm.trans start.symm⟩
    | succ i ih =>
      rw [← fx (.slow _) (by simp),← fx (.mid _) (by simp),← fx (.fast _) (by simp)]
      simp [graph,Production.graph,ih.1,ih.2.1,ih.2.2,X_succ]
  have gateAt (i j) : x (.test i j) = Production.candidate S n (.test i j) := by
    rw [← fx (.test _ _) (by simp)]
    simp [graph,Production.graph,(rails i).1,(rails i).2.1,(rails i).2.2,Production.candidate]
  have bound (k : Nat) : ∀ i, n ≤ i+k → inbox S n i ≤ x (.back (i+1)) := by
    induction k with
    | zero =>
      intro i hi
      rw [inbox_zero S (show n ≤ i by omega)]
      exact Nat.zero_le _
    | succ k ih =>
      intro i hi
      have g : gather S x i = layer S n i := by
        rw [← collected]
        simp only [gather,gateAt]
      rw [← fx (.back _) (by simp),graph,g,(rails i).1,(rails i).2.1,(rails i).2.2,inbox_eq S n i]
      exact Nat.add_le_add_left (ceil_mono S (ih (i+1) (by omega))) _
  rw [← fx (.back 0) (by simp),graph,← start]
  exact Nat.div_le_div_right (Nat.add_le_add_right (ceil_mono S (bound n 0 (by omega))) _)

theorem reduction : Drains (graph S) ↔ ∃ n, Valid S n := by
  constructor
  · rintro ⟨L,_,eq⟩
    let x := processed L
    have b := lower S (x .head) x rfl (fun v _ => eq v)
    have h : 1 + x (.back 0) / (3*S.clauses.length+1) = x .head := eq .head
    exact ⟨x .head,(tight S _).2.2.mp (by omega)⟩
  · rintro ⟨n,v⟩
    exact finish (inc S) (fixed S n v) (finite S n)

theorem machine {Q G : Type} [DecidableEq Q] [DecidableEq G] (M : Machine.TM Q G) :
    Machine.Halts M ↔ Drains (graph (Machine.compile M)) := by
  rw [Machine.reduction,Production.reduction,reduction]

theorem seed (u : Node S) :
    graph S (fun _ => 0) u = if u = .head then 1 else 0 := by
  cases u with
  | head => exact Production.seed S .head
  | slow i => exact Production.seed S (.slow i)
  | mid i => exact Production.seed S (.mid i)
  | fast i => exact Production.seed S (.fast i)
  | test i j => exact Production.seed S (.test i j)
  | back i =>
    cases i with
    | zero => simp [graph,ceil_zero,(unary_correction S).1]
    | succ i =>
      have h := Production.seed S (.back i)
      simp [Production.graph,(unary_correction S).1] at h
      simp [graph,ceil_zero,h]

/-- A rail contributes m² independent copies per input to the spine.
    The m²-scale map and the shifted compressor are periodic unary maps.
    The remaining sender maps use the original local gates. -/
theorem added_gates :
    Unary (fun n => S.clauses.length * (S.clauses.length * n)) ∧ Unary (ceil S) := by
  refine ⟨⟨by simp,fun _ _ h => Nat.mul_le_mul_left _ (Nat.mul_le_mul_left _ h),
    1,S.clauses.length*S.clauses.length,by decide,?_⟩,unary_ceil S⟩
  intro n
  simp [Nat.mul_add]

theorem bounded_iff :
    Drains (graph S) ↔ ∃ k, ∀ L, Run (graph S) L → L.length ≤ k := by
  constructor
  · rintro ⟨z,_,fix⟩
    exact ⟨z.length,fun _ r => BatchCuts.length_mono (action (inc S) r fix)⟩
  · rintro ⟨k,b⟩
    apply Classical.byContradiction
    intro no
    have go (t : Nat) : ∃ L, Run (graph S) L ∧ L.length = t := by
      induction t with
      | zero => exact ⟨[],.init,rfl⟩
      | succ t ih =>
        obtain ⟨L,r,e⟩ := ih
        have bad : ¬∀ v, graph S (processed L) v = processed L v := fun h => no ⟨L,r,h⟩
        obtain ⟨v,hv⟩ := Classical.not_forall.mp bad
        exact ⟨v::L,.recv r (Nat.lt_of_le_of_ne (noOverdraw (inc S) r v) (Ne.symm hv)),by simp [e]⟩
    obtain ⟨L,r,e⟩ := go (k+1)
    have := b L r
    omega

#print axioms seed
#print axioms added_gates
#print axioms bounded_iff
#print axioms machine
end StrongProduction
