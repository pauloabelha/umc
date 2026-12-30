import BatchCuts
import Dilate

/-! A legal word consumes one pending message at a time. The response at v is
the sum of the initial stock and all messages sent to v so far. -/
namespace Production
open Dilate
section General
variable {A : Type} [DecidableEq A]
abbrev Response (A : Type) := (A → Nat) → A → Nat
def Increasing (F : Response A) :=
  ∀ x y, (∀ v, x v ≤ y v) → ∀ v, F x v ≤ F y v
def processed (L : List A) := fun v => L.count v
inductive Run (F : Response A) : List A → Prop where
  | init : Run F []
  | recv {u L} : Run F L → processed L u < F (processed L) u → Run F (u::L)
def Drains (F : Response A) :=
  ∃ L, Run F L ∧ ∀ v, F (processed L) v = processed L v
variable {F : Response A} {L : List A}

theorem noOverdraw (inc : Increasing F) (run : Run F L) :
    ∀ v, processed L v ≤ F (processed L) v := by
  induction run with
  | init => simp [processed]
  | @recv u L _ enabled ih =>
    have h : ∀ v, processed L v ≤ processed (u::L) v :=
      fun v => by simp [processed,List.count_cons]
    intro v
    apply Nat.le_trans _ (inc _ _ h v)
    by_cases e : u = v
    · subst u; simpa [processed] using enabled
    · simpa [processed,e] using ih v

theorem action (inc : Increasing F) (run : Run F L)
    {x : A → Nat} (fixed : ∀ v, F x v = x v) :
    ∀ v, processed L v ≤ x v := by
  induction run with
  | init => simp [processed]
  | @recv u L _ enabled ih =>
    intro v
    by_cases e : u = v
    · subst u
      have h := inc _ _ ih v
      rw [fixed] at h
      simpa [processed] using Nat.lt_of_lt_of_le enabled h
    · simpa [processed,e] using ih v

theorem finish (inc : Increasing F) {x : A → Nat} (fixed : ∀ v, F x v = x v)
    (support : ∃ xs : List A, ∀ v, 0 < x v → v ∈ xs) : Drains F := by
  obtain ⟨xs,hx⟩ := support
  let ys := xs.flatMap fun v => List.replicate (x v) v
  have dominates (v : A) : x v ≤ processed ys v := by
    by_cases p : 0 < x v
    · have h := hx v p
      unfold processed ys
      clear hx
      induction xs with
      | nil => contradiction
      | cons a l ih =>
        rw [List.flatMap_cons,List.count_append]
        rcases List.mem_cons.mp h with rfl|h
        · simp
        · exact Nat.le_trans (ih h) (Nat.le_add_left _ _)
    · omega
  have bound {w} (r : Run F w) : w.length ≤ ys.length :=
    BatchCuts.length_mono (fun v => Nat.le_trans (action inc r fixed v) (dominates v))
  suffices ∀ k w, Run F w → ys.length ≤ w.length+k → Drains F from
    this ys.length [] .init (by simp)
  intro k
  induction k with
  | zero =>
    intro w r h
    refine ⟨w,r,fun v => Nat.le_antisymm (Nat.le_of_not_gt ?_) (noOverdraw inc r v)⟩
    intro lt
    have := bound (.recv r lt)
    simp at this h; omega
  | succ k ih =>
    intro w r h
    by_cases done : ∀ v, F (processed w) v = processed w v
    · exact ⟨w,r,done⟩
    obtain ⟨v,hv⟩ := Classical.not_forall.mp done
    have lt := Nat.lt_of_le_of_ne (noOverdraw inc r v) (Ne.symm hv)
    exact ih (v::w) (.recv r lt) (by simp; omega)
end General

inductive Site (m : Nat) where
 | head
 | slow (i : Nat)
 | mid (i : Nat)
 | fast (i : Nat)
 | test (i : Nat) (j : Fin m)
 | back (i : Nat)
deriving DecidableEq

abbrev Node (S : System) := Site S.clauses.length
def fee {d : Nat} (c : Clause d) (i a b e : Nat) :=
  if i = 0 then 3 * (A d 1 a + A d 2 b + A d 3 e)
  else U d 1 c.p a + U d 2 c.q b + U d 3 c.r e
def send {d : Nat} (c : Clause d) (i u : Nat) :=
  (u + if i = 0 then 0 else bias c) / 3

def gather (S : System) (x : Node S → Nat) (i : Nat) :=
  ((List.finRange S.clauses.length).map fun j => send (S.clauses.get j) i (x (.test i j))).sum

