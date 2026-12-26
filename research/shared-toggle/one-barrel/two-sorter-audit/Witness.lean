import SorterNecessity

/-!
Eight concrete violations of repeatable boundary correctness in the
two-sorter downstream-decoder screen. The paths are checked against
SorterNecessity.Step, not an independent macro transition. No theorem
about all 11^8 circuits is claimed by this finite witness file.
-/
namespace MarbleRoom.TwoSorterWitness
open MarbleRoom.SorterNecessity

inductive Contact where
  | tip | control | helper
  deriving DecidableEq, Repr

def active : Place → Bool
  | .out _ => false
  | _ => true

theorem active_live {p : Place} (h : active p = true) : live p := by
  cases p <;> simp [active, live] at h ⊢

/-- A scheduled local contact, with terminal collection and waiting respected. -/
def tick (n : Network) (s : Room) : Contact → Option Room
  | .tip =>
      if s.control = .barrel ∧ s.helper = .barrel then
        some ⟨n.discharge,n.discharge,s.bits⟩
      else none
  | .control =>
      if active s.helper then
        match s.control with
        | .lever i => some ⟨n.leverOut i (s.bits i),s.helper,flip s.bits i⟩
        | .sorter i => some ⟨n.sorterOut i false,s.helper,s.bits⟩
        | _ => none
      else none
  | .helper =>
      if active s.control then
        match s.helper with
        | .lever i => some ⟨s.control,n.leverOut i (s.bits i),flip s.bits i⟩
        | .sorter i => some ⟨s.control,n.sorterOut i true,s.bits⟩
        | _ => none
      else none

theorem tick_sound {n : Network} {s t : Room} {a : Contact}
    (h : tick n s a = some t) : Step n s t := by
  obtain ⟨c,hp,bits⟩ := s
  cases a with
  | tip =>
    simp only [tick] at h
    split at h
    · rename_i hh
      obtain ⟨rfl,rfl⟩ := hh
      cases Option.some.inj h
      exact .blind (.tip bits)
    · contradiction
  | control =>
    simp only [tick] at h
    split at h
    · rename_i ha
      cases c with
      | barrel => contradiction
      | lever i =>
        simp only [Option.some.injEq] at h
        subst t
        exact .blind (.control i hp bits (active_live ha))
      | sorter i =>
        simp only [Option.some.injEq] at h
        subst t
        exact .sortControl i hp bits (active_live ha)
      | out j => contradiction
    · contradiction
  | helper =>
    simp only [tick] at h
    split at h
    · rename_i ha
      cases hp with
      | barrel => contradiction
      | lever i =>
        simp only [Option.some.injEq] at h
        subst t
        exact .blind (.helper c i bits (active_live ha))
      | sorter i =>
        simp only [Option.some.injEq] at h
        subst t
        exact .sortHelper c i bits (active_live ha)
      | out j => contradiction
    · contradiction

theorem reach_trans {α : Type} {r : α → α → Prop} {a b c : α}
    (p : Reach r a b) (q : Reach r b c) : Reach r a c := by
  induction q with
  | refl => exact p
  | next _ step ih => exact .next ih step

def run (n : Network) : Room → List Contact → Option Room
  | s, [] => some s
  | s, a::as => (tick n s a).bind (fun t => run n t as)

theorem run_sound {n : Network} {s t : Room} {as : List Contact}
    (h : run n s as = some t) : Reach (Step n) s t := by
  induction as generalizing s with
  | nil =>
    simp [run] at h
    subst t
    exact .refl
  | cons a as ih =>
    simp only [run] at h
    cases e : tick n s a with
    | none => rw [e] at h; contradiction
    | some u =>
      rw [e] at h
      exact reach_trans (.next .refl (tick_sound e)) (ih h)


/-- Same site numbering as PROTOCOL: B=0,X=1,C=2,H=3,D=4,Y=5,P=6,Q=7,
terminals 8,9,10. The lever IDs are D=0,C=1,H=2,P=3,Q=4. -/
def place : Nat → Place
  | 0 => .barrel
  | 1 => .sorter 0
  | 2 => .lever 1
  | 3 => .lever 2
  | 4 => .lever 0
  | 5 => .sorter 1
  | 6 => .lever 3
  | 7 => .lever 4
  | n+8 => .out n

def wiring (d0 d1 y0 y1 p0 p1 q0 q1 : Nat) : Network where
  discharge := .sorter 0
  leverOut := fun i bit => place (match i with
    | 0 => if bit then d1 else d0
    | 1 => if bit then 10 else 0
    | 2 => if bit then 0 else 4
    | 3 => if bit then p1 else p0
    | _ => if bit then q1 else q0)
  sorterOut := fun i helper => place (
    if i = 0 then (if helper then 3 else 2) else (if helper then y1 else y0))

