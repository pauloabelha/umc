import Std

/-! Boundary certificates for a serial, isolated model.
The relation must enumerate all maximal behaviors, including faults and
nontermination. This module does not establish that a physical model has
that coverage. Time uses a model-specific exact natural-number unit. -/
namespace UMC.Mechanics

structure Visit (Exit Ready Port Logical : Type) where
  out : Port
  bit : Logical
  exitState : Exit
  readyState : Ready
  exitTime : Nat
  readyTime : Nat

inductive Outcome (Visit : Type)
  | done (visit : Visit)
  | fault
  | diverges

structure Contract (Input Exit Ready Port Logical : Type) where
  admit : Input → Prop
  inlet : Input → Port
  retained : Input → Logical
  transition : Logical → Port → Logical × Port
  outgoing : Port → Exit → Prop
  ready : Logical → Ready → Prop
  deadline : Nat
  behavior : Input → Outcome (Visit Exit Ready Port Logical) → Prop
  inhabited : ∃ x, admit x
  existsOutcome : ∀ x, admit x → ∃ y, behavior x y
  correct : ∀ x, admit x → ∀ y, behavior x y →
    ∃ v, y = Outcome.done v ∧
      (v.bit, v.out) = transition (retained x) (inlet x) ∧
      outgoing v.out v.exitState ∧
      ready v.bit v.readyState ∧
      v.exitTime ≤ v.readyTime ∧ v.readyTime ≤ deadline

def Contract.ideal {X E R P B : Type} (C : Contract X E R P B)
    (x : X) : B × P := C.transition (C.retained x) (C.inlet x)

def Complete {X E R P B : Type} (C : Contract X E R P B)
    (x : X) (v : Visit E R P B) : Prop :=
  C.behavior x (.done v)

theorem no_fault {X E R P B : Type} (C : Contract X E R P B)
    (x : X) (hx : C.admit x) :
    ¬ C.behavior x .fault ∧ ¬ C.behavior x .diverges := by
  constructor
  · intro h
    obtain ⟨v, hv, _⟩ := C.correct x hx .fault h
    cases hv
  · intro h
    obtain ⟨v, hv, _⟩ := C.correct x hx .diverges h
    cases hv

theorem completes {X E R P B : Type} (C : Contract X E R P B)
    (x : X) (hx : C.admit x) : ∃ v, Complete C x v := by
  obtain ⟨y, hy⟩ := C.existsOutcome x hx
  obtain ⟨v, hv, _⟩ := C.correct x hx y hy
  refine ⟨v, ?_⟩
  simpa [Complete, hv] using hy

theorem visit_correct {X E R P B : Type} (C : Contract X E R P B)
    (x : X) (hx : C.admit x) (v : Visit E R P B)
    (h : Complete C x v) :
    (v.bit, v.out) = C.ideal x ∧ C.outgoing v.out v.exitState ∧
    C.ready v.bit v.readyState ∧
    v.exitTime ≤ v.readyTime ∧ v.readyTime ≤ C.deadline := by
  obtain ⟨w, hw, hc⟩ := C.correct x hx (.done v) h
  cases hw
  exact hc

/-- Strong serial composition: the actual modeled handoff must wait for A's
ready boundary. The explicit transport function has to include the exit
port and full outgoing state; it cannot silently invent an admissible state.
Physical validity of that function is a separate obligation. -/
def Compatible {X E R P B Y F S Q D : Type}
    (A : Contract X E R P B) (C : Contract Y F S Q D)
    (wire : P → E → Y) : Prop :=
  ∀ o e, A.outgoing o e → C.admit (wire o e)

theorem serial_exists {X E R P B Y F S Q D : Type}
    (A : Contract X E R P B) (C : Contract Y F S Q D)
    (wire : P → E → Y) (compat : Compatible A C wire) :
    ∃ x v w, A.admit x ∧ Complete A x v ∧
      Complete C (wire v.out v.exitState) w := by
  obtain ⟨x,hx⟩ := A.inhabited
  obtain ⟨v,hv⟩ := completes A x hx
  have h := visit_correct A x hx v hv
  obtain ⟨w,hw⟩ := completes C _ (compat _ _ h.2.1)
  exact ⟨x,v,w,hx,hv,hw⟩

