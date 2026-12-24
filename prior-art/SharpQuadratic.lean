import SharpMachine

/-! A quadratic shortest witness with two inputs and one terminal.
All primitive rows are defined. Some p calls run forever.
The two cycles of lengths n and n+1 separate only after n²−1 ticks. -/
namespace PriorArt.Sharp.Quadratic
open Input Machine SelectiveResidual
variable {n : Nat}
abbrev State (n : Nat) := Fin n ⊕ Fin (n+1)
def a (n t : Nat) : State n := .inr ⟨t%(n+1),Nat.mod_lt _ (by omega)⟩
def b (hn : 2 ≤ n) (t : Nat) : State n := .inl ⟨t%n,Nat.mod_lt _ (by omega)⟩

def move (hn : 2 ≤ n) : State n → State n
  | .inl i => b hn (i.val+1)
  | .inr i => a n (i.val+1)

def enabled : State n → Bool
  | .inl i => decide (i.val ≠ n-1)
  | .inr i => decide (i.val = 0)

def jump : State n → Option (Input × State n)
  | .inl i => if i.val=0 then some (p,a n 0) else none
  | .inr _ => none

def cycles (hn : 2 ≤ n) : Machine (State n) Unit :=
  ⟨(),move hn,fun _ => (),b hn 0,enabled,jump⟩

variable (hn : 2 ≤ n)

theorem good : (cycles hn).Good := by
  intro s i t h
  cases s with
  | inr s => cases h
  | inl s =>
    simp only [cycles,jump] at h
    split at h
    · rename_i hz
      cases h
      simp only [cycles,visit,jump,a,enabled,hz,Nat.zero_mod,decide_eq_true_eq]
      simp; omega
    · cases h

theorem move_a (t : Nat) : move hn (a n t) = a n (t+1) := by
  simp only [move,a,Nat.mod_add_mod]
theorem move_b (t : Nat) : move hn (b hn t) = b hn (t+1) := by
  simp only [move,b,Nat.mod_add_mod]

private theorem product_eq (n : Nat) (pos : 2 ≤ n) : (n+1)*(n-1)+1=n*n := by
  have e : n*(n-1)+n=n*n := by
    rw [← Nat.mul_succ,show (n-1).succ=n by omega]
  rw [Nat.succ_mul]; omega

private theorem tick_mod (n i : Nat) : ((n+1)*i) % n = i % n := by
  rw [Nat.succ_mul,Nat.mul_add_mod]

theorem first_mismatch (t : Nat) (le : t+1 < n*n)
    (on : enabled (a n t) = true) : enabled (b hn t) = true := by
  have e : t%(n+1)=0 := by simpa only [enabled,a,decide_eq_true_eq] using on
  let i := t/(n+1)
  have eq : (n+1)*i=t := by
    have div := Nat.mod_add_div t (n+1)
    rwa [e,Nat.zero_add] at div
  have small : i < n-1 := by
    apply Classical.byContradiction
    intro gt
    have m := Nat.mul_le_mul_left (n+1) (show n-1 ≤ i by omega)
    rw [eq] at m
    have p := product_eq n hn
    omega
  have mod : t%n = i := by
    calc
      t%n = ((n+1)*i)%n := congrArg (fun v => v%n) eq.symm
      _ = i%n := tick_mod n i
      _ = i := Nat.mod_eq_of_lt (by omega)
  change decide (t%n ≠ n-1) = true
  exact decide_eq_true (by omega)

theorem mismatch (t : Nat) (eq : t+1=n*n) :
    enabled (a n t)=true ∧ enabled (b hn t)=false := by
  have pos := product_eq n hn
  have et : t=(n+1)*(n-1) := by omega
  change decide (t%(n+1)=0) = true ∧ decide (t%n ≠ n-1) = false
  rw [et,Nat.mul_mod_right,tick_mod,Nat.mod_eq_of_lt (by omega : n-1<n)]
  simp

def Inv (hn : 2 ≤ n) (k : Nat) (s r : State n) : Prop :=
  (s=r ∧ k≤n*n+1) ∨ (∃ t, s=a n t ∧ r=b hn t ∧ t+k≤n*n)

