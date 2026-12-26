import PhaseRace

/-! Forced control routing in the six-site direct-read normal form.
All seven free outlets are variables over the nine actual locations.
-/
namespace MarbleRoom.PhaseRoutes
open MarbleRoom.SorterNecessity MarbleRoom.FirstDiscriminator MarbleRoom.PhaseRace

structure RawWiring where
  discharge : Site
  xc : Site
  xh : Site
  lh : Site
  rh : Site
  p0 : Site
  p1 : Site
  deriving Repr

def RawWiring.network (w : RawWiring) : Network where
  discharge := w.discharge.place
  leverOut i b := match i, b with
    | 0, false => .sorter 1
    | 0, true => .sorter 2
    | 1, false => w.p0.place
    | 1, true => w.p1.place
    | _, _ => .barrel
  sorterOut i m := match i, m with
    | 0, false => w.xc.place
    | 0, true => w.xh.place
    | 1, false => .out 0
    | 1, true => w.lh.place
    | 2, false => .out 1
    | 2, true => w.rh.place
    | _, _ => .barrel

structure RawGood (w : RawWiring) (b : Bool) : Prop where
  safe : Safe w.network 0 (start b)
  write : TerminalWrite w.network 0 (start b)
  finite : Acc (fun t s => Step w.network s t) (start b)

theorem rawRelease (w : RawWiring) (b p : Bool) :
    Step w.network (room .B .B b p) (room w.discharge w.discharge b p) :=
  .blind (.tip _)

theorem rawX (w : RawWiring) (h : Site) (b p : Bool) (active : live h.place) :
    Step w.network (room .X h b p) (room w.xc h b p) :=
  .sortControl 0 _ _ active

theorem rawP0 (w : RawWiring) (h : Site) (b : Bool) (active : live h.place) :
    Step w.network (room .P h b false) (room w.p0 h b true) := by
  have s := Blind.control (n := w.network) 1 h.place (bits b false) active
  rw [flipP] at s
  exact .blind s

theorem rawP1 (w : RawWiring) (h : Site) (b : Bool) (active : live h.place) :
    Step w.network (room .P h b true) (room w.p1 h b false) := by
  have s := Blind.control (n := w.network) 1 h.place (bits b true) active
  rw [flipP] at s
  exact .blind s

theorem rawHelperP1 (w : RawWiring) (c : Site) (b : Bool) (active : live c.place) :
    Step w.network (room c .P b true) (room c w.p1 b false) := by
  have s := Blind.helper (n := w.network) c.place 1 (bits b true) active
  rw [flipP] at s
  exact .blind s

theorem rawAcc {w : RawWiring} {s t : Room}
    (a : Acc (fun v u => Step w.network u v) s)
    (r : Reach (Step w.network) s t) :
    Acc (fun v u => Step w.network u v) t := by
  induction r with
  | refl => exact a
  | next _ step ih => exact Acc.inv ih step

theorem noSelf {α : Type} {r : α → α → Prop} {s : α}
    (a : Acc r s) (loop : r s s) : False := by
  induction a with
  | intro x _ ih => exact ih x loop loop

/-- If control is at L/R, it can immediately take a forbidden read exit. -/
theorem noRead {w : RawWiring} {b : Bool} (g : RawGood w b)
    {s : Room} (r : Reach (Step w.network) (start b) s)
    (p : s.control = .sorter 1 ∨ s.control = .sorter 2) : False := by
  obtain ⟨c,h,bits⟩ := s
  rcases p with p | p
  · simp only at p
    subst c
    have step := Step.sortControl (n := w.network) 1 h bits (g.safe _ r).2.2.2
    exact (g.safe _ (.next r step)).2.1 rfl
  · simp only at p
    subst c
    have step := Step.sortControl (n := w.network) 2 h bits (g.safe _ r).2.2.2
    exact (g.safe _ (.next r step)).2.2.1 rfl

