import Observable
import SimulationEncoding

/-!
# Compatibility with Wolfram Institute's UniversalityDB

The imported modules are pinned and unmodified (see vendor/UniversalityDB).
This bridge intentionally forgets some UMC-specific information. Their
ComputationalMachine has one partial step; a stop is any absence of a
successor. Our native model retains typed halt, capacity and supply
outcomes, and the Observable theorem rules out false output independently.

We do not claim that every relation admits a computable canonical encoder
or a decoder: the witnesses are explicit assumptions of this adapter.
-/
namespace PriorArt.Interop
open Common

def machine (step : Step A) : ComputationalMachine :=
  ⟨A,step⟩

theorem iteration_eq (step : Step A) (k : Nat) (a : A) :
    (machine step).iterationStep k a = run step k a := by
  induction k generalizing a with
  | zero => rfl
  | succ k ih =>
    cases h : step a with
    | none => simp [machine,ComputationalMachine.iterationStep,run,h]
    | some b => simpa [machine,ComputationalMachine.iterationStep,run,h] using ih b

/-- An actual UniversalityDB simulation encoding, derived from a
    proof-checked native relation. The decoder must recover every related
    source configuration; this does not follow merely from observation. -/
def toSimulationEncoding (r : Observable.Refinement A B O)
    (encode : A → B) (decode : B → Option A)
    (encoded : ∀ a, r.related a (encode a))
    (decoded : ∀ a b, r.related a b → decode b = some a) :
    ComputationalMachine.SimulationEncoding (machine r.target) (machine r.source) where
  encode := encode
  decode := decode
  commutes := by
    intro a a' h
    obtain ⟨k,b,_,first,rel⟩ := r.simulate.localStep a a' (encode a) h (encoded a)
    exact ⟨k,b,(iteration_eq _ _ _).trans first.result,decoded a' b rel⟩
  halting := by
    intro a h
    refine ⟨1,?_⟩
    rw [iteration_eq]
    simp [run,r.stops a (encode a) (encoded a) h]

/-- When ready states are canonical, export the stronger *exact endpoint*
    simulation object directly. Relational Bickford rotations do not
    automatically satisfy the canonicality law. -/
def toSimulation (r : Observable.Refinement A B O)
    (encode : A → B) (encoded : ∀ a, r.related a (encode a))
    (canonical : ∀ a b, r.related a b → b = encode a) :
    ComputationalMachine.Simulation (machine r.target) (machine r.source) where
  encode := encode
  commutes := by
    intro a a' h
    obtain ⟨k,b,_,first,rel⟩ := r.simulate.localStep a a' (encode a) h (encoded a)
    have e := canonical a' b rel
    exact ⟨k,(iteration_eq _ _ _).trans (e ▸ first.result)⟩
  halting := by
    intro a h
    refine ⟨1,?_⟩
    rw [iteration_eq]
    simp [run,r.stops a (encode a) (encoded a) h]

/-- Keep the richer theorem: export does not change the native guarantee. -/
theorem retained_observation (r : Observable.Refinement A B O)
    (a : A) (b : B) (o : O) (rel : r.related a b) :
    (∃ k a', run r.source k a = some a' ∧ r.observe a' = some o) ↔
    (∃ n b', run r.target n b = some b' ∧ r.readout b' = some o) :=
  Observable.observation_iff r a b o rel

#print axioms iteration_eq
#print axioms toSimulationEncoding
#print axioms toSimulation
#print axioms retained_observation
end PriorArt.Interop