/-- Incoming total at every vertex. Each summand uses a single sender's count. -/
def graph (S : System) (x : Node S → Nat) : Node S → Nat
 | .head => 1 + x (.back 0) / (3*S.clauses.length+1)
 | .slow 0 | .mid 0 | .fast 0 => x .head
 | .slow (i+1) => x (.slow i) / S.d^1
 | .mid (i+1) => x (.mid i) / S.d^2
 | .fast (i+1) => x (.fast i) / S.d^3
 | .test i j => fee (S.clauses.get j) i (x (.slow i)) (x (.mid i)) (x (.fast i))
 | .back i => gather S x i + x (.back (i+1)) + if i = 0 then correction S (x .head) else 0

private theorem moreSum {A : Type} (l : List A) (f g : A → Nat) (h : ∀ x, f x ≤ g x) :
    (l.map f).sum ≤ (l.map g).sum := by
  induction l with
  | nil => exact Nat.le_refl _
  | cons x l ih => exact Nat.add_le_add (h x) ih

theorem inc (S : System) : Increasing (graph S) := by
  intro x y le v
  cases v with
  | head => exact Nat.add_le_add_left (Nat.div_le_div_right (le _)) _
  | slow i | mid i | fast i => cases i <;> first | exact le _ | exact Nat.div_le_div_right (le _)
  | test i j =>
    let c := S.clauses.get j
    simp only [graph,fee]
    split
    · exact Nat.mul_le_mul_left _ (Nat.add_le_add
        (Nat.add_le_add (A_mono S.base (by decide) (le _)) (A_mono S.base (by decide) (le _)))
        (A_mono S.base (by decide) (le _)))
    · exact Nat.add_le_add
        (Nat.add_le_add (U_mono S.base (by decide) c.p0 (le _)) (U_mono S.base (by decide) c.q0 (le _)))
        (U_mono S.base (by decide) c.r0 (le _))
  | back i =>
    simp only [graph,gather]
    apply Nat.add_le_add (Nat.add_le_add (moreSum _ _ _ (fun j =>
      Nat.div_le_div_right (Nat.add_le_add_right (le _) _))) (le _))
    split
    · have := le .head
      have := Bool.toNat_le (S.rootBad (digit S.d (x .head) 1))
      unfold correction
      by_cases h : x .head = y .head
      · rw [h]; exact Nat.le_refl _
      · omega
    · exact Nat.le_refl _


variable (S : System)
def residue (n i : Nat) :=
  returnSum S n - total (layer S n) i

theorem diff (n i : Nat) :
    residue S n i = layer S n i + residue S n (i+1) := by
  unfold residue
  rw [total_succ]
  by_cases h : n ≤ i
  · simp [layer_vanish S h]
  have b : total (layer S n) (i+1) ≤ returnSum S n :=
    total_mono (fun _ => Nat.le_refl _) (by omega : i+1 ≤ n+1)
  rw [total_succ] at b
  omega

def candidate (n : Nat) : Node S → Nat
  | .head => n
  | .slow i => X S.d 1 n i
  | .mid i => X S.d 2 n i
  | .fast i => X S.d 3 n i
  | .test i j => fee (S.clauses.get j) i (X S.d 1 n i) (X S.d 2 n i) (X S.d 3 n i)
  | .back i => residue S n i + if i = 0 then correction S n else 0

theorem collected (n i : Nat) :
    gather S (candidate S n) i = layer S n i := by
  let f := fun j => S.clauses.get j
  have e : (List.finRange S.clauses.length).map f = S.clauses := by
    apply List.ext_getElem <;> simp [f]
  have h (j : Fin S.clauses.length) :
      send (f j) i (candidate S n (.test i j)) = perClause (f j) n i := by
    by_cases b : i = 0
    · simp [b,candidate,fee,send,perClause,X_zero]
    · simp [b,candidate,fee,send,perClause,gate,f]
  unfold gather layer
  have g := congrArg (fun l : List (Clause S.d) => (l.map (fun c => perClause c n i)).sum) e
  simp only [List.map_map,Function.comp_def] at g
  refine Eq.trans ?_ g
  exact congrArg List.sum (List.map_congr_left (fun j _ => h j))

theorem realises (n : Nat) (v : Valid S n) :
    ∀ t, graph S (candidate S n) t = candidate S n t := by
  intro t
  cases t with
  | head =>
    simpa [graph,candidate,residue,total_zero,feedback] using (fixed_iff S n).mpr v
  | slow i | mid i | fast i =>
    cases i <;> simp [candidate,graph,X_zero,X_succ]
  | test => rfl
  | back i =>
    rw [graph,collected]
    simp only [candidate,diff S n i,Nat.succ_ne_zero,if_false,Nat.add_zero]