theorem dischargeCases (w : RawWiring) (g : RawGood w false) :
    w.discharge = .X ∨ w.discharge = .P := by
  have st := rawRelease w false false
  have r := Reach.next (Reach.refl (r := Step w.network)) st
  cases h : w.discharge
  · have e : Step w.network (start false) (start false) := by
      simpa [h,start] using st
    exact False.elim (noSelf g.finite e)
  · exact False.elim ((g.safe _ r).1 (by simp [room,h,Site.place]))
  · exact False.elim (noRead g r (.inl (by simp [room,h,Site.place])))
  · exact False.elim (noRead g r (.inr (by simp [room,h,Site.place])))
  · exact .inl rfl
  · exact .inr rfl
  · exact False.elim (by simpa [room,h,Site.place,live] using (g.safe _ r).2.2.2)
  · exact False.elim (by simpa [room,h,Site.place,live] using (g.safe _ r).2.2.2)
  · exact False.elim (by simpa [room,h,Site.place,live] using (g.safe _ r).2.2.2)

theorem liveProgress {n : Network} {s : Room}
    (c : live s.control) (h : live s.helper) :
    ∃ t, Step n s t := by
  obtain ⟨p,q,bits⟩ := s
  cases p with
  | out _ => exact False.elim c
  | lever i => exact ⟨_, .blind (.control i q bits h)⟩
  | sorter i => exact ⟨_, .sortControl i q bits h⟩
  | barrel =>
    cases q with
    | out _ => exact False.elim h
    | barrel => exact ⟨_, .blind (.tip bits)⟩
    | lever i => exact ⟨_, .blind (.helper .barrel i bits c)⟩
    | sorter i => exact ⟨_, .sortHelper .barrel i bits c⟩

theorem terminalReachAux (w : RawWiring) (b : Bool) (g : RawGood w b)
    (s : Room) (a : Acc (fun t s => Step w.network s t) s) :
    Reach (Step w.network) (start b) s →
    ∃ t k, Reach (Step w.network) s t ∧ t.control = .out k := by
  induction a with
  | intro s _ ih =>
    intro r
    have safe := g.safe _ r
    obtain ⟨c,h,bits⟩ := s
    cases c with
    | out k => exact ⟨_, k, .refl, rfl⟩
    | barrel =>
      obtain ⟨t, st⟩ := liveProgress (n := w.network) (s := ⟨.barrel,h,bits⟩)
        True.intro safe.2.2.2
      obtain ⟨v, k, path, endp⟩ := ih _ st (.next r st)
      exact ⟨v, k, reachAppend (.next .refl st) path, endp⟩
    | lever i =>
      obtain ⟨t, st⟩ := liveProgress (n := w.network) (s := ⟨.lever i,h,bits⟩)
        True.intro safe.2.2.2
      obtain ⟨v, k, path, endp⟩ := ih _ st (.next r st)
      exact ⟨v, k, reachAppend (.next .refl st) path, endp⟩
    | sorter i =>
      obtain ⟨t, st⟩ := liveProgress (n := w.network) (s := ⟨.sorter i,h,bits⟩)
        True.intro safe.2.2.2
      obtain ⟨v, k, path, endp⟩ := ih _ st (.next r st)
      exact ⟨v, k, reachAppend (.next .refl st) path, endp⟩

theorem dataOrVisit (w : RawWiring) (b : Bool) (g : RawGood w b)
    {t : Room} (r : Reach (Step w.network) (start b) t) :
    t.bits 0 = b ∨ ∃ s, Reach (Step w.network) (start b) s ∧ s.helper = .lever 0 := by
  induction r with
  | refl => exact .inl rfl
  | next prior event ih =>
    rcases ih with eq | visit
    · cases event with
      | blind e =>
        cases e with
        | tip bits => exact .inl eq
        | control i h bits active =>
          have ne : 0 ≠ i := fun e => (g.safe _ prior).1 (by rw [e])
          exact .inl (by simpa [SorterNecessity.flip,ne] using eq)
        | helper c i bits active =>
          by_cases e : 0 = i
          · exact .inr ⟨_,prior,by rw [e]⟩
          · exact .inl (by simpa [SorterNecessity.flip,e] using eq)
      | sortControl i h bits active => exact .inl eq
      | sortHelper c i bits active => exact .inl eq
    · exact .inr visit

theorem helperVisits (w : RawWiring) (g : RawGood w false) :
    ∃ s, Reach (Step w.network) (start false) s ∧ s.helper = .lever 0 := by
  obtain ⟨t,k,path,terminal⟩ := terminalReachAux w false g _ g.finite .refl
  rcases dataOrVisit w false g path with same | visit
  · have changed := g.write _ k path terminal
    change t.bits 0 = true at changed
    rw [same] at changed
    cases changed
  · exact visit