theorem serial_sound {X E R P B Y F S Q D : Type}
    (A : Contract X E R P B) (C : Contract Y F S Q D)
    (wire : P → E → Y) (compat : Compatible A C wire)
    (x : X) (hx : A.admit x) (v : Visit E R P B)
    (hv : Complete A x v) (w : Visit F S Q D)
    (hw : Complete C (wire v.out v.exitState) w) :
    (v.bit,v.out) = A.ideal x ∧
    (w.bit,w.out) = C.ideal (wire v.out v.exitState) ∧
    A.ready v.bit v.readyState ∧ C.ready w.bit w.readyState ∧
    v.readyTime + w.readyTime ≤ A.deadline + C.deadline := by
  obtain ⟨hA,hExit,hReady,_,hTime⟩ := visit_correct A x hx v hv
  obtain ⟨hC,_,hReadyC,_,hTimeC⟩ :=
    visit_correct C _ (compat _ _ hExit) w hw
  exact ⟨hA,hC,hReady,hReadyC,by omega⟩

/-- Two runs can agree on everything observable at first exit and differ
on next readiness. A first-exit checker alone cannot distinguish them. -/
theorem first_exit_not_readiness :
    ∃ a b : Visit Unit Bool Bool Bool,
      a.out = b.out ∧ a.bit = b.bit ∧ a.exitState = b.exitState ∧
      a.exitTime = b.exitTime ∧ a.readyState ≠ b.readyState := by
  exact ⟨⟨true,true,(),true,1,2⟩, ⟨true,true,(),false,1,2⟩,
    rfl,rfl,rfl,rfl,by decide⟩

#print axioms first_exit_not_readiness
#print axioms no_fault
#print axioms completes
#print axioms visit_correct
#print axioms serial_exists
#print axioms serial_sound

/-- A handoff is itself a potentially failing or nonterminating operation.
Elapsed time is measured from the beginning of the preceding visit, not
from first exit. An implementation must enumerate all maximal handoffs. -/
inductive HandoffOutcome (Input : Type)
  | arrived (input : Input) (elapsed : Nat)
  | fault
  | diverges

/-- A serial reuse certificate for one component (possibly composite).
The actual handoff relation includes idling, transport, and re-entry.
The concrete carry and mate predicates must describe persistence and
physical transfer, not just agreement on an abstract bit. They are
obligations for an implementation, not derived physical laws here. -/
structure Reuse {X E R P B : Type} (C : Contract X E R P B) where
  route : P → P
  carry : R → X → Prop
  mate : P → E → X → Prop
  travelBound : Nat
  handoff : Visit E R P B → HandoffOutcome X → Prop
  existsHandoff : ∀ x, C.admit x → ∀ v, Complete C x v →
    ∃ h, handoff v h
  correct : ∀ x, C.admit x → ∀ v, Complete C x v →
    ∀ h, handoff v h → ∃ y elapsed,
      h = .arrived y elapsed ∧ C.admit y ∧
      C.retained y = v.bit ∧ C.inlet y = route v.out ∧
      carry v.readyState y ∧ mate v.out v.exitState y ∧
      v.readyTime ≤ elapsed ∧ elapsed ≤ v.readyTime + travelBound

theorem handoff_correct {X E R P B : Type} {C : Contract X E R P B}
    (H : Reuse C) (x : X) (hx : C.admit x)
    (v : Visit E R P B) (hv : Complete C x v)
    (y : X) (elapsed : Nat) (h : H.handoff v (.arrived y elapsed)) :
    C.admit y ∧ C.retained y = v.bit ∧ C.inlet y = H.route v.out ∧
    H.carry v.readyState y ∧ H.mate v.out v.exitState y ∧
    v.readyTime ≤ elapsed ∧ elapsed ≤ v.readyTime + H.travelBound := by
  obtain ⟨z,t,he,rest⟩ := H.correct x hx v hv _ h
  cases he
  exact rest

theorem handoff_no_fault {X E R P B : Type} {C : Contract X E R P B}
    (H : Reuse C) (x : X) (hx : C.admit x)
    (v : Visit E R P B) (hv : Complete C x v) :
    ¬ H.handoff v .fault ∧ ¬ H.handoff v .diverges := by
  constructor
  · intro h
    obtain ⟨y,t,he,_⟩ := H.correct x hx v hv _ h
    cases he
  · intro h
    obtain ⟨y,t,he,_⟩ := H.correct x hx v hv _ h
    cases he

/-- A run records each actual visit and handoff, including repeated
visits to the same retained state owner. It does not supply a reset;
persistence is an explicit obligation of the actual handoff. -/
inductive ReuseRun {X E R P B : Type} {C : Contract X E R P B}
    (H : Reuse C) : X → List (B × P) → X → Nat → Prop
  | empty (x) : ReuseRun H x [] x 0
  | next {x y z v elapsed tail total} :
    Complete C x v → H.handoff v (.arrived y elapsed) →
    ReuseRun H y tail z total →
    ReuseRun H x ((v.bit,v.out) :: tail) z (elapsed + total)

