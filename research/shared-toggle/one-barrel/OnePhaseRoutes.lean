import OnePhaseReplay
import PhaseRoutes

/-! Derive the three control routes from the actual contact semantics,
without bounding or naming any of the stateless sorters. -/
namespace MarbleRoom.OnePhaseRoutes
open MarbleRoom.SorterNecessity MarbleRoom.FirstDiscriminator
open MarbleRoom.ControlPhase (SortOnly appendReach controlLeverNecessary)
open MarbleRoom.OnePhaseReplay
open MarbleRoom.PhaseRace (bits flipP)

theorem terminalAux {n : Network} {b : Bool} (g : Good n b)
    (s : Room) (a : Acc (fun t s => Step n s t) s) :
    Reach (Step n) (R .barrel .barrel b false) s →
    ∃ t k, Reach (Step n) s t ∧ t.control = .out k := by
  induction a with
  | intro s _ ih =>
    intro r
    by_cases cl : live s.control
    · obtain ⟨t,e⟩ := MarbleRoom.PhaseRoutes.liveProgress cl (g.safe _ r).2.2.2
      obtain ⟨u,k,tail,ex⟩ := ih _ e (.next r e)
      exact ⟨u,k,appendReach (.next .refl e) tail,ex⟩
    · cases eq : s.control with
      | out k => exact ⟨s,k,.refl,eq⟩
      | barrel | lever | sorter => simp [eq,live] at cl

/-- If no stateless path from the joint discharge reaches P, control
cannot visit a lever at all. Use the actual reachability invariant. -/
theorem firstProjection {n : Network} {b : Bool} (g : Good n b)
    (absent : ¬ Reach (SortOnly n) n.discharge (.lever 1))
    {t : Room} (r : Reach (Step n) (R .barrel .barrel b false) t) :
    t.control = .barrel ∨ Reach (SortOnly n) n.discharge t.control := by
  induction r with
  | refl => exact .inl rfl
  | next prior e ih =>
    cases e with
    | blind e =>
      cases e with
      | tip _ => exact .inr .refl
      | helper _ _ _ _ => exact ih
      | control i h bs active =>
        rcases g.controlLever _ i prior rfl with eq | eq
        · subst i
          exact False.elim ((g.safe _ prior).1 rfl)
        · subst i
          rcases ih with eq | path
          · cases eq
          · exact False.elim (absent path)
    | sortControl i h bs active =>
      rcases ih with eq | path
      · cases eq
      · exact .inr (.next path (.contact i))
    | sortHelper _ _ _ _ => exact ih

theorem firstPhaseRoute {n : Network} (g : Good n false) :
    Reach (SortOnly n) n.discharge (.lever 1) := by
  classical
  apply Classical.byContradiction
  intro absent
  obtain ⟨t,k,r,endp⟩ := terminalAux g _ g.finite .refl
  obtain ⟨u,i,ru,atP,nd⟩ := controlLeverNecessary g.safe g.write r endp
  rcases g.controlLever _ _ ru atP with eq | eq
  · exact nd eq
  · subst i
    rcases firstProjection g absent ru with bar | path
    · rw [atP] at bar
      cases bar
    · rw [atP] at path
      exact absent path

/-- The last segment of any control path begins at the discharge or
one of the two outlets of P, unless control is waiting at the barrel. -/
theorem phaseProjection {n : Network} {b : Bool} (g : Good n b)
    {t : Room} (r : Reach (Step n) (R .barrel .barrel b false) t) :
    t.control = .barrel ∨
    Reach (SortOnly n) n.discharge t.control ∨
    Reach (SortOnly n) (n.leverOut 1 false) t.control ∨
    Reach (SortOnly n) (n.leverOut 1 true) t.control := by
  induction r with
  | refl => exact .inl rfl
  | next prior e ih =>
    cases e with
    | blind e =>
      cases e with
      | tip _ => exact .inr (.inl .refl)
      | helper _ _ _ _ => exact ih
      | control i h bs active =>
        rcases g.controlLever _ i prior rfl with eq | eq
        · subst i
          exact False.elim ((g.safe _ prior).1 rfl)
        · subst i
          cases e : bs 1
          · exact .inr (.inr (.inl (.refl)))
          · exact .inr (.inr (.inr (.refl)))
    | sortControl i h bs active =>
      rcases ih with eq | path | path | path
      · cases eq
      · exact .inr (.inl (.next path (.contact i)))
      · exact .inr (.inr (.inl (.next path (.contact i))))
      · exact .inr (.inr (.inr (.next path (.contact i))))
    | sortHelper _ _ _ _ => exact ih

