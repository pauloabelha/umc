import PhaseRace
import ControlPhase

/-! An arbitrary-sorter replay obstruction after normalizing the control route.
The helper may visit the shared phase lever, any number of times. No
coalescence, fixed number of meetings, or helper path is assumed. -/
namespace MarbleRoom.OnePhaseReplay
open MarbleRoom.SorterNecessity MarbleRoom.FirstDiscriminator
open MarbleRoom.ControlPhase (SortOnly appendReach)
open MarbleRoom.PhaseRace (bits flipD flipP)

def R (c h : Place) (b p : Bool) : Room := ⟨c,h,bits b p⟩

structure Routes (n : Network) : Prop where
  active : live n.discharge
  toPhase : Reach (SortOnly n) n.discharge (.lever 1)
  back : Reach (SortOnly n) (n.leverOut 1 false) .barrel
  exit : Reach (SortOnly n) (n.leverOut 1 true) (.out 2)

structure GoodAt (n : Network) (old phase : Bool) : Prop where
  safe : Safe n 0 (R .barrel .barrel old phase)
  write : TerminalWrite n 0 (R .barrel .barrel old phase)
  finite : Acc (fun t s => Step n s t) (R .barrel .barrel old phase)
  controlLever : ∀ s i, Reach (Step n) (R .barrel .barrel old phase) s →
    s.control = .lever i → i = 0 ∨ i = 1
  terminalOut : ∀ s k, Reach (Step n) (R .barrel .barrel old phase) s →
    s.control = .out k → k = 2
  helperLever : ∀ s i, Reach (Step n) (R .barrel .barrel old phase) s →
    s.helper = .lever i → i = 0 ∨ i = 1

abbrev Good (n : Network) (old : Bool) := GoodAt n old false

theorem accReach {n : Network} {s t : Room}
    (a : Acc (fun v u => Step n u v) s)
    (r : Reach (Step n) s t) : Acc (fun v u => Step n u v) t := by
  induction r with
  | refl => exact a
  | next _ e ih => exact Acc.inv ih e

theorem release (n : Network) (b p : Bool) :
    Step n (R .barrel .barrel b p) (R n.discharge n.discharge b p) :=
  .blind (.tip _)

theorem sortRun {n : Network} {x y h : Place} {b p : Bool}
    (active : live h) (path : Reach (SortOnly n) x y) :
    Reach (Step n) (R x h b p) (R y h b p) := by
  induction path with
  | refl => exact .refl
  | next _ e ih =>
    cases e with
    | contact i => exact .next ih (.sortControl i h _ active)

theorem control0 {n : Network} (routes : Routes n) (h : Place) (b : Bool)
    (active : live h) :
    Reach (Step n) (R n.discharge h b false) (R .barrel h b true) := by
  have first := sortRun (b := b) (p := false) active routes.toPhase
  have e := Blind.control (n := n) 1 h (bits b false) active
  rw [flipP] at e
  have middle : Reach (Step n) (R n.discharge h b false)
      (R (n.leverOut 1 false) h b true) := .next first (.blind e)
  exact appendReach middle (sortRun active routes.back)

theorem control1 {n : Network} (routes : Routes n) (h : Place) (b : Bool)
    (active : live h) :
    Reach (Step n) (R n.discharge h b true) (R (.out 2) h b false) := by
  have first := sortRun (b := b) (p := true) active routes.toPhase
  have e := Blind.control (n := n) 1 h (bits b true) active
  rw [flipP] at e
  have middle : Reach (Step n) (R n.discharge h b true)
      (R (n.leverOut 1 true) h b false) := .next first (.blind e)
  exact appendReach middle (sortRun active routes.exit)

structure HState where
  place : Place
  data : Bool
  phase : Bool

inductive Solo (n : Network) : HState → HState → Prop where
  | data (b p) : Solo n ⟨.lever 0,b,p⟩ ⟨n.leverOut 0 b,!b,p⟩
  | phase (b p) : Solo n ⟨.lever 1,b,p⟩ ⟨n.leverOut 1 p,b,!p⟩
  | sort (i b p) : Solo n ⟨.sorter i,b,p⟩ ⟨n.sorterOut i true,b,p⟩

def lift (c : Place) (h : HState) : Room := R c h.place h.data h.phase

theorem soloStep {n : Network} {s t : HState} (e : Solo n s t)
    (c : Place) (active : live c) : Step n (lift c s) (lift c t) := by
  cases e with
  | data b p =>
    have e := Blind.helper (n := n) c 0 (bits b p) active
    rw [flipD] at e
    exact .blind e
  | phase b p =>
    have e := Blind.helper (n := n) c 1 (bits b p) active
    rw [flipP] at e
    exact .blind e
  | sort i b p => exact .sortHelper c i _ active

theorem soloReplay {n : Network} {s t : HState} (r : Reach (Solo n) s t)
    (c : Place) (active : live c) : Reach (Step n) (lift c s) (lift c t) := by
  induction r with
  | refl => exact .refl
  | next _ e ih => exact .next ih (soloStep e c active)

