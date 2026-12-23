import Common

/-!
# Reusable halt/output theorem

The fields below are proof obligations, not axioms or automatically
discharged claims. A source compiler must prove them from actual component
transactions, including every modeled terminal case. A finite tape's
capacity event is not a halt. An unbounded source still needs a separate
uniform memory-extension proof.
-/
namespace PriorArt.Schema
open Common

structure Refinement (A B : Type) where
  source : Step A
  target : Step B
  ready : B → Prop
  encode : A → B
  terminal : A → B
  readout : B → Option A
  bound : Nat
  initialReadout : ∀ a, readout (encode a) = none
  terminalReadout : ∀ a, readout (terminal a) = some a
  readoutReady : ∀ b a, readout b = some a → ready b
  readoutStops : ∀ b a, readout b = some a → target b = none
  transition : ∀ a a', source a = some a' →
    ∃ k, k ≤ bound ∧ FirstExit target ready (encode a) (encode a') k
  halt : ∀ a, source a = none →
    ∃ k, k ≤ bound ∧ FirstExit target ready (encode a) (terminal a) k

variable (r : Refinement A B)

def SourceHalts (a f : A) : Prop :=
  ∃ n, run r.source n a = some f ∧ r.source f = none

def TargetHalts (a f : A) : Prop :=
  ∃ n b, run r.target n (r.encode a) = some b ∧ r.readout b = some f

theorem simulate_prefix {a f : A} {n : Nat} (h : run r.source n a = some f) :
    ∃ k, n ≤ k ∧ k ≤ r.bound*n ∧
      run r.target k (r.encode a) = some (r.encode f) := by
  induction n generalizing a with
  | zero =>
    have eq : a = f := Option.some.inj h
    subst a
    exact ⟨0,by omega,by simp,rfl⟩
  | succ n ih =>
    cases e : r.source a with
    | none => simp [run,e] at h
    | some a' =>
      have tail : run r.source n a' = some f := by simpa [run,e] using h
      obtain ⟨k,hi,first⟩ := r.transition a a' e
      obtain ⟨l,lo,ub,rest⟩ := ih tail
      have pos := first.positive
      refine ⟨k+l,by omega,?_,?_⟩
      · rw [Nat.mul_succ]; omega
      · rw [run_append,first.result]; exact rest

theorem forward {a f : A} (h : SourceHalts r a f) : TargetHalts r a f := by
  obtain ⟨n,path,halted⟩ := h
  obtain ⟨k,_,_,first⟩ := simulate_prefix r path
  obtain ⟨l,_,last⟩ := r.halt f halted
  refine ⟨k+l,r.terminal f,?_,r.terminalReadout f⟩
  rw [run_append,first]
  exact last.result

/-- A genuine terminal observation cannot occur before a certified
    first exit. Factor any terminal path at that exit. -/
theorem factor {a : A} {f : B} {z : A} {n k : Nat} {b : B}
    (path : run r.target n (r.encode a) = some f)
    (obs : r.readout f = some z)
    (first : FirstExit r.target r.ready (r.encode a) b k) :
    k ≤ n ∧ run r.target (n-k) b = some f := by
  have le : k ≤ n := by
    by_cases h : k ≤ n
    · exact h
    · have lt : n < k := by omega
      cases n with
      | zero =>
        have same : r.encode a = f := Option.some.inj path
        rw [←same,r.initialReadout] at obs
        contradiction
      | succ n =>
        obtain ⟨v,p,nr⟩ := first.internal (n+1) (by omega) lt
        rw [path] at p
        have same := Option.some.inj p
        exact (nr (same ▸ r.readoutReady f z obs)).elim
  have eq : n = k + (n-k) := by omega
  have path' := path
  conv at path' => lhs; rw [eq]
  rw [run_append,first.result] at path'
  exact ⟨le,path'⟩

theorem reflect {a f : A} (h : TargetHalts r a f) : SourceHalts r a f := by
  obtain ⟨n,b,path,obs⟩ := h
  induction n using Nat.strongRecOn generalizing a with
  | ind n ih =>
    cases e : r.source a with
    | none =>
      obtain ⟨k,_,first⟩ := r.halt a e
      obtain ⟨_,tail⟩ := factor r path obs first
      have stop := r.readoutStops (r.terminal a) a (r.terminalReadout a)
      cases j : n-k with
      | zero =>
        rw [j] at tail
        have same : r.terminal a = b := Option.some.inj tail
        rw [←same,r.terminalReadout] at obs
        have eq := Option.some.inj obs
        subst f
        exact ⟨0,rfl,e⟩
      | succ m =>
        rw [j] at tail
        simp [run,stop] at tail
    | some a' =>
      obtain ⟨k,_,first⟩ := r.transition a a' e
      obtain ⟨le,tail⟩ := factor r path obs first
      have pos := first.positive
      obtain ⟨j,p,halted⟩ := ih (n-k) (by omega) tail
      exact ⟨j+1,by simpa [run,e] using p,halted⟩

theorem halt_iff (a f : A) : SourceHalts r a f ↔ TargetHalts r a f :=
  ⟨forward r,reflect r⟩

#print axioms simulate_prefix
#print axioms forward
#print axioms reflect
#print axioms halt_iff
end PriorArt.Schema
