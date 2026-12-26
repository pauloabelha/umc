import SorterNecessity

/-!
A sharper necessary condition: a T call must encounter an *effective*
material discriminator, not merely a part named a sorter. Its first
effective discrimination is reachable for either marble before any
material-dependent event. Neutral sorters may appear anywhere.
-/
namespace MarbleRoom.FirstDiscriminator
open MarbleRoom.SorterNecessity

/-- These local events do not distinguish the two materials. -/
inductive Neutral (n : Network) : Room → Room → Prop where
  | blind (h : Blind n s t) : Neutral n s t
  | control (i h bits) (active : live h)
      (eq : n.sorterOut i false = n.sorterOut i true) :
      Neutral n ⟨.sorter i, h, bits⟩ ⟨n.sorterOut i false, h, bits⟩
  | helper (c i bits) (active : live c)
      (eq : n.sorterOut i false = n.sorterOut i true) :
      Neutral n ⟨c, .sorter i, bits⟩ ⟨c, n.sorterOut i true, bits⟩

theorem neutral_swap {n : Network} {s t : Room} (h : Neutral n s t) :
    Neutral n s.swap t.swap := by
  cases h with
  | blind e => exact .blind (blind_swap e)
  | control i p bits active eq =>
    exact eq ▸ (Neutral.helper (n := n) p i bits active eq)
  | helper p i bits active eq =>
    exact eq.symm ▸ (Neutral.control (n := n) i p bits active eq)

theorem neutral_actual {n : Network} {s t : Room} (h : Neutral n s t) :
    Step n s t := by
  cases h with
  | blind e => exact .blind e
  | control i h bits active _ => exact .sortControl i h bits active
  | helper c i bits active _ => exact .sortHelper c i bits active

theorem neutral_reachable {n : Network} {start t : Room}
    (h : Reach (Neutral n) start t) : Reach (Step n) start t := by
  induction h with
  | refl => exact .refl
  | next _ event ih => exact .next ih (neutral_actual event)

theorem neutral_swapped_prefix {n : Network} {start t : Room}
    (same : start.swap = start) (h : Reach (Neutral n) start t) :
    Reach (Neutral n) start t.swap := by
  induction h with
  | refl => rw [same]; exact .refl
  | next _ event ih => exact .next ih (neutral_swap event)

/-- A discriminating contact is enabled at a site reached without any
previous discrimination. The two materials' outlet destinations differ. -/
def First (n : Network) (start : Room) (i : Nat) : Prop :=
  ∃ t, Reach (Neutral n) start t ∧
    (t.control = .sorter i ∧ live t.helper ∨
      t.helper = .sorter i ∧ live t.control) ∧
    n.sorterOut i false ≠ n.sorterOut i true

/-- A path either remains material-neutral or has a first discriminating
contact; this does not require finiteness of the network or a time bound. -/
theorem neutral_or_first {n : Network} {start t : Room}
    (r : Reach (Step n) start t) :
    Reach (Neutral n) start t ∨ ∃ i, First n start i := by
  induction r with
  | refl => exact .inl .refl
  | next _ event ih =>
    rcases ih with neutral | first
    · cases event with
      | blind e => exact .inl (.next neutral (.blind e))
      | sortControl i h bits active =>
        by_cases eq : n.sorterOut i false = n.sorterOut i true
        · exact .inl (.next neutral (.control i h bits active eq))
        · exact .inr ⟨i, _, neutral, .inl ⟨rfl, active⟩, eq⟩
      | sortHelper c i bits active =>
        by_cases eq : n.sorterOut i false = n.sorterOut i true
        · exact .inl (.next neutral (.helper c i bits active eq))
        · exact .inr ⟨i, _, neutral, .inr ⟨rfl, active⟩, eq⟩
    · exact .inr first

/-- Either material can reach the first effective sorter, along a
neutral prefix, with the other marble still live. -/
theorem first_control {n : Network} {start : Room} {i : Nat}
    (same : start.swap = start) (first : First n start i) :
    ∃ t, Reach (Neutral n) start t ∧ t.control = .sorter i ∧ live t.helper := by
  obtain ⟨t, r, hit, _⟩ := first
  rcases hit with ⟨c, h⟩ | ⟨h, c⟩
  · exact ⟨t, r, c, h⟩
  · exact ⟨t.swap, neutral_swapped_prefix same r, h, c⟩

theorem first_helper {n : Network} {start : Room} {i : Nat}
    (same : start.swap = start) (first : First n start i) :
    ∃ t, Reach (Neutral n) start t ∧ t.helper = .sorter i ∧ live t.control := by
  obtain ⟨t, r, c, h⟩ := first_control same first
  exact ⟨t.swap, neutral_swapped_prefix same r, c, h⟩

/-- If T is safe yet the helper reaches the data lever, some effective
sorter must be accessible to both materials before discrimination. -/
theorem requires_first {n : Network} {start t : Room} {data : Nat}
    (same : start.swap = start) (safe : Safe n data start)
    (r : Reach (Step n) start t) (visit : t.helper = .lever data) :
    ∃ i, First n start i := by
  rcases neutral_or_first r with neutral | first
  · exact False.elim ((safe _ (neutral_reachable
      (neutral_swapped_prefix same neutral))).1 visit)
  · exact first

