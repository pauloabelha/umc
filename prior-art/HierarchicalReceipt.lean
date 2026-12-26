import Certificate

/-!
# Ordered traversal receipts for the finite executable switch-table model

A receipt is untrusted event data, not a macro transition. Grouping may
summarize consecutive events but never replace their local execution.
The exact component hierarchy and containment/first-exit obligations
for named subcomponents are separate from this initial grouping theorem.
-/
namespace PriorArt.HierarchicalReceipt
open Common Certificate

structure Event where
  site : Nat
  inlet : Nat
  old : Nat
  outlet : Nat
  new : Nat
  next : Position
  deriving DecidableEq, Repr

/-- Expose the actual local crossing used by Certificate.advance. -/
def eventStep (c : Circuit) : Config → Option (Event × Config)
  | ⟨.exit _, _⟩ => none
  | ⟨.inlet i p, s⟩ => do
    let site ← c.sites[i]?
    let old ← s[i]?
    let r ← site.component.rows.find? (fun r => r.inlet == p && r.old == old)
    let next ← site.wires[r.outlet]?
    return (⟨i,p,old,r.outlet,r.new,next⟩,⟨next,s.set i r.new⟩)

theorem eventStep_project (c : Circuit) (s : Config) :
    (eventStep c s).map Prod.snd = advance c s := by
  rcases s with ⟨p,s⟩
  cases p with
  | exit p => rfl
  | inlet i p =>
    simp only [eventStep, advance]
    cases h : c.sites[i]? <;> simp [Option.bind]
    rename_i site
    cases h₂ : s[i]? <;> simp
    rename_i old
    cases h₃ : site.component.rows.find? (fun r => r.inlet == p && r.old == old) <;>
      simp
    rename_i r
    cases h₄ : site.wires[r.outlet]? <;> simp

def checkEvent (c : Circuit) (e : Event) (s : Config) : Option Config := do
  let (actual,t) ← eventStep c s
  if actual = e then some t else none

theorem checkEvent_sound {c : Circuit} {e : Event} {s t : Config}
    (h : checkEvent c e s = some t) :
    eventStep c s = some (e,t) ∧ advance c s = some t := by
  unfold checkEvent at h
  cases z : eventStep c s with
  | none => simp [z] at h
  | some pair =>
    rcases pair with ⟨a,u⟩
    simp [z] at h
    obtain ⟨rfl,rfl⟩ := h
    exact ⟨rfl, by rw [← eventStep_project c s,z]; rfl⟩

/-- A nonempty ordered trace tree. `seq` is chronological grouping, not a
    claim that the constituent leaves are distinct or on disjoint paths. -/
inductive Receipt where
  | leaf (event : Event)
  | seq (first second : Receipt)
  deriving Repr

def expand : Receipt → List Event
  | .leaf e => [e]
  | .seq l r => expand l ++ expand r

def replay (c : Circuit) : List Event → Config → Option Config
  | [], s => some s
  | e::es, s => (checkEvent c e s).bind (replay c es)

def checkReceipt (c : Circuit) : Receipt → Config → Option Config
  | .leaf e, s => checkEvent c e s
  | .seq l r, s => (checkReceipt c l s).bind (checkReceipt c r)

theorem replay_append (c : Circuit) (l r : List Event) (s : Config) :
    replay c (l ++ r) s = (replay c l s).bind (replay c r) := by
  induction l generalizing s with
  | nil => rfl
  | cons e es ih =>
    simp only [List.cons_append, replay]
    cases h : checkEvent c e s <;> simp [ih]

/-- Hierarchical checking and literal chronological replay are identical. -/
theorem expand_exact (c : Circuit) (r : Receipt) (s : Config) :
    checkReceipt c r s = replay c (expand r) s := by
  induction r generalizing s with
  | leaf e => simp [checkReceipt, expand, replay]
  | seq l r il ir =>
    rw [checkReceipt,expand,replay_append,il]
    cases h : replay c (expand l) s <;> simp [ir]

theorem replay_sound {c : Circuit} {es : List Event} {s f : Config}
    (h : replay c es s = some f) : run (advance c) es.length s = some f := by
  induction es generalizing s with
  | nil => simpa [replay,run] using h
  | cons e es ih =>
    simp only [replay] at h
    cases z : checkEvent c e s with
    | none => simp [z] at h
    | some t =>
      have a := (checkEvent_sound z).2
      have tail := ih (by simpa [z] using h)
      simp [run,a,tail]

/-- A submitted first-exit receipt must pass the existing independent
    finite certificate contract as well as checking every claimed event. -/
def checkFirst (c : Circuit) (r : Receipt) (s f : Config) : Bool :=
  check c ⟨s,f,(expand r).length⟩ &&
  decide (checkReceipt c r s = some f)

theorem first_sound {c : Circuit} {r : Receipt} {s f : Config}
    (h : checkFirst c r s f = true) :
    FirstExit (advance c) (fun s => ready s = true) s f (expand r).length ∧
    replay c (expand r) s = some f := by
  simp only [checkFirst,Bool.and_eq_true,decide_eq_true_eq] at h
  exact ⟨check_sound h.1,(expand_exact c r s).symm.trans h.2⟩

/-- The explicit set of leaf IDs owned by a composite. It must eventually
    be obtained from a checked elaboration of its instance tree. -/
