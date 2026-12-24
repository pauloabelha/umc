import Std

/-!
A structural obstruction for the single-barrel direct-read normal form.
A release sends both marbles to the same destination. Before material
sorting, every contact is invariant under exchanging the two marbles.
This theorem concerns ideal event paths, not geometry or all architectures.
-/
namespace MarbleRoom.SorterNecessity

inductive Place where
  | barrel
  | lever (id : Nat)
  | sorter (id : Nat)
  | out (channel : Nat)
  deriving DecidableEq, Repr

def live : Place → Prop
  | .out _ => False
  | _ => True

structure Network where
  discharge : Place
  leverOut : Nat → Bool → Place
  sorterOut : Nat → Bool → Place

structure Room where
  control : Place
  helper : Place
  bits : Nat → Bool

def Room.swap (s : Room) : Room := ⟨s.helper, s.control, s.bits⟩

def flip (bits : Nat → Bool) (i : Nat) : Nat → Bool :=
  fun j => if j = i then !(bits j) else bits j

/-- Actual joint barrel release and either material's identical lever contact.
Terminal collection ends the call, so neither token may already be outside. -/
inductive Blind (n : Network) : Room → Room → Prop where
  | tip (bits) : Blind n ⟨.barrel, .barrel, bits⟩
      ⟨n.discharge, n.discharge, bits⟩
  | control (i h bits) (active : live h) :
      Blind n ⟨.lever i, h, bits⟩ ⟨n.leverOut i (bits i), h, flip bits i⟩
  | helper (c i bits) (active : live c) :
      Blind n ⟨c, .lever i, bits⟩ ⟨c, n.leverOut i (bits i), flip bits i⟩

/-- Boolean material tag: false is control, true is resident helper. -/
inductive Step (n : Network) : Room → Room → Prop where
  | blind (h : Blind n s t) : Step n s t
  | sortControl (i h bits) (active : live h) :
      Step n ⟨.sorter i, h, bits⟩ ⟨n.sorterOut i false, h, bits⟩
  | sortHelper (c i bits) (active : live c) :
      Step n ⟨c, .sorter i, bits⟩ ⟨c, n.sorterOut i true, bits⟩

inductive Reach {α : Type} (r : α → α → Prop) (start : α) : α → Prop where
  | refl : Reach r start start
  | next : Reach r start s → r s t → Reach r start t

theorem blind_swap {n : Network} {s t : Room} (h : Blind n s t) :
    Blind n s.swap t.swap := by
  cases h with
  | tip bits => exact .tip bits
  | control i h bits active => exact .helper h i bits active
  | helper c i bits active => exact .control i c bits active

theorem swapped_prefix {n : Network} {start t : Room}
    (same : start.swap = start) (h : Reach (Blind n) start t) :
    Reach (Blind n) start t.swap := by
  induction h with
  | refl => rw [same]; exact .refl
  | next _ step ih => exact .next ih (blind_swap step)

theorem blind_is_actual {n : Network} {start t : Room}
    (h : Reach (Blind n) start t) : Reach (Step n) start t := by
  induction h with
  | refl => exact .refl
  | next _ step ih => exact .next ih (.blind step)

/-- The direct-read terminal sorters send control immediately to 0 or 1.
If these are *all* the sorters in the room, no T call satisfying control
safety can ever exploit material discrimination. -/
def ReachableReadSorters (n : Network) (start : Room) : Prop :=
  ∀ s i, Reach (Step n) start s → s.control = .sorter i →
    n.sorterOut i false = .out 0 ∨ n.sorterOut i false = .out 1

/-- T safety: no control arrival at D, no wrong control exit, no helper exit.
A D arrival with both marbles live permits an immediate control D contact,
so all-schedules no-control-contact requires prohibiting that arrival. -/
def Safe (n : Network) (data : Nat) (start : Room) : Prop :=
  ∀ s, Reach (Step n) start s →
    s.control ≠ .lever data ∧ s.control ≠ .out 0 ∧ s.control ≠ .out 1 ∧ live s.helper

theorem no_control_sorter {n : Network} {start : Room} {data i : Nat}
    (readOnly : ReachableReadSorters n start) (safe : Safe n data start)
    {s : Room} (r : Reach (Step n) start s) (atSort : s.control = .sorter i) : False := by
  obtain ⟨c,h,bits⟩ := s
  simp only at atSort
  subst c
  have active := (safe _ r).2.2.2
  have step := Step.sortControl (n := n) i h bits active
  have bad := safe _ (.next r step)
  rcases readOnly _ i r rfl with left | right
  · exact bad.2.1 left
  · exact bad.2.2.1 right