/-- The first effective sorter must have a non-read control outlet,
even if there are arbitrarily many physically neutral sorters. -/
theorem first_is_nonread {n : Network} {start : Room} {data i : Nat}
    (same : start.swap = start) (safe : Safe n data start)
    (first : First n start i) :
    n.sorterOut i false ≠ .out 0 ∧ n.sorterOut i false ≠ .out 1 := by
  obtain ⟨t, route, hit, active⟩ := first_control same first
  obtain ⟨c,h,bits⟩ := t
  simp only at hit
  subst c
  have after := safe _ (.next (neutral_reachable route)
    (.sortControl i h bits active))
  exact ⟨after.2.1, after.2.2.1⟩

/-- A neutral prefix cannot alter the data bit: either marble reaching
D would, directly or by exchanging the schedule, violate T safety. -/
theorem neutral_data_unchanged {n : Network} {start t : Room} {data : Nat}
    (same : start.swap = start) (safe : Safe n data start)
    (r : Reach (Neutral n) start t) : t.bits data = start.bits data := by
  induction r with
  | refl => rfl
  | next prior event ih =>
    cases event with
    | blind e =>
      cases e with
      | tip bits => exact ih
      | control i h bits active =>
        have ne : data ≠ i := fun eq => (safe _ (neutral_reachable prior)).1
          (by rw [eq])
        simpa [SorterNecessity.flip, ne] using ih
      | helper c i bits active =>
        have ne : data ≠ i := fun eq => (safe _ (neutral_reachable
          (neutral_swapped_prefix same prior))).1 (by simp [Room.swap, eq])
        simpa [SorterNecessity.flip, ne] using ih
    | control i h bits active eq => exact ih
    | helper c i bits active eq => exact ih

/-- Require the changed bit at *every* control terminal, not merely at a
successful schedule. Then the first discriminator cannot terminate
control even through the nominal T exit. Before this contact the data
bit is unchanged, and the sorter itself cannot write it. -/
def TerminalWrite (n : Network) (data : Nat) (start : Room) : Prop :=
  ∀ t k, Reach (Step n) start t → t.control = .out k →
    t.bits data = !(start.bits data)

theorem first_control_internal {n : Network} {start : Room} {data i : Nat}
    (same : start.swap = start) (safe : Safe n data start)
    (writes : TerminalWrite n data start) (first : First n start i) :
    live (n.sorterOut i false) := by
  obtain ⟨t, route, hit, active⟩ := first_control same first
  have bit := neutral_data_unchanged same safe route
  obtain ⟨c,h,bits⟩ := t
  simp only at hit
  subst c
  have step := Step.sortControl (n := n) i h bits active
  cases dest : n.sorterOut i false with
  | out k =>
    have changed := writes _ k (.next (neutral_reachable route) step) dest
    change bits data = !(start.bits data) at changed
    change bits data = start.bits data at bit
    rw [bit] at changed
    cases start.bits data <;> simp at changed
  | barrel | lever | sorter => trivial

theorem first_helper_internal {n : Network} {start : Room} {data i : Nat}
    (same : start.swap = start) (safe : Safe n data start)
    (first : First n start i) : live (n.sorterOut i true) := by
  obtain ⟨t, route, hit, active⟩ := first_helper same first
  obtain ⟨c,h,bits⟩ := t
  simp only at hit
  subst h
  exact (safe _ (.next (neutral_reachable route)
    (.sortHelper c i bits active))).2.2.2

/-- Strengthened normal-form lower bound: the third role is not only
reachable but must actually distinguish the materials. -/
theorem three_sorters_effective {n : Network} {start t : Room}
    {data left right : Nat}
    (same : start.swap = start) (safe : Safe n data start)
    (r : Reach (Step n) start t) (visit : t.helper = .lever data)
    (readZero : n.sorterOut left false = .out 0)
    (readOne : n.sorterOut right false = .out 1) :
    left ≠ right ∧ ∃ i, First n start i ∧ i ≠ left ∧ i ≠ right := by
  constructor
  · intro eq
    rw [eq, readOne] at readZero
    cases readZero
  · obtain ⟨i, first⟩ := requires_first same safe r visit
    obtain ⟨notZero, notOne⟩ := first_is_nonread same safe first
    exact ⟨i, first, fun eq => notZero (eq.symm ▸ readZero),
      fun eq => notOne (eq.symm ▸ readOne)⟩

/-- In the actual incumbent the effective first contact is at X, without
any prior material discrimination, on either initial bit. -/
theorem incumbent_first (b : Bool) : First incumbent (fresh b) 0 := by
  refine ⟨⟨.sorter 0, .sorter 0, fun i => i == 0 && b⟩, ?_,
    .inl ⟨rfl, True.intro⟩, by decide⟩
  exact .next .refl (.blind (.tip _))

#print axioms requires_first
#print axioms first_is_nonread
#print axioms neutral_data_unchanged
#print axioms first_control_internal
#print axioms first_helper_internal
#print axioms three_sorters_effective
#print axioms incumbent_first
end MarbleRoom.FirstDiscriminator