theorem liveDischarge {n : Network} (g : Good n false) : live n.discharge :=
  (g.safe _ (.next .refl (release n false false))).2.2.2

theorem firstP0 {n : Network} (g : Good n false) :
    Reach (Step n) (R .barrel .barrel false false)
      (R (n.leverOut 1 false) n.discharge false true) := by
  have tip := Reach.next (Reach.refl (r := Step n)) (release n false false)
  have arrive := appendReach tip (sortRun (liveDischarge g) (firstPhaseRoute g))
  have e := Blind.control (n := n) 1 n.discharge (bits false false) (liveDischarge g)
  rw [flipP] at e
  exact .next arrive (.blind e)

theorem unchangedExitImpossible {n : Network} (g : Good n false)
    {p : Bool} {h : Place} {k : Nat}
    (r : Reach (Step n) (R .barrel .barrel false false) (R (.out k) h false p)) :
    False := by
  have bad := g.write _ k r rfl
  change false = true at bad
  cases bad

theorem phaseOneExit {n : Network} (g : Good n false) :
    Reach (SortOnly n) (n.leverOut 1 true) (.out 2) := by
  obtain ⟨t,k,r,endp⟩ := terminalAux g _ g.finite .refl
  have ek := g.terminalOut _ k r endp
  subst k
  rcases phaseProjection g r with bar | discharge | zero | one
  · rw [endp] at bar
    cases bar
  · rw [endp] at discharge
    have bad := appendReach (Reach.next .refl (release n false false))
      (sortRun (liveDischarge g) discharge)
    exact False.elim (unchangedExitImpossible g bad)
  · rw [endp] at zero
    exact False.elim (unchangedExitImpossible g
      (appendReach (firstP0 g) (sortRun (liveDischarge g) zero)))
  · rw [endp] at one
    exact one

/-- Follow stateless control contacts until the first non-sorter, forced
to finish by actual accessibility. The helper remains frozen. -/
theorem sortFinish {n : Network} (s : Room)
    (a : Acc (fun t s => Step n s t) s) :
    ∀ c h b p, s = R c h b p → live h →
      ∃ y, Reach (SortOnly n) c y ∧ (∀ i, y ≠ .sorter i) := by
  induction a with
  | intro s _ ih =>
    intro c h b p eq active
    subst s
    cases c with
    | barrel => exact ⟨_, .refl, by intro i e; cases e⟩
    | lever j => exact ⟨_, .refl, by intro i e; cases e⟩
    | out j => exact ⟨_, .refl, by intro i e; cases e⟩
    | sorter i =>
      have e := Step.sortControl (n := n) i h (bits b p) active
      obtain ⟨y,path,stop⟩ := ih _ e _ _ _ _ rfl active
      exact ⟨y,appendReach (.next .refl (.contact i)) path,stop⟩

theorem phaseZeroBack {n : Network} (g : Good n false) :
    Reach (SortOnly n) (n.leverOut 1 false) .barrel := by
  have r := firstP0 g
  obtain ⟨y,path,stop⟩ := sortFinish _ (accReach g.finite r)
    _ _ _ _ rfl (liveDischarge g)
  have reached := appendReach r (sortRun (liveDischarge g) path)
  cases y with
  | barrel => exact path
  | sorter i => exact False.elim (stop i rfl)
  | out k => exact False.elim (unchangedExitImpossible g reached)
  | lever i =>
    rcases g.controlLever _ i reached rfl with eq | eq
    · subst i
      exact False.elim ((g.safe _ reached).1 rfl)
    · subst i
      have e := Blind.control (n := n) 1 n.discharge (bits false true) (liveDischarge g)
      rw [flipP] at e
      have hit : Reach (Step n) (R .barrel .barrel false false)
          (R (n.leverOut 1 true) n.discharge false false) :=
        .next reached (.blind e)
      have bad := appendReach hit (sortRun (liveDischarge g) (phaseOneExit g))
      exact False.elim (unchangedExitImpossible g bad)

theorem normalizedRoutes {n : Network} (g : Good n false) : Routes n :=
  ⟨liveDischarge g,firstPhaseRoute g,phaseZeroBack g,phaseOneExit g⟩

/-- With initial phase normalized to zero, these hypotheses impose only
the two-lever inventory and through-call safety, write, and termination;
there is no restriction at all on the number or wiring of sorters. -/
theorem arbitrarySortersOnePhaseImpossible (n : Network) :
    ¬ (∀ b, Good n b) := by
  intro good
  exact normalizedImpossible (normalizedRoutes (good false)) good

