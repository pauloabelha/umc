import Lean
import Common

/-!
# Proof-producing circuit certificates

A certificate is finite data, not a proposition asserted by a submitter.
The checked transition table is an ideal component specification; contact
mechanics and the truth of that specification require separate evidence.

The finite checker establishes a first-exit transaction. Repeated tape
extension and general universality still require parametric correctness
proofs, not a large but finite collection of test cases.
-/
namespace PriorArt.Certificate
open Lean Common

inductive Position where
  | inlet (site port : Nat)
  | exit (port : Nat)
  deriving DecidableEq, Repr, FromJson, ToJson, ToExpr

structure Row where
  inlet : Nat
  old : Nat
  outlet : Nat
  new : Nat
  deriving DecidableEq, Repr, FromJson, ToJson, ToExpr

structure Component where
  inputCount : Nat
  outputCount : Nat
  stateCount : Nat
  rows : List Row
  deriving DecidableEq, Repr, FromJson, ToJson, ToExpr

structure Site where
  component : Component
  wires : List Position
  deriving DecidableEq, Repr, FromJson, ToJson, ToExpr

structure Circuit where
  sites : List Site
  exitCount : Nat
  deriving DecidableEq, Repr, FromJson, ToJson, ToExpr

structure Config where
  pos : Position
  state : List Nat
  deriving DecidableEq, Repr, FromJson, ToJson, ToExpr

structure Claim where
  initial : Config
  expected : Config
  steps : Nat
  deriving DecidableEq, Repr, FromJson, ToJson, ToExpr

structure Document where
  circuit : Circuit
  claims : List Claim
  deriving FromJson, ToJson, ToExpr

def validPos (c : Circuit) : Position → Bool
  | .exit p => p < c.exitCount
  | .inlet i p => match c.sites[i]? with
    | none => false
    | some s => p < s.component.inputCount

def rowValid (k : Component) (r : Row) : Bool :=
  r.inlet < k.inputCount && r.old < k.stateCount &&
  r.outlet < k.outputCount && r.new < k.stateCount

def rowUnique (rows : List Row) : Bool :=
  match rows with
  | [] => true
  | r :: rs =>
    !(rs.any (fun s => s.inlet == r.inlet && s.old == r.old)) && rowUnique rs

def circuitValid (c : Circuit) : Bool :=
  c.sites.all fun s =>
    s.component.stateCount > 0 &&
    s.component.rows.all (rowValid s.component) &&
    rowUnique s.component.rows &&
    s.wires.length == s.component.outputCount &&
    s.wires.all (validPos c)

def validState (c : Circuit) (state : List Nat) : Bool :=
  state.length == c.sites.length &&
  (c.sites.zip state).all (fun (s,b) => b < s.component.stateCount)

def advance (c : Circuit) : Step Config
  | ⟨.exit _, _⟩ => none
  | ⟨.inlet i p, s⟩ => do
    let site ← c.sites[i]?
    let old ← s[i]?
    let r ← site.component.rows.find? (fun r => r.inlet == p && r.old == old)
    let next ← site.wires[r.outlet]?
    return ⟨next, s.set i r.new⟩

def ready (s : Config) : Bool :=
  match s.pos with | .exit _ => true | _ => false

/-- Check precisely n primitive transitions, rejecting any early exit,
    absent transition, or wrong final state. The whole trace is executed,
    not supplied as an oracle by the document. -/
def checkTrace (c : Circuit) (expected : Config) : Nat → Config → Bool
  | 0, s => decide (s = expected) && ready s
  | n+1, s => !ready s &&
    match advance c s with
    | none => false
    | some t => checkTrace c expected n t

def check (c : Circuit) (cl : Claim) : Bool :=
  circuitValid c && validPos c cl.initial.pos &&
  validState c cl.initial.state && validPos c cl.expected.pos &&
  validState c cl.expected.state && (cl.steps > 0) &&
  checkTrace c cl.expected cl.steps cl.initial

def checkDocument (d : Document) : Bool :=
  !d.claims.isEmpty && d.claims.all (check d.circuit)