/-- With control waiting alone at B, accessibility and safety force a
finite solo helper return. In particular, helper visits to P are allowed. -/
theorem mustReturn {n : Network} {old : Bool} (g : Good n old)
    (s : Room) (a : Acc (fun t s => Step n s t) s) :
    ∀ h : HState, s = lift .barrel h →
      Reach (Step n) (R .barrel .barrel old false) s →
      ∃ z q, Reach (Solo n) h ⟨.barrel,z,q⟩ := by
  induction a with
  | intro s below ih =>
    intro ⟨place,b,p⟩ eq r
    subst s
    cases place with
    | barrel => exact ⟨b,p,.refl⟩
    | out k => exact False.elim (g.safe _ r).2.2.2
    | sorter i =>
      let e := Solo.sort (n := n) i b p
      have step := soloStep e .barrel True.intro
      obtain ⟨z,q,path⟩ := ih _ step _ rfl (.next r step)
      exact ⟨z,q,appendReach (.next .refl e) path⟩
    | lever i =>
      rcases g.helperLever _ i r rfl with eq | eq
      · subst i
        let e := Solo.data (n := n) b p
        have step := soloStep e .barrel True.intro
        obtain ⟨z,q,path⟩ := ih _ step _ rfl (.next r step)
        exact ⟨z,q,appendReach (.next .refl e) path⟩
      · subst i
        let e := Solo.phase (n := n) b p
        have step := soloStep e .barrel True.intro
        obtain ⟨z,q,path⟩ := ih _ step _ rfl (.next r step)
        exact ⟨z,q,appendReach (.next .refl e) path⟩

/-- A terminating control-first execution from a phase-zero waiting state
can be mimicked by a helper-first execution from the phase-one release state.
The latter has the same data at its control exit. We also expose the ready
phase-one checkpoint before the control-first terminal release. -/
theorem reversePositive {n : Network} {s t u : Room}
    (first : Step n s t) (rest : Reach (Step n) t u) :
    Relation.TransGen (fun v u => Step n u v) u s := by
  induction rest with
  | refl => exact .single first
  | next _ e ih => exact Relation.TransGen.trans (Relation.TransGen.single e) ih

theorem paired {n : Network} (routes : Routes n) {old : Bool} (g : Good n old)
    (s : Room) (a : Acc (Relation.TransGen (fun t s => Step n s t)) s) :
    ∀ b, s = R .barrel .barrel b false →
      Reach (Step n) (R .barrel .barrel old false) s →
      ∃ z, Reach (Step n) s (R .barrel .barrel z true) ∧
        Reach (Step n) (R n.discharge n.discharge b true) (R (.out 2) .barrel z false) := by
  induction a with
  | intro s below ih =>
    intro b eq r
    subst s
    have tip := release n b false
    have pre := appendReach (.next .refl tip)
      (control0 routes n.discharge b routes.active)
    have wait := appendReach r pre
    obtain ⟨z,q,path⟩ := mustReturn g _ (accReach g.finite wait)
      ⟨n.discharge,b,true⟩ rfl wait
    have ret := soloReplay path .barrel True.intro
    have pref : Reach (Step n) (R .barrel .barrel b false) (R .barrel .barrel z q) :=
      appendReach pre ret
    have mirror : Reach (Step n) (R n.discharge n.discharge b true)
        (R n.discharge .barrel z q) := soloReplay path n.discharge routes.active
    cases q
    · have r1 := appendReach r pref
      have suffix := appendReach (control0 routes n.discharge b routes.active) ret
      have down := reversePositive tip suffix
      obtain ⟨v,advance,shadow⟩ := ih _ down z rfl r1
      have nextMirror := appendReach (control0 routes .barrel z True.intro)
        (.next .refl (release n z true))
      exact ⟨v,appendReach pref advance,appendReach (appendReach mirror nextMirror) shadow⟩
    · exact ⟨z,pref,appendReach mirror (control1 routes .barrel z True.intro)⟩

/-- Normalized route impossibility, irrespective of stateless sorters
and including arbitrary phase contacts by the helper. -/
theorem normalizedImpossible {n : Network} (routes : Routes n) :
    ¬ (∀ b, Good n b) := by
  intro good
  obtain ⟨z,ready,_⟩ := paired routes (good false) _ (good false).finite.transGen
      false rfl .refl
  have tip := Reach.next ready (release n z true)
  have terminal := appendReach tip (control1 routes n.discharge z routes.active)
  have hz := (good false).write _ 2 terminal rfl
  change z = true at hz
  subst z
  obtain ⟨v,ready2,shadow⟩ := paired routes (good true) _ (good true).finite.transGen
      true rfl .refl
  have terminal2 := appendReach (Reach.next ready2 (release n v true))
    (control1 routes n.discharge v routes.active)
  have hv := (good true).write _ 2 terminal2 rfl
  change v = false at hv
  subst v
  have bad := (good false).write _ 2 (appendReach tip shadow) rfl
  change false = true at bad
  cases bad

#print axioms paired
#print axioms normalizedImpossible
end MarbleRoom.OnePhaseReplay
