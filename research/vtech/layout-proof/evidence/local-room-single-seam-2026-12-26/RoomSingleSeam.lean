import Std

/-! The fixed 20-link elaborated room graph: a height-only relaxation.
Every passive edge strictly descends by an integer level. A powered
edge may restore height. This does not establish any physical fit. -/
namespace UMC.RoomSingleSeam

inductive Node
  | barrel | sorter | control | helper | data | arm0 | arm1
  | inletL | inletS | exit0 | exit1 | exitL
  | merge0 | merge1 | merge2 | merge3 | merge4
  deriving DecidableEq

open Node

def edge (i : Fin 20) : Node × Node :=
  match i.val with
  | 0 => (inletL,merge0)
  | 1 => (control,merge0)
  | 2 => (helper,merge1)
  | 3 => (arm0,merge1)
  | 4 => (merge0,merge2)
  | 5 => (merge1,merge2)
  | 6 => (merge2,merge3)
  | 7 => (arm1,merge3)
  | 8 => (merge3,barrel)
  | 9 => (inletS,merge4)
  | 10 => (helper,merge4)
  | 11 => (merge4,data)
  | 12 => (barrel,sorter)
  | 13 => (sorter,control)
  | 14 => (sorter,helper)
  | 15 => (control,exitL)
  | 16 => (data,arm0)
  | 17 => (data,arm1)
  | 18 => (arm0,exit0)
  | _ => (arm1,exit1)

def Descends (h : Node → Nat) (i : Fin 20) : Prop :=
  h (edge i).2 < h (edge i).1

def SingleSeam (h : Node → Nat) (cut : Fin 20) : Prop :=
  ∀ i : Fin 20, i ≠ cut → Descends h i

/-- Control-return cycle: B → X → C → merge0 → merge2 → merge3 → B. -/
theorem control_cycle (h : Node → Nat)
    (a : Descends h 12) (b : Descends h 13) (c : Descends h 1)
    (d : Descends h 4) (e : Descends h 6) (f : Descends h 8) : False := by
  simp [Descends, edge] at a b c d e f
  omega

/-- Another cycle uses the helper and right arm. It shares only links 8 and 12
with the control cycle. -/
theorem helper_cycle (h : Node → Nat)
    (a : Descends h 12) (b : Descends h 14) (c : Descends h 10)
    (d : Descends h 11) (e : Descends h 17) (f : Descends h 7)
    (g : Descends h 8) : False := by
  simp [Descends, edge] at a b c d e f g
  omega

theorem no_all_passive (h : Node → Nat) : ¬ ∀ i, Descends h i := by
  intro p
  exact control_cycle h (p 12) (p 13) (p 1) (p 4) (p 6) (p 8)

/-- The two common cycle edges are the only possible single powered seam. -/
theorem seam_necessary (h : Node → Nat) (cut : Fin 20)
    (p : SingleSeam h cut) : cut = 8 ∨ cut = 12 := by
  by_cases c8 : cut = 8
  · exact Or.inl c8
  by_cases c12 : cut = 12
  · exact Or.inr c12
  exfalso
  have h8 : (8 : Fin 20) ≠ cut := Ne.symm c8
  have h12 : (12 : Fin 20) ≠ cut := Ne.symm c12
  by_cases hc : cut = 1 ∨ cut = 4 ∨ cut = 6 ∨ cut = 13
  · have ne14 : (14 : Fin 20) ≠ cut := by rcases hc with rfl|rfl|rfl|rfl <;> decide
    have ne10 : (10 : Fin 20) ≠ cut := by rcases hc with rfl|rfl|rfl|rfl <;> decide
    have ne11 : (11 : Fin 20) ≠ cut := by rcases hc with rfl|rfl|rfl|rfl <;> decide
    have ne17 : (17 : Fin 20) ≠ cut := by rcases hc with rfl|rfl|rfl|rfl <;> decide
    have ne7 : (7 : Fin 20) ≠ cut := by rcases hc with rfl|rfl|rfl|rfl <;> decide
    exact helper_cycle h (p 12 h12) (p 14 ne14) (p 10 ne10)
      (p 11 ne11) (p 17 ne17) (p 7 ne7) (p 8 h8)
  · have n1 : (1 : Fin 20) ≠ cut := fun e => hc (Or.inl e.symm)
    have n4 : (4 : Fin 20) ≠ cut := fun e => hc (Or.inr (Or.inl e.symm))
    have n6 : (6 : Fin 20) ≠ cut := fun e => hc (Or.inr (Or.inr (Or.inl e.symm)))
    have n13 : (13 : Fin 20) ≠ cut := fun e => hc (Or.inr (Or.inr (Or.inr e.symm)))
    exact control_cycle h (p 12 h12) (p 13 n13) (p 1 n1)
      (p 4 n4) (p 6 n6) (p 8 h8)

def beforeHeight : Node → Nat
  | barrel => 8 | sorter => 7 | helper | inletS => 6
  | merge4 => 5 | data => 4 | Node.control | arm0 | inletL => 3
  | merge0 | merge1 => 2 | merge2 | arm1 => 1
  | _ => 0

def afterHeight : Node → Nat
  | sorter => 8 | helper | inletS => 7 | merge4 => 6 | data => 5
  | Node.control | arm0 | inletL => 4 | merge0 | merge1 => 3
  | merge2 | arm1 => 2 | merge3 => 1
  | _ => 0

theorem before_works : SingleSeam beforeHeight 8 := by
  unfold SingleSeam Descends
  decide

theorem after_works : SingleSeam afterHeight 12 := by
  unfold SingleSeam Descends
  decide

theorem seam_iff (cut : Fin 20) :
    (∃ h : Node → Nat, SingleSeam h cut) ↔ cut = 8 ∨ cut = 12 := by
  constructor
  · rintro ⟨h,p⟩
    exact seam_necessary h cut p
  · rintro (rfl | rfl)
    · exact ⟨beforeHeight,before_works⟩
    · exact ⟨afterHeight,after_works⟩

/-- Strict descent along the actual eight-edge passive return chain forces
at least eight abstract levels of gain at the seam before the barrel. -/
theorem before_gain (h : Node → Nat) (p : SingleSeam h 8) :
    h barrel ≥ h merge3 + 8 := by
  have a := p 12 (by decide); have b := p 14 (by decide)
  have c := p 10 (by decide); have d := p 11 (by decide)
  have e := p 16 (by decide); have f := p 3 (by decide)
  have g := p 5 (by decide); have k := p 6 (by decide)
  simp [Descends,edge] at a b c d e f g k
  omega

theorem after_gain (h : Node → Nat) (p : SingleSeam h 12) :
    h sorter ≥ h barrel + 8 := by
  have a := p 14 (by decide); have b := p 10 (by decide)
  have c := p 11 (by decide); have d := p 16 (by decide)
  have e := p 3 (by decide); have f := p 5 (by decide)
  have g := p 6 (by decide); have k := p 8 (by decide)
  simp [Descends,edge] at a b c d e f g k
  omega

theorem before_sharp : beforeHeight barrel = beforeHeight merge3 + 8 := by decide
theorem after_sharp : afterHeight sorter = afterHeight barrel + 8 := by decide

#print axioms control_cycle
#print axioms helper_cycle
#print axioms no_all_passive
#print axioms seam_necessary
#print axioms before_works
#print axioms after_works
#print axioms seam_iff
#print axioms before_gain
#print axioms after_gain
#print axioms before_sharp
#print axioms after_sharp

end UMC.RoomSingleSeam