theorem trace_result {c : Circuit} {f s : Config} {n : Nat}
    (h : checkTrace c f n s = true) :
    run (advance c) n s = some f ∧ ready f = true := by
  induction n generalizing s with
  | zero =>
    simp [checkTrace] at h
    obtain ⟨eq, r⟩ := h
    subst s
    exact ⟨rfl,r⟩
  | succ n ih =>
    simp only [checkTrace, Bool.and_eq_true, Bool.not_eq_true'] at h
    cases e : advance c s with
    | none => simp [e] at h
    | some t =>
      obtain ⟨path, r⟩ := ih (by simpa [e] using h.2)
      exact ⟨by simp [run,e,path],r⟩

theorem trace_interior {c : Circuit} {f s : Config} {n i : Nat}
    (h : checkTrace c f n s = true) (lt : i < n) :
    ∃ t, run (advance c) i s = some t ∧ ready t = false := by
  induction n generalizing s i with
  | zero => omega
  | succ n ih =>
    simp only [checkTrace, Bool.and_eq_true, Bool.not_eq_true'] at h
    cases i with
    | zero => exact ⟨s,rfl,h.1⟩
    | succ i =>
      cases e : advance c s with
      | none => simp [e] at h
      | some t =>
        obtain ⟨v, path, nr⟩ := ih (by simpa [e] using h.2) (by omega : i < n)
        exact ⟨v, by simp [run,e,path],nr⟩

/-- Soundness of every accepted finite certificate, verified in the kernel. -/
theorem check_sound {c : Circuit} {cl : Claim} (h : check c cl = true) :
    FirstExit (advance c) (fun s => ready s = true)
      cl.initial cl.expected cl.steps := by
  simp only [check, Bool.and_eq_true, decide_eq_true_eq] at h
  have positive := h.1.2
  obtain ⟨path, r⟩ := trace_result h.2
  refine ⟨positive,path,r,?_⟩
  intro i _ lt
  obtain ⟨s,e,nr⟩ := trace_interior h.2 lt
  exact ⟨s,e,by simp [nr]⟩

theorem document_sound (d : Document) (h : checkDocument d = true)
    (cl : Claim) (mem : cl ∈ d.claims) :
    FirstExit (advance d.circuit) (fun s => ready s = true)
      cl.initial cl.expected cl.steps := by
  simp only [checkDocument, Bool.and_eq_true, List.all_eq_true] at h
  exact check_sound (h.2 cl mem)

/-- Completeness for a specified finite number of primitive crossings.
    This is deliberately not a decision procedure for unbounded halting. -/
theorem trace_complete {c : Circuit} {f s : Config} {n : Nat}
    (path : run (advance c) n s = some f) (finish : ready f = true)
    (interior : ∀ i, i < n →
      ∃ t, run (advance c) i s = some t ∧ ready t = false) :
    checkTrace c f n s = true := by
  induction n generalizing s with
  | zero =>
    have e : s = f := Option.some.inj path
    subst s
    simp [checkTrace,finish]
  | succ n ih =>
    obtain ⟨u, same, ns⟩ := interior 0 (by omega)
    have e : s = u := Option.some.inj same
    subst u
    cases h : advance c s with
    | none => simp [run,h] at path
    | some t =>
      have rest : run (advance c) n t = some f := by simpa [run,h] using path
      have tail : ∀ i, i < n →
          ∃ v, run (advance c) i t = some v ∧ ready v = false := by
        intro i lt
        obtain ⟨v,p,nv⟩ := interior (i+1) (by omega)
        exact ⟨v,by simpa [run,h] using p,nv⟩
      simp [checkTrace,ns,h,ih rest tail]

theorem check_complete {c : Circuit} {cl : Claim}
    (cv : circuitValid c = true)
    (ip : validPos c cl.initial.pos = true)
    (is : validState c cl.initial.state = true)
    (op : validPos c cl.expected.pos = true)
    (os : validState c cl.expected.state = true)
    (start : ready cl.initial = false)
    (proof : FirstExit (advance c) (fun s => ready s = true)
      cl.initial cl.expected cl.steps) :
    check c cl = true := by
  have inside : ∀ i, i < cl.steps →
      ∃ t, run (advance c) i cl.initial = some t ∧ ready t = false := by
    intro i lt
    cases i with
    | zero => exact ⟨cl.initial,rfl,start⟩
    | succ j =>
      obtain ⟨t,h,nr⟩ := proof.internal (j+1) (by omega) lt
      exact ⟨t,h,by simpa using nr⟩
  have done := trace_complete proof.result proof.finishReady inside
  simp [check,cv,ip,is,op,os,proof.positive,done]

#print axioms check_complete
#print axioms check_sound
#print axioms document_sound
end PriorArt.Certificate