/-! Relabel the arbitrary phase lever's two outlets and retained bit.
This involution is generic over all sorter networks. -/
def swapPhase (n : Network) : Network where
  discharge := n.discharge
  leverOut i b := n.leverOut i (if i = 1 then !b else b)
  sorterOut := n.sorterOut

open MarbleRoom.PhaseRoutes (relabel relabelTwice flipComm)

theorem swapTwice (n : Network) : swapPhase (swapPhase n) = n := by
  obtain ⟨discharge,lever,sorter⟩ := n
  simp only [swapPhase, Network.mk.injEq, true_and, and_true]
  funext i b
  by_cases h : i = 1 <;> simp [h]

theorem swappedLever (n : Network) (bs : Nat → Bool) (i : Nat) :
    (swapPhase n).leverOut i (flip bs 1 i) = n.leverOut i (bs i) := by
  by_cases h : i = 1 <;> simp [swapPhase,SorterNecessity.flip,h]

theorem relabelStep {n : Network} {s t : Room} (step : Step n s t) :
    Step (swapPhase n) (relabel s) (relabel t) := by
  cases step with
  | blind e =>
    cases e with
    | tip bs => exact .blind (.tip _)
    | control i h bs active =>
      have ev := Blind.control (n := swapPhase n) i h (flip bs 1) active
      rw [swappedLever,flipComm _ 1 i] at ev
      exact .blind ev
    | helper c i bs active =>
      have ev := Blind.helper (n := swapPhase n) c i (flip bs 1) active
      rw [swappedLever,flipComm _ 1 i] at ev
      exact .blind ev
  | sortControl i h bs active => exact .sortControl i h _ active
  | sortHelper c i bs active => exact .sortHelper c i _ active

theorem relabelReach {n : Network} {s t : Room} (r : Reach (Step n) s t) :
    Reach (Step (swapPhase n)) (relabel s) (relabel t) := by
  induction r with
  | refl => exact .refl
  | next _ e ih => exact .next ih (relabelStep e)

theorem relabelAcc {n : Network} {s : Room}
    (a : Acc (fun t s => Step n s t) s) :
    Acc (fun t s => Step (swapPhase n) s t) (relabel s) := by
  induction a with
  | intro s _ ih =>
    constructor
    intro t step
    have st := relabelStep step
    rw [swapTwice,relabelTwice] at st
    have next := ih _ st
    rw [relabelTwice] at next
    exact next

theorem relabelStart (b p : Bool) :
    relabel (R .barrel .barrel b p) = R .barrel .barrel b (!p) := by
  simp [relabel,R,flipP]

theorem normalizeTrue {n : Network} {b : Bool} (g : GoodAt n b true) :
    Good (swapPhase n) b := by
  have invStart : relabel (R .barrel .barrel b false) = R .barrel .barrel b true :=
    relabelStart b false
  have back {t : Room} (r : Reach (Step (swapPhase n)) (R .barrel .barrel b false) t) :
      Reach (Step n) (R .barrel .barrel b true) (relabel t) := by
    have v := relabelReach r
    rw [swapTwice,invStart] at v
    exact v
  refine ⟨?_,?_,?_,?_,?_,?_⟩
  · intro t r
    exact g.safe (relabel t) (back r)
  · intro t k r endp
    have result := g.write _ k (back r) endp
    simpa [relabel,SorterNecessity.flip,R,bits] using result
  · have a := relabelAcc g.finite
    rw [relabelStart] at a
    exact a
  · intro s i r e
    exact g.controlLever _ _ (back r) e
  · intro s k r e
    exact g.terminalOut _ _ (back r) e
  · intro s i r e
    exact g.helperLever _ _ (back r) e

/-- The through interface cannot be realized with only one phase lever,
regardless of the number of stateless sorters and the phase label.
The proof uses only actual local contacts and accessibility. -/
theorem arbitrarySortersAnyPhaseImpossible (n : Network) (p : Bool) :
    ¬ (∀ b, GoodAt n b p) := by
  intro good
  cases p
  · exact arbitrarySortersOnePhaseImpossible n good
  · exact arbitrarySortersOnePhaseImpossible (swapPhase n) (fun b => normalizeTrue (good b))

#print axioms normalizedRoutes
#print axioms arbitrarySortersOnePhaseImpossible
#print axioms arbitrarySortersAnyPhaseImpossible
end MarbleRoom.OnePhaseRoutes