def fresh (through : Bool) : Room :=
  ⟨if through then .barrel else .lever 0,.barrel, fun _ => false⟩

/-- Explicit subsequent call: only the travelling control is put at its inlet.
Helper and every retained bit are identical to the previous boundary. -/
def nextCall (through : Bool) (s : Room) : Room :=
  ⟨if through then .barrel else .lever 0,s.helper,s.bits⟩

def controlFirst : List Contact :=
  [.tip,.control,.control,.helper,.helper,.helper,.helper,.helper,
   .tip,.control,.helper,.helper,.control]

def helperEscape : List Contact := [.tip,.helper,.helper,.helper,.helper]

/-- A completed first call from zero followed by a bad second call, witnessed
in the actual primitive relation. Every earlier step has both tokens live. -/
def ReuseFailure (n : Network) : Prop :=
  ∃ (first : Bool) (s t : Room),
    Reach (Step n) (fresh first) s ∧
    s.control = (if first then .out 2 else .out 0) ∧
    s.helper = .barrel ∧ s.bits 0 = true ∧
    Reach (Step n) (nextCall (!first) s) t ∧
    (if first then t.control = .out 0 else t.helper = .out 1)

/-- Turn two executable concrete histories into a relational fault, using
run_sound. The Boolean validation is kernel computation over actual contacts. -/
def checkFailure (n : Network) (first : Bool) (a b : List Contact) : Bool :=
  match run n (fresh first) a with
  | none => false
  | some s =>
    if s.control = (if first then .out 2 else .out 0) ∧
       s.helper = .barrel ∧ s.bits 0 = true then
      match run n (nextCall (!first) s) b with
      | none => false
      | some t => if first then decide (t.control = .out 0) else decide (t.helper = .out 1)
    else false

theorem checkFailure_sound {n : Network} {first : Bool} {a b : List Contact}
    (h : checkFailure n first a b = true) : ReuseFailure n := by
  cases e : run n (fresh first) a with
  | none => simp [checkFailure,e] at h
  | some s =>
    simp only [checkFailure,e] at h
    by_cases hs : s.control = (if first then .out 2 else .out 0) ∧
         s.helper = .barrel ∧ s.bits 0 = true
    · rw [if_pos hs] at h
      cases e' : run n (nextCall (!first) s) b with
      | none => simp [e'] at h
      | some t =>
        rw [e'] at h
        refine ⟨first,s,t,run_sound e,hs.1,hs.2.1,hs.2.2,run_sound e',?_⟩
        cases first <;> simpa using h
    · simp [hs] at h

theorem case166307907 : ReuseFailure (wiring 7 5 6 0 7 9 5 8) :=
  checkFailure_sound (a := controlFirst) (b := List.replicate 4 .control)
    (first := true) (by rfl)
theorem case166307918 : ReuseFailure (wiring 7 6 6 0 7 9 5 8) :=
  checkFailure_sound (a := List.replicate 5 .control) (b := helperEscape)
    (first := false) (by rfl)
theorem case168050316 : ReuseFailure (wiring 5 6 7 0 5 9 6 8) :=
  checkFailure_sound (a := List.replicate 6 .control) (b := helperEscape)
    (first := false) (by rfl)
theorem case168050318 : ReuseFailure (wiring 7 6 7 0 5 9 6 8) :=
  checkFailure_sound (a := List.replicate 5 .control) (b := helperEscape)
    (first := false) (by rfl)
theorem case185634047 : ReuseFailure (wiring 5 7 6 0 7 8 5 9) :=
  checkFailure_sound (a := List.replicate 6 .control) (b := helperEscape)
    (first := false) (by rfl)
theorem case185634048 : ReuseFailure (wiring 6 7 6 0 7 8 5 9) :=
  checkFailure_sound (a := List.replicate 5 .control) (b := helperEscape)
    (first := false) (by rfl)
theorem case187376426 : ReuseFailure (wiring 6 5 7 0 5 8 6 9) :=
  checkFailure_sound (a := controlFirst) (b := List.replicate 4 .control)
    (first := true) (by rfl)
theorem case187376448 : ReuseFailure (wiring 6 7 7 0 5 8 6 9) :=
  checkFailure_sound (a := List.replicate 5 .control) (b := helperEscape)
    (first := false) (by rfl)

#print axioms tick_sound
#print axioms run_sound
#print axioms checkFailure_sound
#print axioms case166307907
#print axioms case166307918
#print axioms case168050316
#print axioms case168050318
#print axioms case185634047
#print axioms case185634048
#print axioms case187376426
#print axioms case187376448
end MarbleRoom.TwoSorterWitness