theorem budget (k : Nat) (s r : State n) (kp : 0<k) (h : Inv hn (k+1) s r)
    (l : Letter Unit) (t) (st : (cycles hn).R s l t) :
    ∃ v, (cycles hn).D r l v ∧ Inv hn k t v := by
  cases st with
  | strict dstep =>
    cases dstep with
    | idle =>
      refine ⟨_,.idle _ _,?_⟩
      rcases h with ⟨eq,len⟩ | ⟨u,same,e,len⟩
      · exact Or.inl ⟨eq,by omega⟩
      · exact Or.inr ⟨u,same,e,by omega⟩
    | tick =>
      refine ⟨_,.tick _,?_⟩
      rcases h with ⟨eq,len⟩ | ⟨u,rfl,rfl,len⟩
      · exact Or.inl ⟨congrArg _ eq,by omega⟩
      · exact Or.inr ⟨u+1,move_a hn u,move_b hn u,by omega⟩
    | clear on =>
      rcases h with ⟨eq,len⟩ | ⟨u,rfl,rfl,len⟩
      · subst r
        exact ⟨_,.clear _ on,Or.inl ⟨rfl,by omega⟩⟩
      · have on' := first_mismatch hn u (by omega) on
        exact ⟨_,.clear _ on',Or.inl ⟨rfl,by omega⟩⟩
  | pause hJump =>
    rcases h with ⟨eq,len⟩ | ⟨u,rfl,rfl,len⟩
    · subst r
      cases s with
      | inr s => cases hJump
      | inl s =>
        simp only [cycles,jump] at hJump
        split at hJump
        · rename_i hz
          cases hJump
          have same : (.inl s : State n) = b hn 0 := by
            apply congrArg Sum.inl
            apply Fin.ext
            simpa only [b,Nat.zero_mod] using hz
          exact ⟨_,.idle _ _, Or.inr ⟨0,rfl,same,by omega⟩⟩
        · cases hJump
    · cases hJump

theorem lower (w : List (Letter Unit)) (lt : w.length < n*n+1) :
    Legal (cycles hn).R (b hn 0) w → Legal (cycles hn).D (b hn 0) w :=
  shorter (Inv hn) (budget hn) (Or.inl ⟨rfl,Nat.le_refl _⟩) w lt

theorem offset_bad (k t : Nat) (eq : t+k+1=n*n) :
    BadAt (cycles hn).D (cycles hn).R (a n t) (b hn t) (k+1) := by
  induction k generalizing t with
  | zero =>
    obtain ⟨on,off⟩ := mismatch hn t eq
    apply immediate (R.strict (D.clear (m:=cycles hn) (a n t) on))
    intro v st
    cases st with
    | clear on' =>
      change enabled (b hn t) = true at on'
      rw [off] at on'; cases on'
  | succ k ih =>
    have tail := ih (t+1) (by omega)
    rw [← move_a hn,← move_b hn] at tail
    exact prepend_bad (cycles hn).functional (.strict (.tick _)) (.tick _) tail

theorem start_bad : BadAt (cycles hn).D (cycles hn).R (b hn 0) (b hn 0) (n*n+1) := by
  have h := product_eq n hn
  have eq : 0 + (n*n-1) + 1 = n*n := by omega
  have hit := offset_bad hn (n*n-1) 0 eq
  rw [Nat.sub_add_cancel (by omega : 1 ≤ n*n)] at hit
  have hj : (cycles hn).jump (b hn 0) = some (p,a n 0) := by simp [cycles,jump,b]
  exact prepend_bad (cycles hn).functional (.pause hj) (.idle _ _) hit

/-- There are n+(n+1) stores, two inputs and a single terminal.
The witness length is exactly n²+1, with no shorter separating word. -/
theorem exact_quadratic : LiteralExact (cycles hn) (b hn 0) (n*n+1) :=
  to_literal (good hn) ⟨start_bad hn,lower hn⟩

open Common Network
theorem diverges (k : Nat) :
    run (advance (cycles hn).circuit) k
      (DirectedWiring.entryState entry p (store (a n 1))) =
        some (DirectedWiring.entryState entry p (store (a n 1))) := by
  have off : (cycles hn).enabled (a n 1) = false := by
    change decide (1%(n+1)=0)=false
    rw [Nat.mod_eq_of_lt (by omega)]
    decide
  have loop := (cycles hn).loop_walk (a n 1) rfl off k
  change run (advance (cycles hn).circuit) k (config (.inl p,a n 1)) =
      some (config (.inl p,a n 1))
  rw [operational,loop]; rfl

#print axioms exact_quadratic
#print axioms diverges
end PriorArt.Sharp.Quadratic