/-- Any reachable control sorter belongs to the given finite alphabet;
the same holds for the helper. This follows directly from wiring closure,
not by assuming every generic Nat index denotes a physical part. -/
def contained (p : Place) : Prop := ∃ s : Site, s.place = p

theorem containedLever (w : RawWiring) (i : Nat) (b : Bool) :
    contained (w.network.leverOut i b) := by
  cases i with
  | zero => cases b <;> first | exact ⟨.L,rfl⟩ | exact ⟨.R,rfl⟩
  | succ i =>
    cases i with
    | zero => cases b <;> first | exact ⟨w.p0,rfl⟩ | exact ⟨w.p1,rfl⟩
    | succ i => exact ⟨.B,rfl⟩

theorem containedSorter (w : RawWiring) (i : Nat) (b : Bool) :
    contained (w.network.sorterOut i b) := by
  match i with
  | 0 => cases b <;> first | exact ⟨w.xc,rfl⟩ | exact ⟨w.xh,rfl⟩
  | 1 => cases b <;> first | exact ⟨.E0,rfl⟩ | exact ⟨w.lh,rfl⟩
  | 2 => cases b <;> first | exact ⟨.E1,rfl⟩ | exact ⟨w.rh,rfl⟩
  | i+3 => exact ⟨.B,rfl⟩

theorem closure (w : RawWiring) (b : Bool) {s : Room}
    (r : Reach (Step w.network) (start b) s) :
    contained s.control ∧ contained s.helper := by
  induction r with
  | refl => exact ⟨⟨.B,rfl⟩,⟨.B,rfl⟩⟩
  | next _ event ih =>
    cases event with
    | blind e =>
      cases e with
      | tip bits => exact ⟨⟨w.discharge,rfl⟩,⟨w.discharge,rfl⟩⟩
      | control i h bits active => exact ⟨containedLever w i (bits i),ih.2⟩
      | helper c i bits active => exact ⟨ih.1,containedLever w i (bits i)⟩
    | sortControl i h bits active => exact ⟨containedSorter w i false,ih.2⟩
    | sortHelper c i bits active => exact ⟨ih.1,containedSorter w i true⟩

theorem xcInternal (w : RawWiring) (g : RawGood w false) :
    live w.xc.place := by
  obtain ⟨s,r,visit⟩ := helperVisits w g
  obtain ⟨_,i,first,notL,notR⟩ := three_sorters_effective rfl g.safe r visit
    (left := 1) (right := 2) rfl rfl
  obtain ⟨t,rt,atC,_⟩ := first_control rfl first
  obtain ⟨site,eq⟩ := (closure w false (neutral_reachable rt)).1
  rw [atC] at eq
  have zero : i = 0 := by
    cases site <;> simp [Site.place] at eq
    · exact False.elim (notL eq.symm)
    · exact False.elim (notR eq.symm)
    · exact eq.symm
  subst i
  exact first_control_internal rfl g.safe g.write first

theorem hasTerminalTwo (w : RawWiring) (g : RawGood w false) :
    ∃ t, Reach (Step w.network) (start false) t ∧ t.control = .out 2 := by
  obtain ⟨t,k,path,terminal⟩ := terminalReachAux w false g _ g.finite .refl
  obtain ⟨p,eq⟩ := (closure w false path).1
  rw [terminal] at eq
  cases p <;> simp [Site.place] at eq
  · exact False.elim ((g.safe _ path).2.1 (eq ▸ terminal))
  · exact False.elim ((g.safe _ path).2.2.1 (eq ▸ terminal))
  · exact ⟨t,path,eq ▸ terminal⟩

