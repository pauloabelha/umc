import FirstDiscriminator

/-!
## Independent helper phase is necessary after the forced routing prefix

The state and step relation below are the actual generic marble-room
semantics used by the first-discriminator proof. The only assumptions
on the three helper sorter outlets are the six-site location alphabet.
The normalized control routes are the ones derived in steps 1–4 of the
hand proof. The final race does not need the executable enumeration.
-/
namespace MarbleRoom.PhaseRace
open MarbleRoom.SorterNecessity MarbleRoom.FirstDiscriminator

inductive Site where
  | B | D | L | R | X | P | E0 | E1 | E2
  deriving DecidableEq, Repr

def Site.place : Site → Place
  | .B => .barrel
  | .D => .lever 0
  | .L => .sorter 1
  | .R => .sorter 2
  | .X => .sorter 0
  | .P => .lever 1
  | .E0 => .out 0
  | .E1 => .out 1
  | .E2 => .out 2

structure Wiring where
  xh : Site
  lh : Site
  rh : Site

def Wiring.network (w : Wiring) : Network where
  discharge := .sorter 0
  leverOut i b := match i, b with
    | 0, false => .sorter 1
    | 0, true => .sorter 2
    | 1, false => .barrel
    | 1, true => .out 2
    | _, _ => .barrel
  sorterOut i m := match i, m with
    | 0, false => .lever 1
    | 0, true => w.xh.place
    | 1, false => .out 0
    | 1, true => w.lh.place
    | 2, false => .out 1
    | 2, true => w.rh.place
    | _, _ => .barrel

def bits (b p : Bool) : Nat → Bool
  | 0 => b
  | 1 => p
  | _ => false

def room (c h : Site) (b p : Bool) : Room :=
  ⟨c.place, h.place, bits b p⟩

def start (b : Bool) : Room := room .B .B b false

theorem flipD (b p : Bool) : flip (bits b p) 0 = bits (!b) p := by
  funext i
  match i with
  | 0 | 1 | i+2 => simp [SorterNecessity.flip, bits]

theorem flipP (b p : Bool) : flip (bits b p) 1 = bits b (!p) := by
  funext i
  match i with
  | 0 | 1 | i+2 => simp [SorterNecessity.flip, bits]

theorem release (w : Wiring) (b p : Bool) :
    Step w.network (room .B .B b p) (room .X .X b p) :=
  .blind (.tip _)

theorem controlX (w : Wiring) (h : Site) (b p : Bool)
    (active : live h.place) :
    Step w.network (room .X h b p) (room .P h b p) :=
  .sortControl 0 _ _ active

theorem controlP0 (w : Wiring) (h : Site) (b : Bool)
    (active : live h.place) :
    Step w.network (room .P h b false) (room .B h b true) := by
  have s := Blind.control (n := w.network) 1 h.place (bits b false) active
  rw [flipP] at s
  exact .blind s

theorem controlP1 (w : Wiring) (h : Site) (b : Bool)
    (active : live h.place) :
    Step w.network (room .P h b true) (room .E2 h b false) := by
  have s := Blind.control (n := w.network) 1 h.place (bits b true) active
  rw [flipP] at s
  exact .blind s

theorem helperP1 (w : Wiring) (c : Site) (b : Bool)
    (active : live c.place) :
    Step w.network (room c .P b true) (room c .E2 b false) := by
  have s := Blind.helper (n := w.network) c.place 1 (bits b true) active
  rw [flipP] at s
  exact .blind s

/-- Helper-only transitions through the non-phase subnetwork. No barrel
release is part of this relation, so it can be replayed with either
control at B or control waiting at X. -/
inductive Solo (w : Wiring) : Site × Bool → Site × Bool → Prop where
  | x (b) : Solo w (.X,b) (w.xh,b)
  | l (b) : Solo w (.L,b) (w.lh,b)
  | r (b) : Solo w (.R,b) (w.rh,b)
  | d0 : Solo w (.D,false) (.L,true)
  | d1 : Solo w (.D,true) (.R,false)

theorem soloStep {w : Wiring} {a z : Site × Bool} (s : Solo w a z)
    (c : Site) (p : Bool) (active : live c.place) :
    Step w.network (room c a.1 a.2 p) (room c z.1 z.2 p) := by
  cases s with
  | x b => exact .sortHelper _ 0 _ active
  | l b => exact .sortHelper _ 1 _ active
  | r b => exact .sortHelper _ 2 _ active
  | d0 =>
    have h := Blind.helper (n := w.network) c.place 0 (bits false p) active
    rw [flipD] at h
    exact .blind h
  | d1 =>
    have h := Blind.helper (n := w.network) c.place 0 (bits true p) active
    rw [flipD] at h
    exact .blind h

theorem soloReplay {w : Wiring} {a z : Site × Bool}
    (r : Reach (Solo w) a z) (c : Site) (p : Bool)
    (active : live c.place) :
    Reach (Step w.network) (room c a.1 a.2 p) (room c z.1 z.2 p) := by
  induction r with
  | refl => exact .refl
  | next _ step ih => exact .next ih (soloStep step c p active)