/-- Logical recurrence: transition produces the bit and output port,
then wiring chooses the next inlet. No mechanical state appears here. -/
inductive IdealRun {P B : Type} (step : B → P → B × P)
    (route : P → P) : B × P → List (B × P) → B × P → Prop
  | empty (s) : IdealRun step route s [] s
  | next {b p b' o tail endState} :
    step b p = (b',o) →
    IdealRun step route (b',route o) tail endState →
    IdealRun step route (b,p) ((b',o) :: tail) endState

theorem reuse_exists {X E R P B : Type} {C : Contract X E R P B}
    (H : Reuse C) (n : Nat) (x : X) (hx : C.admit x) :
    ∃ log y elapsed, log.length = n ∧ ReuseRun H x log y elapsed := by
  induction n generalizing x with
  | zero => exact ⟨[],x,0,rfl,.empty x⟩
  | succ n ih =>
    obtain ⟨v,hv⟩ := completes C x hx
    obtain ⟨h,hh⟩ := H.existsHandoff x hx v hv
    obtain ⟨y,t,he,hy,_⟩ := H.correct x hx v hv h hh
    subst h
    obtain ⟨log,z,elapsed,hl,hr⟩ := ih y hy
    refine ⟨(v.bit,v.out)::log,z,t+elapsed,?_,.next hv hh hr⟩
    simp [hl]

theorem reuse_sound {X E R P B : Type} {C : Contract X E R P B}
    (H : Reuse C) {x log y elapsed}
    (run : ReuseRun H x log y elapsed) (hx : C.admit x) :
    C.admit y ∧
    IdealRun C.transition H.route (C.retained x,C.inlet x) log
      (C.retained y,C.inlet y) ∧
    elapsed ≤ log.length * (C.deadline + H.travelBound) := by
  induction run with
  | empty x => exact ⟨hx,.empty _,by simp⟩
  | @next x y z v t tail total hv hh hr ih =>
    obtain ⟨hs,_,_,_,ht⟩ := visit_correct C x hx v hv
    obtain ⟨hy,hb,hp,_,_,_,he⟩ := handoff_correct H x hx v hv y t hh
    obtain ⟨hz,hi,hbound⟩ := ih hy
    rw [hb,hp] at hi
    refine ⟨hz,.next hs.symm hi,?_⟩
    simp only [List.length_cons,Nat.add_mul,Nat.one_mul]
    omega

/-- An existentially compatible handoff is not a universal guarantee:
one result is admitted and another, equally possible, is not. -/
theorem existential_handoff_insufficient :
    ∃ (possible admit : Bool → Prop),
      (∃ x, possible x ∧ admit x) ∧
      (∃ x, possible x ∧ ¬ admit x) := by
  exact ⟨fun _ => True,fun b => b = true,
    ⟨true,True.intro,rfl⟩,⟨false,True.intro,by decide⟩⟩


/-- Two admitted schedules for the same initial abstract state and the
same number of completed visits have identical projected histories. -/
theorem ideal_unique {P B : Type} {step : B → P → B × P} {route : P → P}
    {start log₁ log₂ end₁ end₂}
    (a : IdealRun step route start log₁ end₁)
    (b : IdealRun step route start log₂ end₂)
    (hlen : log₁.length = log₂.length) :
    log₁ = log₂ ∧ end₁ = end₂ := by
  induction a generalizing log₂ end₂ with
  | empty s =>
    cases b with
    | empty => exact ⟨rfl,rfl⟩
    | next _ _ => simp at hlen
  | @next bit port bit' out tail endState hs hr ih =>
    cases b with
    | empty => simp at hlen
    | @next bit₂ port₂ bit₂' out₂ tail₂ end₂ hs₂ hr₂ =>
      have eqpair := hs.symm.trans hs₂
      cases eqpair
      have nl : tail.length = tail₂.length := by simpa using Nat.succ.inj hlen
      obtain ⟨hl,he⟩ := ih hr₂ nl
      exact ⟨by rw [hl],he⟩

theorem reuse_deterministic {X E R P B : Type} {C : Contract X E R P B}
    (H : Reuse C) {x y z log₁ log₂ t u}
    (a : ReuseRun H x log₁ y t) (b : ReuseRun H x log₂ z u)
    (hx : C.admit x) (hlen : log₁.length = log₂.length) :
    log₁ = log₂ ∧ (C.retained y,C.inlet y) = (C.retained z,C.inlet z) :=
  ideal_unique (reuse_sound H a hx).2.1 (reuse_sound H b hx).2.1 hlen

theorem reuse_append {X E R P B : Type} {C : Contract X E R P B}
    (H : Reuse C) {x y z a b t u}
    (first : ReuseRun H x a y t) (second : ReuseRun H y b z u) :
    ReuseRun H x (a ++ b) z (t + u) := by
  induction first with
  | empty x => simpa using second
  | @next x y mid v elapsed tail total hv hh hr ih =>
    simpa only [List.cons_append,Nat.add_assoc] using ReuseRun.next hv hh (ih second)

/-- Every admitted finite prefix can be extended without resetting, so
the existence theorem does not select one lucky initial execution. -/
theorem reuse_extend {X E R P B : Type} {C : Contract X E R P B}
    (H : Reuse C) {x y log elapsed} (run : ReuseRun H x log y elapsed)
    (hx : C.admit x) (n : Nat) :
    ∃ tail z t, tail.length = n ∧
      ReuseRun H x (log ++ tail) z (elapsed+t) := by
  obtain ⟨tail,z,t,hl,hr⟩ := reuse_exists H n y (reuse_sound H run hx).1
  exact ⟨tail,z,t,hl,reuse_append H run hr⟩


/-! Tiny exact counter-test fixture: a pose bit toggles, both branch
outlets feed the same inlet, and the handoff may take two or three
ticks. This is a logical fixture, not a model of the real rocker. -/
def toggleVisit (x : Bool × Bool) : Visit Unit Bool Bool Bool :=
  ⟨!x.1,!x.1,(),!x.1,1,2⟩

def toggleContract : Contract (Bool × Bool) Unit Bool Bool Bool where
  admit x := x.2 = false
  inlet := Prod.snd
  retained := Prod.fst
  transition b _ := (!b,!b)
  outgoing _ _ := True
  ready b r := b = r
  deadline := 2
  behavior x y := y = .done (toggleVisit x)
  inhabited := ⟨(false,false),rfl⟩
  existsOutcome x _ := ⟨.done (toggleVisit x),rfl⟩
  correct x _ y hy := by
    subst y
    exact ⟨toggleVisit x,rfl,rfl,True.intro,rfl,by simp [toggleVisit],by simp [toggleVisit]⟩

def toggleReuse : Reuse toggleContract where
  route _ := false
  carry r x := r = x.1
  mate _ _ x := x.2 = false
  travelBound := 1
  handoff v h := h = .arrived (v.readyState,false) 2 ∨
    h = .arrived (v.readyState,false) 3
  existsHandoff _ _ v _ := ⟨.arrived (v.readyState,false) 2,Or.inl rfl⟩
  correct x _ v hv h hh := by
    change Outcome.done v = .done (toggleVisit x) at hv
    have eq : v = toggleVisit x := Outcome.done.inj hv
    subst v
    rcases hh with h₂|h₃
    · exact ⟨(_,false),2,h₂,rfl,rfl,rfl,rfl,rfl,by simp [toggleVisit],by simp [toggleVisit]⟩
    · exact ⟨(_,false),3,h₃,rfl,rfl,rfl,rfl,rfl,by simp [toggleVisit],by simp [toggleVisit]⟩

theorem two_reuses_different_timing :
    ReuseRun toggleReuse (false,false) [(true,true),(false,false)] (false,false) 4 ∧
    ReuseRun toggleReuse (false,false) [(true,true),(false,false)] (false,false) 6 := by
  constructor
  · exact ReuseRun.next (H := toggleReuse) (v := toggleVisit (false,false)) (by rfl) (by exact Or.inl rfl)
      (ReuseRun.next (H := toggleReuse) (v := toggleVisit (true,false)) (by rfl) (by exact Or.inl rfl) (.empty _))
  · exact ReuseRun.next (H := toggleReuse) (v := toggleVisit (false,false)) (by rfl) (by exact Or.inr rfl)
      (ReuseRun.next (H := toggleReuse) (v := toggleVisit (true,false)) (by rfl) (by exact Or.inr rfl) (.empty _))

theorem early_return_rejected :
    ¬ toggleReuse.handoff (toggleVisit (false,false)) (.arrived (true,false) 1) := by
  simp [toggleReuse,toggleVisit]

theorem stale_bit_rejected :
    ¬ toggleReuse.handoff (toggleVisit (false,false)) (.arrived (false,false) 2) := by
  simp [toggleReuse,toggleVisit]

#print axioms two_reuses_different_timing
#print axioms early_return_rejected
#print axioms stale_bit_rejected

#print axioms ideal_unique
#print axioms reuse_deterministic
#print axioms reuse_append
#print axioms reuse_extend

#print axioms handoff_correct
#print axioms handoff_no_fault
#print axioms reuse_exists
#print axioms reuse_sound
#print axioms existential_handoff_insufficient

end UMC.Mechanics
