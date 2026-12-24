import SharpMachine

/-! Exact N+q−1 lower bound. States are numbered in decreasing order
starting at n=N−1. The exceptional store is zero. There are d+1=q phases.
For d=0 the exceptional p returns to input x; for d>0 it returns to p. -/
namespace PriorArt.Sharp.Linear
open Input Machine SelectiveResidual
variable {n d : Nat} {E : Type}

def move (hd : d ≤ n) (s : Fin (n+1)) : Fin (n+1) :=
  if s.val=0 then ⟨if d=0 then n else d,by split <;> omega⟩ else ⟨s.val-1,by omega⟩

def phase (d : Nat) (s : Fin (n+1)) : Fin (d+1) :=
  ⟨s.val % (d+1),Nat.mod_lt _ (by omega)⟩

def out (d : Nat) (z y : E) (s : Fin (n+1)) : E := if (phase d s).val=1 then y else z

def clock (hd : d ≤ n) (z y : E) : Machine (Fin (n+1)) E :=
  { z := z
    move := move hd
    output := out d z y
    reset := Fin.last n
    enabled := fun _ => true
    jump := fun s => if s.val=0 then some (if d=0 then x else p,⟨d,by omega⟩) else none }

variable (hd : d ≤ n) (z y : E)

theorem good : (clock hd z y).Good := by
  intro s i t h
  simp only [clock] at h
  split at h
  · cases h
    by_cases hd0 : d=0
    · subst d
      simp [visit,clock,out,phase,move,Fin.last]
    · simp [visit,clock,hd0]
  · cases h

theorem phase_next (s : Fin (n+1)) :
    (phase d (move hd s)).val =
      if (phase d s).val=0 then d else (phase d s).val-1 := by
  simp only [phase,move]
  by_cases h : s.val=0
  · by_cases e : d=0
    · simp [h,e,Nat.mod_one]
    · simp [h,e]
  simp only [h,↓reduceIte]
  let a := (s.val-1) % (d+1)
  have bound : a < d+1 := Nat.mod_lt _ (by omega)
  have mod : s.val % (d+1) = (a+1) % (d+1) := by
    have sum : s.val-1+1 = s.val := by omega
    calc
      _ = (s.val-1+1) % (d+1) := by rw [sum]
      _ = _ := (Nat.mod_add_mod _ _ _).symm
  rw [mod]
  change a = _
  by_cases ha : a+1=d+1
  · rw [ha,Nat.mod_self]; simp; omega
  · rw [Nat.mod_eq_of_lt (by omega : a+1<d+1)]; simp

theorem same_phase (s t : Fin (n+1)) (eq : phase d s = phase d t) :
    Same (clock hd z y).D s t := by
  have forward (u v : Fin (n+1)) (e : phase d u = phase d v)
      (a : Letter E) (r) (st : (clock hd z y).D u a r) :
      ∃ w, (clock hd z y).D v a w ∧ phase d r=phase d w := by
    cases st with
    | idle => exact ⟨v,.idle _ _,e⟩
    | clear => exact ⟨_,.clear _ rfl,rfl⟩
    | tick =>
      have outEq : (clock hd z y).output u = (clock hd z y).output v := by
        simp [clock,out,e]
      rw [outEq]
      exact ⟨_,.tick _,Fin.ext (by simp only [clock,phase_next,e])⟩
  intro w
  induction w generalizing s t with
  | nil => exact Iff.rfl
  | cons a w ih =>
    constructor
    · rintro ⟨r,h,tail⟩
      obtain ⟨v,g,ev⟩ := forward s t eq a r h
      exact ⟨_,g,(ih _ _ ev).mp tail⟩
    · rintro ⟨r,h,tail⟩
      obtain ⟨v,g,ev⟩ := forward t s eq.symm a r h
      exact ⟨_,g,(ih _ _ ev.symm).mpr tail⟩

theorem phase_cover : Covers (clock hd z y).D (d+1) :=
  ⟨phase d,same_phase hd z y⟩

def Offset (d : Nat) (s r : Fin (n+1)) : Prop :=
  0 < s.val ∧ s.val ≤ d ∧
    ((s.val = d ∧ r.val=0) ∨ (s.val < d ∧ r.val=s.val+1))

theorem out_small {s : Fin (n+1)} (h : s.val ≤ d) :
    out d z y s = if s.val=1 then y else z := by
  simp [out,phase,Nat.mod_eq_of_lt (show s.val < d+1 by omega)]

theorem out_right {s r : Fin (n+1)} (offset : Offset d s r) :
    out d z y r = z := by
  unfold Offset at offset
  rw [out_small z y (by omega)]
  split <;> first | rfl | omega

theorem offset_step {s r : Fin (n+1)} (offset : Offset d s r) (h : 1 < s.val) :
    Offset d (move hd s) (move hd r) ∧
    (move hd s).val = s.val-1 ∧ out d z y s=out d z y r := by
  rw [out_right z y offset]
  unfold Offset at *
  rw [out_small z y (by omega)]
  simp only [move]
  have ns : s.val ≠ 0 := by omega
  have nd : d ≠ 0 := by omega
  simp only [ns,nd,show s.val ≠ 1 by omega,↓reduceIte]
  split <;> simp <;> omega