theorem reachAppend {α : Type} {r : α → α → Prop} {a b c : α}
    (ab : Reach r a b) (bc : Reach r b c) : Reach r a c := by
  induction bc with
  | refl => exact ab
  | next _ step ih => exact .next ih step

/-- Every reachable state is safe, every terminal has written the data,
and no infinite schedule is possible. Accessibility is on the inverse
of the actual transition relation. -/
structure Good (w : Wiring) (b : Bool) : Prop where
  safe : Safe w.network 0 (start b)
  write : TerminalWrite w.network 0 (start b)
  finite : Acc (fun t s => Step w.network s t) (start b)

theorem reachableAcc {w : Wiring} {s t : Room}
    (a : Acc (fun v u => Step w.network u v) s)
    (r : Reach (Step w.network) s t) :
    Acc (fun v u => Step w.network u v) t := by
  induction r with
  | refl => exact a
  | next _ step ih => exact Acc.inv ih step

theorem waitingPrefix (w : Wiring) (b : Bool) :
    Reach (Step w.network) (start b) (room .B .X b true) :=
  .next (.next (.next .refl (release w b false))
    (controlX w .X b false True.intro)) (controlP0 w .X b True.intro)

/-- At the waiting checkpoint, the helper must reach B through
non-phase contacts. The proof follows accessibility of actual schedules,
rather than assuming that the helper's traversal terminates. -/
theorem mustReturnAux (w : Wiring) (old : Bool) (g : Good w old)
    (s : Room) (a : Acc (fun t s => Step w.network s t) s) :
    ∀ h b, s = room .B h b true →
      Reach (Step w.network) (start old) s →
      ∃ z, Reach (Solo w) (h,b) (.B,z) := by
  induction a with
  | intro s below ih =>
    intro h b eq r
    subst s
    cases h with
    | B => exact ⟨b, .refl⟩
    | E0 => exact False.elim ((g.safe _ r).2.2.2)
    | E1 => exact False.elim ((g.safe _ r).2.2.2)
    | E2 => exact False.elim ((g.safe _ r).2.2.2)
    | P =>
      have bad := g.safe _ (.next r (helperP1 w .B b True.intro))
      exact False.elim bad.2.2.2
    | X =>
      have st := soloStep (Solo.x (w := w) b) .B true True.intro
      obtain ⟨z, path⟩ := ih _ st _ _ rfl (.next r st)
      exact ⟨z, reachAppend (.next .refl (.x b)) path⟩
    | L =>
      have st := soloStep (Solo.l (w := w) b) .B true True.intro
      obtain ⟨z, path⟩ := ih _ st _ _ rfl (.next r st)
      exact ⟨z, reachAppend (.next .refl (.l b)) path⟩
    | R =>
      have st := soloStep (Solo.r (w := w) b) .B true True.intro
      obtain ⟨z, path⟩ := ih _ st _ _ rfl (.next r st)
      exact ⟨z, reachAppend (.next .refl (.r b)) path⟩
    | D =>
      cases b
      · have st := soloStep (Solo.d0 (w := w)) .B true True.intro
        obtain ⟨z, path⟩ := ih _ st _ _ rfl (.next r st)
        exact ⟨z, reachAppend (.next .refl .d0) path⟩
      · have st := soloStep (Solo.d1 (w := w)) .B true True.intro
        obtain ⟨z, path⟩ := ih _ st _ _ rfl (.next r st)
        exact ⟨z, reachAppend (.next .refl .d1) path⟩

/-- Follow control immediately after the second release. The held helper
cannot affect data during this schedule. Thus the first solo trip must
already have complemented data. -/
theorem returnComplements (w : Wiring) (b : Bool) (g : Good w b) :
    Reach (Solo w) (.X,b) (.B,!b) := by
  have pre := waitingPrefix w b
  obtain ⟨z, path⟩ := mustReturnAux w b g _ (reachableAcc g.finite pre)
    .X b rfl pre
  have returned := reachAppend pre (soloReplay path .B true True.intro)
  have second := Reach.next returned (release w z true)
  have atP := Reach.next second (controlX w .X z true True.intro)
  have terminal := Reach.next atP (controlP1 w .X z True.intro)
  have changed := g.write _ 2 terminal rfl
  change z = !b at changed
  rw [← changed]
  exact path

/-- Once both phase-free helper trips are known, run the second one
before control. The same helper-only local path complements the
complemented bit. Control reads the phase lever and exits with the
original data. No schedule priorities or hidden helper state are used. -/
theorem normalizedPhaseImpossible (w : Wiring) :
    ¬ (∀ b, Good w b) := by
  intro good
  have first := returnComplements w false (good false)
  have second := returnComplements w true (good true)
  have pre := waitingPrefix w false
  have returned := reachAppend pre (soloReplay first .B true True.intro)
  have released := Reach.next returned (release w true true)
  have helperFirst := reachAppend released (soloReplay second .X true True.intro)
  have atP := Reach.next helperFirst (controlX w .B false true True.intro)
  have terminal := Reach.next atP (controlP1 w .B false True.intro)
  have impossible := (good false).write _ 2 terminal rfl
  change false = true at impossible
  cases impossible

#print axioms soloReplay
#print axioms mustReturnAux
#print axioms returnComplements
#print axioms normalizedPhaseImpossible

end MarbleRoom.PhaseRace