/-- Any prefix that has not used a sorter admits the swapped history.
Under the direct-read restriction and all-schedules T safety, neither
marble can even reach a material sorter or the helper's data target. -/
theorem no_helper_sensitive {n : Network} {start s : Room} {data : Nat}
    (same : start.swap = start) (readOnly : ReachableReadSorters n start)
    (safe : Safe n data start) (r : Reach (Blind n) start s) :
    s.helper ≠ .lever data ∧ ∀ i, s.helper ≠ .sorter i := by
  have swapped := blind_is_actual (swapped_prefix same r)
  constructor
  · exact (safe _ swapped).1
  · intro i h
    exact no_control_sorter readOnly safe swapped h

/-- No intrinsically different material can gain access to a sorting
event if every sorter would discharge control through a wrong T exit. -/
theorem every_actual_prefix_blind {n : Network} {start s : Room} {data : Nat}
    (same : start.swap = start) (readOnly : ReachableReadSorters n start)
    (safe : Safe n data start) (r : Reach (Step n) start s) :
    Reach (Blind n) start s := by
  induction r with
  | refl => exact .refl
  | next prior event ih =>
    cases event with
    | blind e => exact .next ih e
    | sortControl i h bits active =>
      exact False.elim (no_control_sorter readOnly safe prior rfl)
    | sortHelper c i bits active =>
      exact False.elim ((no_helper_sensitive same readOnly safe ih).2 i rfl)

/-- A safe shared-barrel T call cannot reach its required helper D visit
using only direct-read material sorters, however many blind levers it has. -/
theorem no_helper_data {n : Network} {start s : Room} {data : Nat}
    (same : start.swap = start) (readOnly : ReachableReadSorters n start)
    (safe : Safe n data start) (r : Reach (Step n) start s) :
    s.helper ≠ .lever data :=
  (no_helper_sensitive same readOnly safe
    (every_actual_prefix_blind same readOnly safe r)).1

/-- Contrapositive useful for construction: at least one sorter must not be
a direct read terminal sorter, regardless of how many untyped phase levers
are present. -/
theorem requires_nonread_sorter {n : Network} {start s : Room} {data : Nat}
    (same : start.swap = start) (safe : Safe n data start)
    (r : Reach (Step n) start s) (visit : s.helper = .lever data) :
    ¬ ReachableReadSorters n start := by
  intro only
  exact no_helper_data same only safe r visit