theorem pExit (w : RawWiring) (g : RawGood w false) :
    w.p0 = .E2 ∨ w.p1 = .E2 := by
  have xLive := xcInternal w g
  have d := dischargeCases w g
  obtain ⟨t,r,terminal⟩ := hasTerminalTwo w g
  by_cases p0 : w.p0 = .E2
  · exact .inl p0
  by_cases p1 : w.p1 = .E2
  · exact .inr p1
  exfalso
  have impossible : ∀ s, Reach (Step w.network) (start false) s →
      s.control ≠ .out 2 := by
    intro s path
    induction path with
    | refl => decide
    | next pre event ih =>
      cases event with
      | blind e =>
        cases e with
        | tip bits =>
          rcases d with d | d <;> simp [RawWiring.network,d,Site.place]
        | control i h bits active =>
          -- Only P can be a reachable control lever.
          obtain ⟨p,eq⟩ := (closure w false pre).1
          have i1 : i = 1 := by
            cases p <;> simp [Site.place] at eq
            · exact False.elim ((g.safe _ pre).1 (by rw [eq]))
            · exact eq.symm
          subst i
          cases b : bits 1
          · change w.p0.place ≠ .out 2
            cases e : w.p0 <;> simp [e,Site.place] at p0 ⊢
          · change w.p1.place ≠ .out 2
            cases e : w.p1 <;> simp [e,Site.place] at p1 ⊢
        | helper c i bits active => exact ih
      | sortControl i h bits active =>
        obtain ⟨p,eq⟩ := (closure w false pre).1
        cases p <;> simp [Site.place] at eq
        · subst i; simp [RawWiring.network]
        · subst i; simp [RawWiring.network]
        · subst i
          cases h : w.xc <;> simp [RawWiring.network,Site.place,live,h] at xLive ⊢
      | sortHelper c i bits active => exact ih
  exact impossible t r terminal

theorem unchangedControlLive {w : RawWiring} (g : RawGood w false)
    {c h : Site} {p : Bool}
    (r : Reach (Step w.network) (start false) (room c h false p)) :
    live c.place := by
  cases c <;> try trivial
  all_goals
    have bad := g.write _ _ r rfl
    change false = true at bad
    cases bad

theorem dischargeX (w : RawWiring) (g : RawGood w false) :
    w.discharge = .X := by
  rcases dischargeCases w g with d | d
  · exact d
  · exfalso
    have first : Reach (Step w.network) (start false) (room .P .P false false) :=
      .next .refl (by simpa [d] using rawRelease w false false)
    have moved := Reach.next first (rawP0 w .P false True.intro)
    have p0Live := unchangedControlLive g moved
    rcases pExit w g with e | e
    · simp [e,Site.place,live] at p0Live
    · have step := rawHelperP1 w w.p0 false p0Live
      have bad := (g.safe _ (.next moved step)).2.2.2
      simp [room,e,Site.place,live] at bad

theorem xcP (w : RawWiring) (g : RawGood w false) :
    w.xc = .P := by
  have d := dischargeX w g
  have first : Reach (Step w.network) (start false) (room .X .X false false) :=
    .next .refl (by simpa [d] using rawRelease w false false)
  have step := rawX w .X false false True.intro
  have moved := Reach.next first step
  have cLive := unchangedControlLive g moved
  cases e : w.xc
  · -- Control waits at B; the helper can either return or wander.
    -- Exclude this case by the first terminal's predecessor, since
    -- control can only alternate B and X, never reach the exit.
    obtain ⟨t,r,terminal⟩ := hasTerminalTwo w g
    have inv : ∀ t, Reach (Step w.network) (start false) t →
        t.control = .barrel ∨ t.control = .sorter 0 := by
      intro s path
      induction path with
      | refl => exact .inl rfl
      | next _ step ih =>
        cases step with
        | blind b =>
          cases b with
          | tip bits => exact .inr (by simp [RawWiring.network,d,Site.place])
          | control i h bits active => simp at ih
          | helper c i bits active => exact ih
        | sortControl i h bits active =>
          have i0 : i = 0 := by simpa using ih
          subst i
          exact .inl (by simp [RawWiring.network,e,Site.place])
        | sortHelper c i bits active => exact ih
    rcases inv t r with x | x <;> rw [terminal] at x <;> cases x
  · exact False.elim ((g.safe _ moved).1 (by simp [room,e,Site.place]))
  · exact False.elim (noRead g moved (.inl (by simp [room,e,Site.place])))
  · exact False.elim (noRead g moved (.inr (by simp [room,e,Site.place])))
  · have loop : Step w.network (room .X .X false false) (room .X .X false false) := by
      simpa [e] using step
    exact False.elim (noSelf (rawAcc g.finite first) loop)
  · rfl
  all_goals simp [e,Site.place,live] at cLive

