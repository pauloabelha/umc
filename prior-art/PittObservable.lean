import PittRefinement
import Observable

/-!
# Pitt's observable checkpoint refinement

Unlike the native finite source, this wrapper supplies an explicit
halt-detection transition. This corresponds to the extra Q/compute pair
that reaches Pitt's STM interceptor after the source machine has no
further instruction. No additional source-side computation is performed.
-/
namespace PriorArt.PittObservable

open PriorArt.Common
open PriorArt.Pitt
open PriorArt.PittRefinement

/-- Only a source configuration with sufficient finite state rows and tape
    capacity for its entire execution belongs to this domain. The extra
    stopped phase is an observation event, not a TM instruction. -/
inductive SourcePhase (m : Machine) (rows cells : Nat) where
  | running (c : Domain m rows cells)
  | stopped (c : Domain m rows cells)

def source (m : Machine) (rows cells : Nat) : Step (SourcePhase m rows cells)
  | .running c =>
    some (match boundedSource m rows cells c with
      | some c' => .running c'
      | none => .stopped c)
  | .stopped _ => none

/-- The output includes the halt-column state identity as well as the
    decoded tape-head location and symbol memory. No output is inferred
    from exhausted supply, capacity, illegal left move or absent marker. -/
structure HaltOutput where
  state : Nat
  head : Nat
  tape : Nat → Bool

def output (c : Configuration) : HaltOutput :=
  ⟨c.state,c.head,c.tape⟩

def observe : SourcePhase m rows cells → Option HaltOutput
  | .running _ => none
  | .stopped c => some (output c.val)

/-- Unlike the safety-domain predicate used in the earlier schema adapter,
    this target observer is directly executable: it reads the stopped
    route identity, scans the retained h chain, and copies the S family.
    The computation itself never consults it. -/
def readout (cells : Nat) (t : Target) : Option HaltOutput :=
  match t.phase with
  | .stopped q => (scan t.board.h 0 cells).map fun h => ⟨q,h,t.board.symbols⟩
  | _ => none

def checkpoint : SourcePhase m rows cells → Target
  | .running c => start c.val
  | .stopped c => terminal rows c.val

/-- A relation need not require exact canonical internal states for all
    machine designs. Pitt's existing checkpoint proof happens to restore
    the canonical one-hot representation (and fixed destructive terminal
    state), so this concrete relation can use equality. -/
def related (a : SourcePhase m rows cells) (b : Target) : Prop :=
  b = checkpoint a

theorem related_ready (a : SourcePhase m rows cells) (b : Target)
    (rel : related a b) : ready b := by
  rw [rel]
  cases a <;> trivial

theorem readout_ready (cells : Nat) (b : Target) (o : HaltOutput)
    (h : readout cells b = some o) : ready b := by
  cases b with
  | mk phase board supply =>
    cases phase <;> simp [readout,ready] at h ⊢

theorem agree (a : SourcePhase m rows cells) (b : Target) (rel : related a b) :
    readout cells b = observe a := by
  rw [rel]
  cases a with
  | running c => rfl
  | stopped c =>
    have fit := (safe_now c).2.1
    simp [checkpoint,terminal,readout,observe,encode,output,scan_from_zero _ _ fit]

/-- Faults are never conflated with the typed successful halt output,
    independently of whether such a board is reachable on the safe domain. -/
theorem faults_unobserved (cells : Nat) (b : Board) (s : PriorArt.Cycle.Supply) :
    readout cells ⟨.capacity,b,s⟩ = none ∧
    readout cells ⟨.leftCrash,b,s⟩ = none ∧
    readout cells ⟨.exhausted,b,s⟩ = none ∧
    readout cells ⟨.invalid,b,s⟩ = none := ⟨rfl,rfl,rfl,rfl⟩

/-- Terminal observation does not introduce a further ball. -/
theorem stops (m : Machine) (rows cells : Nat) (a : SourcePhase m rows cells)
    (b : Target) (rel : related a b) (halted : source m rows cells a = none) :
    advance (compileTable m rows) rows cells b = none := by
  rw [rel]
  cases a with
  | running c =>
      simp [source] at halted
  | stopped c => rfl

/-- The wrapper uses the already-checked native positive first exits,
    not a source callback in the target executor. Running steps need five
    protocol crossings; the single detection phase needs four. -/
theorem localStep (m : Machine) (rows cells : Nat)
    (a a' : SourcePhase m rows cells) (b : Target)
    (step : source m rows cells a = some a') (rel : related a b) :
    ∃ k b', k ≤ 5 ∧ FirstExit (advance (compileTable m rows) rows cells) ready b b' k ∧
      related a' b' := by
  rw [rel]
  cases a with
  | stopped c => simp [source] at step
  | running c =>
    cases e : boundedSource m rows cells c with
    | none =>
      have eq : SourcePhase.stopped c = a' := by simpa [source,e] using step
      subst a'
      obtain ⟨k,hi,first⟩ := (safeRefinement m rows cells).halt c e
      exact ⟨k,terminal rows c.val,hi,first,rfl⟩
    | some c' =>
      have eq : SourcePhase.running c' = a' := by simpa [source,e] using step
      subst a'
      obtain ⟨k,hi,first⟩ := (safeRefinement m rows cells).transition c c' e
      exact ⟨k,start c'.val,hi,first,rfl⟩

/-- Relational observation schema instantiated *after* the native proof.
    The checkpoint supply is externalPower; the finite precharged supply
    theorem remains independently present in PittRefinement.lean. -/
def refinement (m : Machine) (rows cells : Nat) :
    PriorArt.Observable.Refinement (SourcePhase m rows cells) Target HaltOutput where
  source := source m rows cells
  target := advance (compileTable m rows) rows cells
  related := related
  ready := ready
  bound := 5
  simulate := ⟨related_ready,localStep m rows cells⟩
  stops := stops m rows cells
  observe := observe
  readout := readout cells
  readoutReady := readout_ready cells
  agrees := agree

/-- Matching *typed* source and target terminal observations in both
    directions, on the stated finite-safe unlimited-supply domain. -/
theorem observation_iff (m : Machine) (rows cells : Nat)
    (a : Domain m rows cells) (o : HaltOutput) :
    (∃ k a', run (source m rows cells) k (.running a) = some a' ∧ observe a' = some o) ↔
    (∃ n b', run (advance (compileTable m rows) rows cells) n (start a.val) = some b' ∧
      readout cells b' = some o) :=
  PriorArt.Observable.observation_iff (refinement m rows cells) (.running a) (start a.val) o rfl

#print axioms faults_unobserved
#print axioms localStep
#print axioms refinement
#print axioms observation_iff

end PriorArt.PittObservable