theorem finiteCandidate (n : Nat) :
    ∃ xs : List (Node S), ∀ v, 0 < candidate S n v → v ∈ xs := by
  let row : Nat → List (Node S) := fun i =>
    .slow i :: .mid i :: .fast i :: .back i ::
      (List.finRange S.clauses.length).map (.test i)
  refine ⟨.head :: (List.range (n+1)).flatMap row, ?_⟩
  intro v h
  have x1 (i) (hi : n < i) := X_vanish S.base (r:=1) (by decide) (Nat.le_of_lt hi)
  have x2 (i) (hi : n < i) := X_vanish S.base (r:=2) (by decide) (Nat.le_of_lt hi)
  have x3 (i) (hi : n < i) := X_vanish S.base (r:=3) (by decide) (Nat.le_of_lt hi)
  have inside (i) (h : i ≤ n) (u : Node S) (e : u ∈ row i) :
      u ∈ Site.head :: (List.range (n+1)).flatMap row :=
    List.mem_cons_of_mem _ (List.mem_flatMap.mpr ⟨i,List.mem_range.mpr (by omega),e⟩)
  cases v with
  | head => simp
  | slow i | mid i | fast i =>
    by_cases hi : n < i
    · simp only [candidate,x1 i hi,x2 i hi,x3 i hi] at h; omega
    · exact inside i (by omega) _ (by simp [row])
  | test i j =>
    by_cases hi : n < i
    · simp [candidate,fee,x1 i hi,x2 i hi,x3 i hi,U,A] at h
    · exact inside i (by omega) _ (by simp [row]; exact List.mem_ofFn.mpr ⟨j,rfl⟩)
  | back i =>
    by_cases hi : n < i
    · have z : returnSum S n ≤ total (layer S n) i := total_mono (fun _ => Nat.le_refl _) hi
      simp [candidate, residue, Nat.sub_eq_zero_of_le z, show i ≠ 0 by omega] at h
    · exact inside i (by omega) _ (by simp [row])

theorem necessary (x : Node S → Nat) (fx : ∀ v, graph S x v = x v) :
    Valid S (x .head) := by
  let n := x Site.head
  have rails (i : Nat) : x (.slow i) = X S.d 1 n i ∧ x (.mid i) = X S.d 2 n i ∧
      x (.fast i) = X S.d 3 n i := by
    induction i with
    | zero =>
      simp only [X_zero]
      exact ⟨(fx _).symm,(fx _).symm,(fx _).symm⟩
    | succ i ih =>
      rw [← fx (.slow _),← fx (.mid _),← fx (.fast _)]
      simp only [graph,ih.1,ih.2.1,ih.2.2,X_succ,and_self]
  have gateAt (i j) : x (.test i j) = candidate S n (.test i j) := by
    rw [← fx (.test _ _)]
    simp only [graph,(rails i).1,(rails i).2.1,(rails i).2.2,candidate]
  have spine (i) : x (.back i) =
      layer S n i + x (.back (i+1)) + if i = 0 then correction S n else 0 := by
    rw [← fx (.back i),graph]
    have q : gather S x i = gather S (candidate S n) i := by
      simp only [gather,gateAt]
    rw [q,collected]
  have unroll (k : Nat) : x (.back 0) =
      total (layer S n) (k+1) + x (.back (k+1)) + correction S n := by
    induction k with
    | zero => simpa [total_succ,total_zero] using spine 0
    | succ k ih =>
      rw [ih,spine (k+1),total_succ _ (k+1)]
      simp [Nat.add_assoc]
  have bound : returnSum S n + correction S n ≤ x (.back 0) := by
    rw [unroll n]
    change total (layer S n) (n+1) + correction S n ≤ _
    omega
  apply (feedback_le_iff S n).mp
  exact Nat.le_trans (Nat.add_le_add_left (Nat.div_le_div_right bound) 1)
    (Nat.le_of_eq (fx .head))

theorem reduction : Drains (graph S) ↔ ∃ n, Valid S n := by
  constructor
  · rintro ⟨L,_,eq⟩
    exact ⟨_,necessary S (processed L) eq⟩
  · rintro ⟨n,v⟩
    exact finish (inc S) (realises S n v) (finiteCandidate S n)

#print axioms reduction
end Production