def Inv (d k : Nat) (s r : Fin (n+1)) : Prop :=
  (s=r ∧ k≤s.val+d+1) ∨ (Offset d s r ∧ k≤s.val)

theorem budget (k : Nat) (s r : Fin (n+1)) (kp : 0<k) (h : Inv d (k+1) s r)
    (a : Letter E) (t) (st : (clock hd z y).R s a t) :
    ∃ v, (clock hd z y).D r a v ∧ Inv d k t v := by
  cases st with
  | strict dstep =>
    cases dstep with
    | idle =>
      exact ⟨_,.idle _ _,h.imp (fun a => ⟨a.1,by omega⟩) (fun a => ⟨a.1,by omega⟩)⟩
    | clear =>
      refine ⟨_,.clear _ rfl,Or.inl ⟨rfl,?_⟩⟩
      change k ≤ n + d + 1
      rcases h with ⟨_,a⟩ | ⟨_,a⟩ <;> omega
    | tick =>
      rcases h with ⟨eq,len⟩ | ⟨offset,len⟩
      · subst r
        refine ⟨_,.tick _,Or.inl ⟨rfl,?_⟩⟩
        change k ≤ (move hd s).val+d+1
        unfold move; split <;> simp only <;> omega
      · obtain ⟨step,len',same⟩ := offset_step hd z y offset (by omega)
        have eq : (clock hd z y).output s = (clock hd z y).output r := same
        rw [eq]
        exact ⟨_,.tick _,Or.inr ⟨step,by change k ≤ (move hd s).val; omega⟩⟩
  | pause jump =>
    simp only [clock] at jump
    split at jump
    · rename_i zero
      cases jump
      rcases h with ⟨eq,len⟩ | ⟨_,len⟩
      · have nd : d≠0 := by omega
        simp only [nd,↓reduceIte]
        refine ⟨r,.idle _ _,Or.inr ⟨?_,?_⟩⟩
        · exact ⟨Nat.pos_of_ne_zero nd,Nat.le_refl _,Or.inl ⟨rfl,eq ▸ zero⟩⟩
        · simp only; omega
      · omega
    · cases jump

theorem lower (w : List (Letter E)) (lt : w.length < n+d+1) :
    Legal (clock hd z y).R (Fin.last n) w → Legal (clock hd z y).D (Fin.last n) w :=
  shorter (Inv d) (budget hd z y) (Or.inl ⟨rfl,by simp⟩) w lt

theorem offset_bad (distinct : 0<d → y≠z) (s r : Fin (n+1)) (h : Offset d s r) :
    BadAt (clock hd z y).D (clock hd z y).R s r s.val := by
  generalize len : s.val = k
  induction k using Nat.strongRecOn generalizing s r with
  | ind k ih =>
    by_cases short : s.val=1
    · have diff : (clock hd z y).output s ≠ (clock hd z y).output r := by
        change out d z y s ≠ out d z y r
        rw [out_right z y h, out_small z y h.2.1, if_pos short]
        exact distinct (Nat.lt_of_lt_of_le h.1 h.2.1)
      have eq : k=1 := by omega
      rw [eq]
      apply immediate (a:=call x ((clock hd z y).output s)) (t:=(clock hd z y).move s)
        (R.strict (D.tick (m := clock hd z y) s))
      intro v step
      generalize he : call x ((clock hd z y).output s) = a at step
      cases step <;> simp [call] at he
      · have hbad := he.1.trans he.2.symm; cases hbad
      · exact diff he
    · have pos := h.1
      obtain ⟨step,len',same⟩ := offset_step hd z y h (by omega)
      have eq : (clock hd z y).output s = (clock hd z y).output r := same
      have tail := ih _ (by show (move hd s).val < k; omega) (move hd s) (move hd r) step rfl
      have actual : (clock hd z y).R s (call x ((clock hd z y).output r)) (move hd s) :=
        by rw [← eq]; exact .strict (.tick s)
      have hit := prepend_bad (clock hd z y).functional actual (.tick r) tail
      rwa [show (move hd s).val+1=k by omega] at hit

theorem start_bad (distinct : 0<d → y≠z) (s : Fin (n+1)) :
    BadAt (clock hd z y).D (clock hd z y).R s s (s.val+d+1) := by
  generalize len : s.val = k
  induction k generalizing s with
  | zero =>
    by_cases e : d=0
    · subst d
      have jump : (clock hd z y).jump s = some (x,⟨0,by omega⟩) := by simp only [clock,if_pos len,↓reduceIte]
      apply immediate (R.pause jump)
      intro v st; cases st
    · have jump : (clock hd z y).jump s = some (p,⟨d,by omega⟩) := by simp only [clock,if_pos len,if_neg e]
      have off : Offset d (⟨d,by omega⟩ : Fin (n+1)) s := by
        exact ⟨Nat.pos_of_ne_zero e,Nat.le_refl _,Or.inl ⟨rfl,len⟩⟩
      have tail := offset_bad hd z y distinct _ _ off
      rw [Nat.zero_add]
      exact prepend_bad (clock hd z y).functional (R.pause jump) (.idle _ _) tail
  | succ k ih =>
    have less : (move hd s).val = k := by simp [move,len]
    have hit := prepend_bad (clock hd z y).functional (.strict (.tick s)) (.tick s)
      (ih (move hd s) less)
    rwa [show k+d+1+1=k+1+d+1 by omega] at hit