/-- The necessary third role actually appears on a reachable control
history, rather than on an unused site added to the network. -/
theorem reachable_nonread_sorter {n : Network} {start s : Room} {data : Nat}
    (same : start.swap = start) (safe : Safe n data start)
    (r : Reach (Step n) start s) (visit : s.helper = .lever data) :
    ∃ t i, Reach (Step n) start t ∧ t.control = .sorter i ∧
      n.sorterOut i false ≠ .out 0 ∧ n.sorterOut i false ≠ .out 1 := by
  classical
  apply Classical.byContradiction
  intro absent
  apply requires_nonread_sorter same safe r visit
  intro t i rt hit
  by_cases h : n.sorterOut i false = .out 0
  · exact Or.inl h
  · by_cases h' : n.sorterOut i false = .out 1
    · exact Or.inr h'
    · exact False.elim (absent ⟨t, i, rt, hit, h, h'⟩)

/-- If the S read uses two direct terminal material sorters, every safe
T call reaching helper D requires a third *distinct reachable* sorter.
This lower bound is restricted to the direct-read normal form. -/
theorem three_sorters {n : Network} {start s : Room} {data left right : Nat}
    (same : start.swap = start) (safe : Safe n data start)
    (r : Reach (Step n) start s) (visit : s.helper = .lever data)
    (readZero : n.sorterOut left false = .out 0)
    (readOne : n.sorterOut right false = .out 1) :
    left ≠ right ∧ ∃ t i, Reach (Step n) start t ∧ t.control = .sorter i ∧
      i ≠ left ∧ i ≠ right := by
  constructor
  · intro eq
    rw [eq, readOne] at readZero
    cases readZero
  · obtain ⟨t, i, reachable, hit, notZero, notOne⟩ :=
      reachable_nonread_sorter same safe r visit
    exact ⟨t, i, reachable, hit, fun e => notZero (e.symm ▸ readZero),
      fun e => notOne (e.symm ▸ readOne)⟩

/-! ## Instantiation on the existing seven-site netlist

Lever IDs D/C/H = 0/1/2; sorter IDs X/L/R = 0/1/2.
The two sets of IDs denote different components. These tables are
the same as the explicit one-barrel replay, including B's discharge.
The arbitrary defaults for unreachable indices do not participate.
-/
def incumbent : Network where
  discharge := .sorter 0
  leverOut i b := match i, b with
    | 0, false => .sorter 1
    | 0, true => .sorter 2
    | 1, false => .barrel
    | 1, true => .out 2
    | 2, false => .lever 0
    | 2, true => .barrel
    | _, _ => .barrel
  sorterOut i material := match i, material with
    | 0, false => .lever 1
    | 0, true => .lever 2
    | 1, false => .out 0
    | 2, false => .out 1
    | _, _ => .barrel

def controlOK (p : Place) : Prop :=
  p = .barrel ∨ p = .sorter 0 ∨ p = .lever 1 ∨ p = .out 2

def helperOK (p : Place) : Prop :=
  p = .barrel ∨ p = .sorter 0 ∨ p = .lever 2 ∨ p = .lever 0 ∨
  p = .sorter 1 ∨ p = .sorter 2

theorem incumbent_preserves {s t : Room} (event : Step incumbent s t)
    (c : controlOK s.control) (h : helperOK s.helper) :
    controlOK t.control ∧ helperOK t.helper := by
  cases event with
  | blind e =>
    cases e with
    | tip bits =>
      exact ⟨by simp [incumbent, controlOK], by simp [incumbent, helperOK]⟩
    | control i pos bits active =>
      have id : i = 1 := by simpa [controlOK] using c
      subst i
      constructor
      · cases bits 1 <;> simp [incumbent, controlOK, *]
      · exact h
    | helper pos i bits active =>
      have id : i = 2 ∨ i = 0 := by simpa [helperOK] using h
      rcases id with e | e
      · subst i
        exact ⟨c, by cases bits 2 <;> simp [incumbent, helperOK]⟩
      · subst i
        exact ⟨c, by cases bits 0 <;> simp [incumbent, helperOK]⟩
  | sortControl i pos bits active =>
    have id : i = 0 := by simpa [controlOK] using c
    subst i
    exact ⟨by simp [incumbent, controlOK], h⟩
  | sortHelper pos i bits active =>
    have id : i = 0 ∨ i = 1 ∨ i = 2 := by simpa [helperOK] using h
    rcases id with e | e | e <;> subst i
    all_goals exact ⟨c, by simp [incumbent, helperOK]⟩

def fresh (b : Bool) : Room := ⟨.barrel, .barrel, fun i => i == 0 && b⟩

theorem incumbent_invariant (b : Bool) {s : Room}
    (r : Reach (Step incumbent) (fresh b) s) :
    controlOK s.control ∧ helperOK s.helper := by
  induction r with
  | refl => exact ⟨Or.inl rfl, Or.inl rfl⟩
  | next _ event ih => exact incumbent_preserves event ih.1 ih.2

theorem incumbent_safe (b : Bool) : Safe incumbent 0 (fresh b) := by
  intro s r
  obtain ⟨c,h⟩ := incumbent_invariant b r
  unfold controlOK at c
  unfold helperOK at h
  rcases c with e | e | e | e <;> rw [e] <;> refine ⟨by decide, by decide, by decide, ?_⟩
  all_goals rcases h with e | e | e | e | e | e <;> rw [e] <;> trivial

/-- A concrete legal prefix of the T call reaches the helper's data mouth.
The stronger bounded completion result is in the native OneBarrel module. -/
theorem incumbent_reaches_data (b : Bool) :
    ∃ s, Reach (Step incumbent) (fresh b) s ∧ s.helper = .lever 0 := by
  let bits : Nat → Bool := fun i => i == 0 && b
  refine ⟨⟨.sorter 0, .lever 0, flip bits 2⟩, ?_, rfl⟩
  have r0 : Reach (Step incumbent) (fresh b) ⟨.sorter 0, .sorter 0, bits⟩ :=
    .next .refl (.blind (.tip bits))
  have r1 : Reach (Step incumbent) (fresh b) ⟨.sorter 0, .lever 2, bits⟩ :=
    .next r0 (.sortHelper (.sorter 0) 0 bits True.intro)
  exact .next r1 (.blind (.helper (.sorter 0) 2 bits True.intro))

theorem incumbent_requires_three (b : Bool) :
    (1 : Nat) ≠ 2 ∧ ∃ t i, Reach (Step incumbent) (fresh b) t ∧
      t.control = .sorter i ∧ i ≠ 1 ∧ i ≠ 2 := by
  obtain ⟨s, r, visit⟩ := incumbent_reaches_data b
  exact three_sorters rfl (incumbent_safe b) r visit rfl rfl

#print axioms no_helper_data
#print axioms three_sorters
#print axioms incumbent_requires_three
end MarbleRoom.SorterNecessity
