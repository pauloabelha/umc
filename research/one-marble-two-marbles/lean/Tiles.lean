import Grid
import Production

/-!
Uniform compilation of finite rooted nearest-neighbour tilings into
production networks. Every forbidden triple contributes one clause.
Two radix digits, 0 and the largest digit, decode to the blank.
-/
namespace Tiles
open Dilate

structure Problem (A : Type) where
  alphabet : List A
  all : ∀ a, a ∈ alphabet
  blank : A
  root : A → Bool
  allow : A → A → A → Bool
  notRoot : root blank = false
  padding : allow blank blank blank = true

variable {A : Type} (P : Problem A)

def Tiling : Prop :=
  ∃ f : Nat → Nat → A, (∃ k, ∀ x y, k ≤ x ∨ k ≤ y → f x y = P.blank) ∧
    P.root (f 0 0) = true ∧
    ∀ x y, P.allow (f x y) (f (x+1) y) (f x (y+1)) = true

def radix := P.alphabet.length+2
def read : Nat → A
  | 0 => P.blank
  | i+1 => P.alphabet[i]?.getD P.blank

theorem read_top : read P (radix P - 1) = P.blank := by
  change read P (P.alphabet.length+1) = P.blank
  simp [read]

theorem read_all (a : A) : ∃ i, i < radix P ∧ read P i = a := by
  obtain ⟨i,h,e⟩ := List.mem_iff_getElem.mp (P.all a)
  refine ⟨i+1,by unfold radix; omega,?_⟩
  simp [read,h,e]

def triples : List (A × A × A) :=
  P.alphabet.flatMap fun a =>
    P.alphabet.flatMap fun b => P.alphabet.map fun c => (a,b,c)

def rejected : List (A × A × A) :=
  (triples P).filter fun t => !(P.allow t.1 t.2.1 t.2.2)

theorem rejected_iff (t : A × A × A) :
    t ∈ rejected P ↔ P.allow t.1 t.2.1 t.2.2 = false := by
  have h : t ∈ triples P := List.mem_flatMap.mpr ⟨_,P.all t.1,
    List.mem_flatMap.mpr ⟨_,P.all t.2.1,List.mem_map.mpr ⟨_,P.all t.2.2,rfl⟩⟩⟩
  simp [rejected,h]

variable [DecidableEq A]

def clause (t : { t // t ∈ rejected P }) : Clause (radix P) where
  p i := decide (read P i = t.val.1)
  q i := decide (read P i = t.val.2.1)
  r i := decide (read P i = t.val.2.2)
  p0 := by rw [read_top]; rfl
  q0 := by rw [read_top]; rfl
  r0 := by rw [read_top]; rfl
  blank := by
    have h := (rejected_iff P _).mp t.property
    have bad : ¬(P.blank = t.val.1 ∧ P.blank = t.val.2.1 ∧ P.blank = t.val.2.2) := by
      rintro ⟨a,b,c⟩
      rw [← a,← b,← c,P.padding] at h
      contradiction
    rw [← Bool.not_eq_true]
    simp only [Bool.and_eq_true,decide_eq_true_eq,read]
    exact fun ⟨⟨a,b⟩,c⟩ => bad ⟨a,b,c⟩

def compile : System where
  d := radix P
  base := by unfold radix; omega
  clauses := (rejected P).attach.map (clause P)
  rootBad i := !(P.root (read P i))
  root0 := by simp [read,P.notRoot]

theorem local_iff (i j k : Nat) :
    (∀ c ∈ (compile P).clauses, forbidden c i j k = false) ↔
    P.allow (read P i) (read P j) (read P k) = true := by
  constructor
  · intro h
    by_cases ok : P.allow (read P i) (read P j) (read P k) = true
    · exact ok
    let t : { t // t ∈ rejected P } :=
      ⟨(read P i, read P j, read P k), (rejected_iff P _).mpr (by rw [← Bool.not_eq_true]; exact ok)⟩
    have bad := h (clause P t) (List.mem_map.mpr ⟨t,List.mem_attach _ _,rfl⟩)
    simp [forbidden,clause,t] at bad
  · intro ok c hc
    obtain ⟨t,_,rfl⟩ := List.mem_map.mp hc
    have h := (rejected_iff P _).mp t.property
    rw [← Bool.not_eq_true]
    simp only [forbidden,clause,Bool.and_eq_true,decide_eq_true_eq]
    rintro ⟨⟨a,b⟩,c⟩
    rw [a,b,c] at ok
    exact Bool.noConfusion (ok.symm.trans h)

theorem tiling_grid : Tiling P ↔ Grid (compile P) := by
  constructor
  · rintro ⟨f,⟨k,hk⟩,root,h⟩
    classical
    let encode (a : A) := if a = P.blank then 0 else (read_all P a).choose
    have bound (a) : encode a < (compile P).d := by
      unfold encode
      split
      · exact Nat.lt_of_lt_of_le (by decide) (compile P).base
      · exact (read_all P _).choose_spec.1
    have back (a) : read P (encode a) = a := by
      unfold encode
      split
      · rename_i e; exact e.symm
      · exact (read_all P _).choose_spec.2
    refine ⟨fun x y => encode (f x y),fun _ _ => bound _,⟨k,?_⟩,?_,?_⟩
    · intro x y hi; simp [hk x y hi,encode]
    · simp [compile,back,root]
    · intro x y
      apply (local_iff P _ _ _).mpr
      simp only [back,h]
  · rintro ⟨g,_,⟨k,hk⟩,root,h⟩
    refine ⟨fun x y => read P (g x y),⟨k,?_⟩,?_,fun x y => (local_iff P _ _ _).mp (h x y)⟩
    · intro x y hi; simp [hk x y hi,read]
    · simpa [compile] using root

theorem reduction : Tiling P ↔ Production.Drains (Production.graph (compile P)) := by
  rw [tiling_grid,grid_iff,Production.reduction]

#print axioms reduction
end Tiles