theorem phaseRoutes (w : RawWiring) (g : RawGood w false) :
    w.p0 = .B ∧ w.p1 = .E2 := by
  have d := dischargeX w g
  have x := xcP w g
  have first : Reach (Step w.network) (start false) (room .X .X false false) :=
    .next .refl (by simpa [d] using rawRelease w false false)
  have before : Reach (Step w.network) (start false) (room .P .X false false) :=
    .next first (by simpa [x] using rawX w .X false false True.intro)
  have moved := Reach.next before (rawP0 w .X false True.intro)
  have p0Live := unchangedControlLive g moved
  have p1 : w.p1 = .E2 := by
    rcases pExit w g with e | e
    · simp [e,Site.place,live] at p0Live
    · exact e
  refine ⟨?_,p1⟩
  cases e : w.p0
  · rfl
  · exact False.elim ((g.safe _ moved).1 (by simp [room,e,Site.place]))
  · exact False.elim (noRead g moved (.inl (by simp [room,e,Site.place])))
  · exact False.elim (noRead g moved (.inr (by simp [room,e,Site.place])))
  · have atX : Reach (Step w.network) (start false) (room .X .X false true) := by
      simpa [e] using moved
    have atP : Reach (Step w.network) (start false) (room .P .X false true) :=
      .next atX (by simpa [x] using rawX w .X false true True.intro)
    have terminal : Reach (Step w.network) (start false) (room .E2 .X false false) :=
      .next atP (by simpa [p1] using rawP1 w .X false True.intro)
    exact False.elim (unchangedControlLive g terminal)
  · have atP : Reach (Step w.network) (start false) (room .P .X false true) := by
      simpa [e] using moved
    have terminal : Reach (Step w.network) (start false) (room .E2 .X false false) :=
      .next atP (by simpa [p1] using rawP1 w .X false True.intro)
    exact False.elim (unchangedControlLive g terminal)
  all_goals simp [e,Site.place,live] at p0Live

def RawWiring.normalized (w : RawWiring) : Wiring := ⟨w.xh,w.lh,w.rh⟩

theorem forcedNetwork (w : RawWiring) (g : RawGood w false) :
    w.network = w.normalized.network := by
  have d := dischargeX w g
  have x := xcP w g
  obtain ⟨p0,p1⟩ := phaseRoutes w g
  cases w
  subst_vars
  rfl

/-- Complete six-site exclusion: every one of the seven outlet coordinates
is unrestricted over the exact nine-site alphabet, but no wiring satisfies
all-schedule safe, terminating fresh T for both old data bits. -/
theorem sixSiteImpossible (w : RawWiring) :
    ¬ (∀ b, RawGood w b) := by
  intro good
  have eq := forcedNetwork w (good false)
  apply normalizedPhaseImpossible w.normalized
  intro b
  obtain ⟨safe,write,finite⟩ := good b
  rw [eq] at safe write finite
  exact ⟨safe,write,finite⟩

#print axioms dischargeCases
#print axioms dataOrVisit
#print axioms helperVisits
#print axioms xcInternal
#print axioms pExit
#print axioms dischargeX
#print axioms xcP
#print axioms phaseRoutes
#print axioms sixSiteImpossible

/-! The initial label of the phase bit is immaterial, provided it does not
depend on the old data bit. Swapping the two P outlets and complementing
P's retained bit is an exact involution of the local transitions. -/

def RawWiring.swapPhase (w : RawWiring) : RawWiring :=
  {w with p0 := w.p1, p1 := w.p0}

def relabel (s : Room) : Room :=
  {s with bits := SorterNecessity.flip s.bits 1}

theorem flipComm (b : Nat → Bool) (i j : Nat) :
    SorterNecessity.flip (SorterNecessity.flip b i) j =
    SorterNecessity.flip (SorterNecessity.flip b j) i := by
  funext k
  by_cases ij : i = j
  · subst j
    rfl
  · by_cases e : k = i <;> by_cases f : k = j <;>
      simp [SorterNecessity.flip,e,f,ij,Ne.symm ij]