def inside (scope : List Nat) (s : Config) : Bool :=
  match s.pos with
  | .inlet i _ => scope.contains i
  | .exit _ => false

/-- Recover a first exit of an internal scope, not necessarily a global
    terminal. An attempted second visit after leaving the scope is rejected. -/
def scopedReplay (c : Circuit) (scope : List Nat) : List Event → Config → Option Config
  | [], s => if inside scope s then none else some s
  | e::es, s => if inside scope s
      then (checkEvent c e s).bind (scopedReplay c scope es) else none

theorem scoped_replay_result {c : Circuit} {scope : List Nat} {es : List Event}
    {s f : Config} (h : scopedReplay c scope es s = some f) :
    replay c es s = some f ∧ inside scope f = false := by
  induction es generalizing s with
  | nil =>
    simp only [scopedReplay] at h
    cases q : inside scope s <;> simp [q] at h
    subst f
    exact ⟨rfl,q⟩
  | cons e es ih =>
    simp only [scopedReplay] at h
    cases q : inside scope s
    · simp [q] at h
    · simp only [q,if_true] at h
      cases z : checkEvent c e s with
      | none => simp [z] at h
      | some t =>
        have tail := ih (by simpa [z] using h)
        exact ⟨by simp [replay,z,tail.1],tail.2⟩

theorem scoped_prefix {c : Circuit} {scope : List Nat} {es : List Event}
    {s f : Config} (h : scopedReplay c scope es s = some f)
    {i : Nat} (lt : i < es.length) :
    ∃ t, run (advance c) i s = some t ∧ inside scope t = true := by
  induction es generalizing s i with
  | nil => simp at lt
  | cons e es ih =>
    simp only [scopedReplay] at h
    cases q : inside scope s
    · simp [q] at h
    · simp only [q,if_true] at h
      cases i with
      | zero => exact ⟨s,rfl,q⟩
      | succ i =>
        cases z : checkEvent c e s with
        | none => simp [z] at h
        | some t =>
          obtain ⟨u,path,hin⟩ := ih (by simpa [z] using h) (by simpa using lt)
          exact ⟨u,by simp [run,(checkEvent_sound z).2,path],hin⟩

theorem expand_positive (r : Receipt) : 0 < (expand r).length := by
  induction r with
  | leaf e => simp [expand]
  | seq l r il ir => simp [expand]; omega

/-- A scoped accepted receipt is an actual traversal until the first exit
    of the supplied leaf set. It also carries the exact checked event list
    and has positive length by construction. -/
theorem scoped_first {c : Circuit} {scope : List Nat} {r : Receipt} {s f : Config}
    (h : scopedReplay c scope (expand r) s = some f) :
    FirstExit (advance c) (fun z => inside scope z = false)
      s f (expand r).length ∧ checkReceipt c r s = some f := by
  have result := scoped_replay_result h
  have positive := expand_positive r
  refine ⟨⟨positive,replay_sound result.1,result.2,?_⟩,?_⟩
  · intro i _ lt
    obtain ⟨t,path,inside⟩ := scoped_prefix h lt
    exact ⟨t,path,by simp [inside]⟩
  · rw [expand_exact]; exact result.1

/-! A feedback example: the same leaf is revisited, with changed state.
    The supplied scope can end at the other leaf's inlet. -/
def exampleCircuit : Circuit where
  exitCount := 1
  sites :=
    [⟨⟨1,2,2,[⟨0,0,0,1⟩,⟨0,1,1,0⟩]⟩,[.inlet 1 0,.exit 0]⟩,
     ⟨⟨1,1,2,[⟨0,0,0,1⟩,⟨0,1,0,0⟩]⟩,[.inlet 0 0]⟩]
def exStart : Config := ⟨.inlet 0 0,[0,0]⟩
def exFinish : Config := ⟨.exit 0,[0,1]⟩
def e0 : Event := ⟨0,0,0,0,1,.inlet 1 0⟩
def e1 : Event := ⟨1,0,0,0,1,.inlet 0 0⟩
def e2 : Event := ⟨0,0,1,1,0,.exit 0⟩
def exReceipt : Receipt := .seq (.leaf e0) (.seq (.leaf e1) (.leaf e2))

example : checkFirst exampleCircuit exReceipt exStart exFinish = true := by decide
example : scopedReplay exampleCircuit [0,1] (expand exReceipt) exStart = some exFinish := by decide
example : scopedReplay exampleCircuit [0] [e0] exStart = some ⟨.inlet 1 0,[1,0]⟩ := by decide
example : scopedReplay exampleCircuit [0] (expand exReceipt) exStart = none := by decide
example : checkReceipt exampleCircuit (.seq (.leaf e0) (.leaf e2)) exStart = none := by decide
example : checkReceipt exampleCircuit (.leaf {e0 with old := 1}) exStart = none := by decide
example : checkReceipt exampleCircuit (.leaf {e0 with outlet := 1}) exStart = none := by decide
example : checkReceipt exampleCircuit (.leaf {e0 with next := .exit 0}) exStart = none := by decide
example : checkFirst exampleCircuit (.seq exReceipt (.leaf e0)) exStart exFinish = false := by decide

#print axioms scoped_replay_result
#print axioms scoped_prefix
#print axioms scoped_first
#print axioms eventStep_project
#print axioms checkEvent_sound
#print axioms expand_exact
#print axioms replay_sound
#print axioms first_sound
end PriorArt.HierarchicalReceipt
