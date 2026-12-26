import Std
/-! A closed timestamp window, with explicit nonemptiness. Integer ticks
are an exact clock abstraction, not a continuous contact law. -/
namespace UMC.Mechanics.EventTime

structure Window where
  lo : Nat
  hi : Nat
  valid : lo ≤ hi

def Contains (w : Window) (t : Nat) : Prop := w.lo ≤ t ∧ t ≤ w.hi

theorem lo_mem (w : Window) : Contains w w.lo := ⟨Nat.le_refl _, w.valid⟩
theorem hi_mem (w : Window) : Contains w w.hi := ⟨w.valid, Nat.le_refl _⟩

/-- Every admissible pair has at least the required gap. -/
theorem robust_iff (a b : Window) (gap : Nat) :
    (∀ x y, Contains a x → Contains b y → x + gap ≤ y) ↔
      a.hi + gap ≤ b.lo := by
  constructor
  · intro h
    exact h a.hi b.lo (hi_mem a) (lo_mem b)
  · intro h x y hx hy
    unfold Contains at hx hy
    omega

/-- Some admissible pair has the required gap. -/
theorem possible_iff (a b : Window) (gap : Nat) :
    (∃ x y, Contains a x ∧ Contains b y ∧ x + gap ≤ y) ↔
      a.lo + gap ≤ b.hi := by
  constructor
  · rintro ⟨x,y,hx,hy,h⟩
    unfold Contains at hx hy
    omega
  · intro h
    exact ⟨a.lo,b.hi,lo_mem a,hi_mem b,h⟩

/-- A monotone chain with a required delay before each event. -/
def Feasible (prev : Nat) : List (Nat × Window) → Prop
  | [] => True
  | (gap,w)::rest =>
    ∃ t, Contains w t ∧ prev+gap ≤ t ∧ Feasible t rest

def check (prev : Nat) : List (Nat × Window) → Bool
  | [] => true
  | (gap,w)::rest =>
    let t := max (prev+gap) w.lo
    t ≤ w.hi && check t rest

theorem feasible_weaken {p q : Nat} (h : p ≤ q)
    (xs : List (Nat × Window)) :
    Feasible q xs → Feasible p xs := by
  cases xs with
  | nil => simp [Feasible]
  | cons x xs =>
    rcases x with ⟨gap,w⟩
    rintro ⟨t,ht,hq,hr⟩
    exact ⟨t,ht,by omega,hr⟩

/-- Earliest-feasible scheduling is exact, not a pairwise heuristic. -/
theorem check_iff (xs : List (Nat × Window)) (prev : Nat) :
    check prev xs = true ↔ Feasible prev xs := by
  induction xs generalizing prev with
  | nil => simp [check,Feasible]
  | cons x xs ih =>
    rcases x with ⟨gap,w⟩
    let t := max (prev+gap) w.lo
    change (decide (t ≤ w.hi) && check t xs) = true ↔
      ∃ u, Contains w u ∧ prev+gap ≤ u ∧ Feasible u xs
    simp only [Bool.and_eq_true, decide_eq_true_eq, ih]
    constructor
    · rintro ⟨h,hr⟩
      exact ⟨t,⟨Nat.le_max_right _ _,h⟩,Nat.le_max_left _ _,hr⟩
    · rintro ⟨u,hu,hp,hr⟩
      have htu : t ≤ u := by
        dsimp [t]
        have hl := hu.1
        omega
      exact ⟨Nat.le_trans htu hu.2,feasible_weaken htu xs hr⟩

/-- Pairwise feasibility does not compose: the middle event is shared. -/
theorem local_not_global :
    (∃ x y : Nat, x = 2 ∧ 1 ≤ y ∧ y ≤ 3 ∧ x+1 ≤ y) ∧
    (∃ y z : Nat, 1 ≤ y ∧ y ≤ 3 ∧ z = 2 ∧ y+1 ≤ z) ∧
    check 0 [(0,⟨2,2,by decide⟩),(1,⟨1,3,by decide⟩),
      (1,⟨2,2,by decide⟩)] = false := by
  exact ⟨⟨2,3,by decide,by decide,by decide,by decide⟩,
    ⟨1,2,by decide,by decide,by decide,by decide⟩,by decide⟩

#print axioms lo_mem
#print axioms hi_mem
#print axioms robust_iff
#print axioms possible_iff
#print axioms feasible_weaken
#print axioms check_iff
#print axioms local_not_global
end UMC.Mechanics.EventTime
