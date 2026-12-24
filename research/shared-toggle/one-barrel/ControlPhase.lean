import FirstDiscriminator

/-! A control-side phase obstruction independent of the number of sorters.
A successful control exit must follow a release. If control never visits
a lever, its route since the last release can be replayed immediately
after the first release, before the helper changes any state. -/
namespace MarbleRoom.ControlPhase
open MarbleRoom.SorterNecessity MarbleRoom.FirstDiscriminator

inductive SortOnly (n : Network) : Place → Place → Prop where
  | contact (i : Nat) : SortOnly n (.sorter i) (n.sorterOut i false)

/-- Every control location after a release is reached by stateless sorting
since that release, if the control has no reachable lever. -/
theorem projected {n : Network} {b : Nat → Bool}
    (noLever : ∀ s i, Reach (Step n) ⟨.barrel,.barrel,b⟩ s →
      s.control ≠ .lever i)
    {s : Room} (r : Reach (Step n) ⟨.barrel,.barrel,b⟩ s) :
    s.control = .barrel ∨ Reach (SortOnly n) n.discharge s.control := by
  induction r with
  | refl => exact .inl rfl
  | next prior e ih =>
    cases e with
    | blind e =>
      cases e with
      | tip bits => exact .inr .refl
      | control i h bits active => exact False.elim (noLever _ i prior rfl)
      | helper c i bits active => exact ih
    | sortControl i h bits active =>
      rcases ih with eq | p
      · cases eq
      · exact .inr (.next p (.contact i))
    | sortHelper c i bits active => exact ih

/-- Replay the projected path with the helper frozen at the first discharge. -/
theorem replay {n : Network} {b : Nat → Bool} {p : Place}
    (active : live n.discharge)
    (route : Reach (SortOnly n) n.discharge p) :
    Reach (Step n) ⟨n.discharge,n.discharge,b⟩ ⟨p,n.discharge,b⟩ := by
  induction route with
  | refl => exact .refl
  | next _ e ih =>
    cases e with
    | contact i => exact .next ih (.sortControl i _ _ active)

theorem appendReach {α : Type} {r : α → α → Prop} {a b c : α}
    (ab : Reach r a b) (bc : Reach r b c) : Reach r a c := by
  induction bc with
  | refl => exact ab
  | next _ e ih => exact .next ih e

/-- No writable terminal path exists in an architecture with no reachable
control lever. This needs neither all-schedule termination nor a bound on
the number of sorters or helper-only levers. -/
theorem controlLeverNecessary {n : Network} {b : Nat → Bool} {d : Nat}
    (safe : Safe n d ⟨.barrel,.barrel,b⟩)
    (writes : TerminalWrite n d ⟨.barrel,.barrel,b⟩)
    {s : Room} {k : Nat} (r : Reach (Step n) ⟨.barrel,.barrel,b⟩ s)
    (terminal : s.control = .out k) :
    ∃ t i, Reach (Step n) ⟨.barrel,.barrel,b⟩ t ∧
      t.control = .lever i ∧ i ≠ d := by
  classical
  apply Classical.byContradiction
  intro absent
  have noLever : ∀ u i, Reach (Step n) ⟨.barrel,.barrel,b⟩ u →
      u.control ≠ .lever i := by
    intro u i ru e
    by_cases eq : i = d
    · exact (safe _ ru).1 (eq ▸ e)
    · exact absent ⟨u,i,ru,e,eq⟩
  have tip : Step n ⟨.barrel,.barrel,b⟩ ⟨n.discharge,n.discharge,b⟩ :=
    .blind (.tip b)
  have released := Reach.next (Reach.refl (r := Step n)) tip
  have active := (safe _ released).2.2.2
  rcases projected noLever r with eq | route
  · rw [terminal] at eq
    cases eq
  · rw [terminal] at route
    have path := replay (b := b) active route
    have full : Reach (Step n) ⟨.barrel,.barrel,b⟩
        ⟨.out k,n.discharge,b⟩ := appendReach released path
    have impossible := writes _ k full rfl
    change b d = !(b d) at impossible
    cases hb : b d <;> simp [hb] at impossible

/-- The zero-phase case, for arbitrary stateless sorter routing. -/
theorem noPhaseImpossible {n : Network} {b : Nat → Bool} {d : Nat}
    (safe : Safe n d ⟨.barrel,.barrel,b⟩)
    (writes : TerminalWrite n d ⟨.barrel,.barrel,b⟩)
    (onlyData : ∀ t i, Reach (Step n) ⟨.barrel,.barrel,b⟩ t →
       t.control = .lever i → i = d)
    {s : Room} {k : Nat} (r : Reach (Step n) ⟨.barrel,.barrel,b⟩ s)
    (terminal : s.control = .out k) : False := by
  obtain ⟨t,i,rt,atC,ne⟩ := controlLeverNecessary safe writes r terminal
  exact ne (onlyData t i rt atC)

#print axioms controlLeverNecessary
#print axioms noPhaseImpossible
end MarbleRoom.ControlPhase
