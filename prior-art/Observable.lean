import Common

/-!
# Relational checkpoint refinement with explicit observations

Extracted after comparing the native proofs, rather than requiring every
mechanism to return to one canonical internal representation. Bickford
can return with the same cyclic ring in a different cursor representation;
Pitt may restore one-hot markers. The relation expresses this freedom.

A terminal observation is a typed source output (e.g. halt, capacity or
depletion). Only explicitly related checkpoints can produce it. A halted
source has no further target step. This theorem does not by itself prove
uniform memory extension or authenticate the primitive model.
-/
namespace PriorArt.Observable
open Common

structure Refinement (A B O : Type) where
  source : Step A
  target : Step B
  related : A → B → Prop
  ready : B → Prop
  bound : Nat
  simulate : Simulation source target related ready bound
  stops : ∀ a b, related a b → source a = none → target b = none
  observe : A → Option O
  readout : B → Option O
  readoutReady : ∀ b o, readout b = some o → ready b
  agrees : ∀ a b, related a b → readout b = observe a

variable (r : Refinement A B O)

theorem reflect_ready {a : A} {b f : B} {n : Nat}
    (rel : r.related a b) (path : run r.target n b = some f)
    (ready : r.ready f) :
    ∃ k a', run r.source k a = some a' ∧ r.related a' f := by
  induction n using Nat.strongRecOn generalizing a b with
  | ind n ih =>
    cases n with
    | zero =>
      have same : b = f := Option.some.inj path
      subst f
      exact ⟨0,a,rfl,rel⟩
    | succ n =>
      cases h : r.source a with
      | none =>
        have stop := r.stops a b rel h
        simp [run,stop] at path
      | some a' =>
        obtain ⟨k,b',_,first,rel'⟩ := r.simulate.localStep a a' b h rel
        have le : k ≤ n+1 := by
          by_cases e : k ≤ n+1
          · exact e
          · obtain ⟨t,p,nr⟩ := first.internal (n+1) (by omega) (by omega)
            rw [path] at p
            have same := Option.some.inj p
            exact (nr (same ▸ ready)).elim
        have eq : n+1 = k + (n+1-k) := by omega
        have tail := path
        conv at tail => lhs; rw [eq]
        rw [run_append,first.result] at tail
        have pos := first.positive
        obtain ⟨j,z,p,zrel⟩ := ih (n+1-k) (by omega) rel' tail
        exact ⟨j+1,z,by simp [run,h,p],zrel⟩

/-- Observable results of a related finite run coincide exactly.
    This excludes spurious successful output when a trial runs out of space
    or energy, provided the native observation encoder distinguishes them. -/
theorem observation_iff (a : A) (b : B) (o : O) (rel : r.related a b) :
    (∃ k a', run r.source k a = some a' ∧ r.observe a' = some o) ↔
    (∃ n b', run r.target n b = some b' ∧ r.readout b' = some o) := by
  constructor
  · rintro ⟨k,a',path,obs⟩
    obtain ⟨n,b',_,_,trace,match'⟩ := r.simulate.simulate path rel
    exact ⟨n,b',trace,(r.agrees a' b' match').trans obs⟩
  · rintro ⟨n,b',path,obs⟩
    obtain ⟨k,a',trace,match'⟩ := reflect_ready r rel path (r.readoutReady b' o obs)
    exact ⟨k,a',trace,(r.agrees a' b' match').symm.trans obs⟩

#print axioms reflect_ready
#print axioms observation_iff
end PriorArt.Observable