theorem relabelTwice (s : Room) : relabel (relabel s) = s := by
  obtain ⟨c,h,bits⟩ := s
  have e : SorterNecessity.flip (SorterNecessity.flip bits 1) 1 = bits := by
    funext j
    by_cases eq : j = 1 <;> simp [SorterNecessity.flip,eq]
  simp [relabel,e]

theorem swapTwice (w : RawWiring) : w.swapPhase.swapPhase = w := by
  cases w
  rfl

theorem swappedLever (w : RawWiring) (bits : Nat → Bool) (i : Nat) :
    w.swapPhase.network.leverOut i (SorterNecessity.flip bits 1 i) =
      w.network.leverOut i (bits i) := by
  match i with
  | 0 => cases b : bits 0 <;> simp [RawWiring.swapPhase,RawWiring.network,SorterNecessity.flip,b]
  | 1 => cases b : bits 1 <;> simp [RawWiring.swapPhase,RawWiring.network,SorterNecessity.flip,b]
  | i+2 => rfl

theorem relabelStep {w : RawWiring} {s t : Room} (st : Step w.network s t) :
    Step w.swapPhase.network (relabel s) (relabel t) := by
  cases st with
  | blind e =>
    cases e with
    | tip bits => exact .blind (.tip _)
    | control i h bits active =>
      have ev := Blind.control (n := w.swapPhase.network) i h
        (SorterNecessity.flip bits 1) active
      rw [swappedLever,flipComm _ 1 i] at ev
      exact .blind ev
    | helper c i bits active =>
      have ev := Blind.helper (n := w.swapPhase.network) c i
        (SorterNecessity.flip bits 1) active
      rw [swappedLever,flipComm _ 1 i] at ev
      exact .blind ev
  | sortControl i h bits active => exact .sortControl i h _ active
  | sortHelper c i bits active => exact .sortHelper c i _ active

theorem relabelReach {w : RawWiring} {s t : Room}
    (r : Reach (Step w.network) s t) :
    Reach (Step w.swapPhase.network) (relabel s) (relabel t) := by
  induction r with
  | refl => exact .refl
  | next _ step ih => exact .next ih (relabelStep step)

theorem relabelAcc {w : RawWiring} {s : Room}
    (a : Acc (fun t s => Step w.network s t) s) :
    Acc (fun t s => Step w.swapPhase.network s t) (relabel s) := by
  induction a with
  | intro s _ ih =>
    constructor
    intro t step
    have st := relabelStep step
    rw [swapTwice, relabelTwice] at st
    have next := ih _ st
    rw [relabelTwice] at next
    exact next

def phaseStart (b p : Bool) : Room := room .B .B b p

theorem relabelStart (b p : Bool) :
    relabel (phaseStart b p) = phaseStart b (!p) := by
  simp [relabel,phaseStart,room,flipP]

/-- A valid true-initialized phase would yield a valid false-initialized
phase via the involution. Thus arbitrary data-independent initialization
does not enlarge the class of admissible wirings. -/
theorem anyFixedPhaseImpossible (w : RawWiring) (p : Bool) :
    ¬ (∀ b, Safe w.network 0 (phaseStart b p) ∧
      TerminalWrite w.network 0 (phaseStart b p) ∧
      Acc (fun t s => Step w.network s t) (phaseStart b p)) := by
  intro good
  cases p
  · apply sixSiteImpossible w
    intro b
    exact ⟨(good b).1,(good b).2.1,(good b).2.2⟩
  · apply sixSiteImpossible w.swapPhase
    intro b
    obtain ⟨safe,write,finite⟩ := good b
    have invStart : relabel (start b) = phaseStart b true :=
      relabelStart b false
    refine ⟨?_,?_,?_⟩
    · intro t r
      have back := relabelReach r
      rw [swapTwice,invStart] at back
      exact safe (relabel t) back
    · intro t k r h
      have back := relabelReach r
      rw [swapTwice,invStart] at back
      have result := write _ k back h
      simpa [relabel,SorterNecessity.flip,phaseStart,start,room,bits] using result
    · have a := relabelAcc finite
      rw [relabelStart] at a
      exact a

#print axioms relabelStep
#print axioms relabelReach
#print axioms relabelAcc
#print axioms anyFixedPhaseImpossible

end MarbleRoom.PhaseRoutes
