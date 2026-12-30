import Gates
import Tableau
namespace Wire
open Production Dilate

variable (S : System)
def cut (n : Nat) (x : Node S → Nat) (u : Node S) : Nat :=
  if u = .head then n else graph S x u

theorem mono (n : Nat) : Increasing (cut S n) := by
  intro x y h u
  unfold cut
  split
  · exact Nat.le_refl _
  · exact inc S x y h u

theorem fixed (n : Nat) : ∀ t, cut S n (candidate S n) t = candidate S n t := by
  intro t
  cases t with
  | head => rfl
  | slow i | mid i | fast i => cases i <;> simp [cut,candidate,graph,X_zero,X_succ]
  | test => rfl
  | back i =>
    unfold cut
    rw [if_neg (by simp),graph,collected]
    simp only [candidate,diff S n i,Nat.succ_ne_zero,if_false,Nat.add_zero]

theorem total (n : Nat) : Drains (cut S n) :=
  finish (mono S n) (fixed S n) (finiteCandidate S n)

def raw (n : Nat) := (returnSum S n + correction S n) / (3*S.clauses.length+1)

theorem readout (n : Nat) {x : Node S → Nat}
    (fx : ∀ u, cut S n x u = x u) (bounded : ∀ u, x u ≤ candidate S n u) :
    x (.back 0) / (3*S.clauses.length+1) = raw S n := by
  have start : n = x .head := fx .head
  have rails (i : Nat) : x (.slow i) = X S.d 1 n i ∧ x (.mid i) = X S.d 2 n i ∧
      x (.fast i) = X S.d 3 n i := by
    induction i with
    | zero =>
      simp only [X_zero]
      exact ⟨(fx _).symm.trans start.symm,(fx _).symm.trans start.symm,(fx _).symm.trans start.symm⟩
    | succ i ih =>
      rw [← fx (.slow _),← fx (.mid _),← fx (.fast _)]
      simp [cut,graph,ih.1,ih.2.1,ih.2.2,X_succ]
  have gateAt (i j) : x (.test i j) = candidate S n (.test i j) := by
    rw [← fx (.test _ _)]
    simp [cut,graph,(rails i).1,(rails i).2.1,(rails i).2.2,candidate]
  have spine (i) : x (.back i) =
      layer S n i + x (.back (i+1)) + if i = 0 then correction S n else 0 := by
    rw [← fx (.back i),cut,if_neg (by simp),graph]
    have q : gather S x i = gather S (candidate S n) i := by
      simp only [gather,gateAt]
    rw [q,collected,← start]
  have unroll (k : Nat) : x (.back 0) =
      Dilate.total (layer S n) (k+1) + x (.back (k+1)) + correction S n := by
    induction k with
    | zero => simpa [total_succ,total_zero] using spine 0
    | succ k ih =>
      rw [ih,spine (k+1),total_succ _ (k+1)]
      simp [Nat.add_assoc]
  have b := bounded (.back 0)
  simp only [candidate,residue,total_zero,Nat.sub_zero,if_true] at b
  have eq : x (.back 0) = returnSum S n + correction S n := by
    have h := unroll n
    change x (.back 0) = returnSum S n + _ + _ at h
    omega
  rw [eq,raw]

theorem measured (n : Nat) {L} (r : Run (cut S n) L) (q : ∀ v, cut S n (processed L) v = processed L v) :
    processed L (.back 0) / (3*S.clauses.length+1) = raw S n :=
  readout S n q (action (mono S n) r (fixed S n))

/-- A first-arrival detector on each of two rays emits a mark at its level
and sends the remaining messages onwards. A two-input threshold needs both
marks. Its total input is at most two. -/
def hits (n m i : Nat) :=
  ((decide (i < n)).toNat + (decide (i < m)).toNat)/2

theorem matchedCount (n m k : Nat) :
    Dilate.total (hits n m) k = min k (min n m) := by
  induction k with
  | zero => simp [total_zero]
  | succ k ih =>
    rw [total_succ,ih]
    by_cases h : k < n <;> by_cases q : k < m <;> simp [hits,h,q] <;> omega

def output (n : Nat) := Dilate.total (hits n (raw S n)) n

theorem value (n : Nat) : output S n = min n (raw S n) := by
  rw [output,matchedCount]; omega

theorem tight (n : Nat) :
    output S n ≤ n ∧ n ≤ output S n + 1 ∧ (output S n < n ↔ Valid S n) := by
  rw [value,← feedback_le_iff]
  have lo : n ≤ 1 + raw S n := feedback_ge S n
  change _ ∧ _ ∧ (_ ↔ 1 + raw S n ≤ n)
  omega

theorem identity : (∀ n, output S n = n) ↔ ¬Drains (graph S) := by
  rw [Production.reduction]
  constructor
  · rintro e ⟨n,v⟩
    have h := (tight S n).2.2.mpr v
    rw [e] at h; omega
  · intro none n
    exact Nat.le_antisymm (tight S n).1 (Nat.le_of_not_gt fun h => none ⟨n,(tight S n).2.2.mp h⟩)

#print axioms measured
#print axioms total
#print axioms identity
end Wire