theorem balanced : Balanced (clock hd z y).D := by
  intro s t inc a u step
  cases step with
  | idle => exact ⟨s,.idle _ _⟩
  | clear => exact ⟨_,.clear _ rfl⟩
  | tick =>
    obtain ⟨_,h⟩ := inc _ _ (.tick s)
    generalize eq : call x ((clock hd z y).output s) = b at h
    cases h <;> simp [call] at eq
    · have e := eq.1.trans eq.2.symm; cases e
    · rw [← eq]
      exact ⟨_,.tick _⟩

/-- At least d+1 different residuals are necessary. A smaller cover
would contradict the general bound and the lower simulation. -/
theorem exact_classes (distinct : 0<d → y≠z) :
    Covers (clock hd z y).D (d+1) ∧ ∀ k, Covers (clock hd z y).D k → d+1 ≤ k := by
  refine ⟨phase_cover _ _ _,?_⟩
  intro k cov
  have fail : ¬ ∀ w, Legal (clock hd z y).R (Fin.last n) w ↔
      Legal (clock hd z y).D (Fin.last n) w := by
    obtain ⟨w,_,a,b⟩ := start_bad hd z y distinct (Fin.last n)
    exact fun same => b ((same w).mp a)
  have mem (a : Nat) (i : Fin a) : i ∈ List.finRange a := by simp [List.finRange]
  obtain ⟨w,len,h,b⟩ := sharp_bound (clock hd z y).functional (balanced hd z y) cov
    (fun _ _ _ st => R.strict st) (List.finRange (n+1)) (mem _)
    (Fin.last n) fail
  rw [List.length_finRange] at len
  apply Classical.byContradiction
  intro tooSmall
  exact b (lower hd z y w (by omega) h)

/-- With N=n+1 stores and q=d+1 residual classes the empty mask has
    shortest separating word of length n+d+1=N+q−1. -/
theorem exact_linear (distinct : 0<d → y≠z) :
    LiteralExact (clock hd z y) (Fin.last n) (n+d+1) :=
  to_literal (good hd z y) ⟨start_bad hd z y distinct (Fin.last n),lower hd z y⟩

theorem one_terminal (n : Nat) :
    LiteralExact (clock (Nat.zero_le n) () ()) (Fin.last n) (n+1) :=
  exact_linear _ _ _ (by omega)

theorem two_terminals (n : Nat) :
    LiteralExact (clock (Nat.le_refl n) false true) (Fin.last n) (2*n+1) := by
  rw [show 2*n+1=n+n+1 by omega]
  exact exact_linear _ _ _ (by simp)

open Common Network
theorem visits (s : Unit → Fin (n+1)) (i : Input) :
    ∃ k e t, 0 < k ∧ k ≤ 2 ∧
      run (advance (clock hd z y).circuit) k (DirectedWiring.entryState entry i s) =
      some ⟨.exit e,t⟩ :=
  Machine.two_visits _ (good hd z y) (fun _ => rfl) s i

#print axioms exact_linear
#print axioms exact_classes
#print axioms one_terminal
#print axioms two_terminals
#print axioms visits
end PriorArt.Sharp.Linear

namespace PriorArt.Sharp.Linear
open Machine SelectiveOperational

/-- The exact class count also holds for genuine retained-store functions
    of the one-site circuit, under the paper's strict semantics. -/
theorem literal_classes {S E : Type} (m : Machine S E) (good : m.Good) (q : Nat) :
    Covers (strict m.circuit entry) q ↔ Covers m.D q := by
  have same (s t : S) : Same (strict m.circuit entry) (store s) (store t) ↔
      Same m.D s t := by
    apply forall_congr'
    intro w
    rw [lift_legal _ _ (m.strict_iff good),lift_legal _ _ (m.strict_iff good)]
  constructor
  · rintro ⟨f,h⟩
    exact ⟨fun s => f (store s),fun s t eq => (same s t).mp (h _ _ eq)⟩
  · rintro ⟨f,h⟩
    refine ⟨fun s => f (s ()),?_⟩
    intro s t eq
    rw [← all_store s,← all_store t]
    exact (same _ _).mpr (h _ _ eq)

theorem exact_literal_classes {n d : Nat} (hd : d ≤ n) {E : Type} (z y : E)
    (distinct : 0<d → y≠z) :
    let D := strict (clock hd z y).circuit entry
    Covers D (d+1) ∧ ∀ k, Covers D k → d+1 ≤ k := by
  have e := literal_classes _ (good hd z y)
  have h := exact_classes hd z y distinct
  exact ⟨(e _).mpr h.1,fun k cov => h.2 k ((e _).mp cov)⟩

#print axioms exact_literal_classes
end PriorArt.Sharp.Linear
