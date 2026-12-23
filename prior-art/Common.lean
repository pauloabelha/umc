import Std

/-!
# A common proof vocabulary for UMC and earlier machines

This layer assigns no behavior to any mechanism. A site-level model supplies
its actual one-step function. A transaction is a theorem about that function,
and a simulation lifts proved transactions to arbitrarily many source steps.
Numbers count primitive steps, not seconds or physical distances.
-/
namespace PriorArt.Common

abbrev Step (State : Type) := State → Option State

/-- A failed or terminal step is not silently replaced by a no-op. -/
def run (step : Step S) : Nat → S → Option S
  | 0, s => some s
  | n+1, s => (step s).bind (run step n)

theorem run_append (step : Step S) (n m : Nat) (s : S) :
    run step (n+m) s = (run step n s).bind (run step m) := by
  induction n generalizing s with
  | zero => simp [run]
  | succ n ih =>
    rw [Nat.succ_add]
    cases hs : step s with
    | none => simp [run, hs]
    | some t => simpa [run, hs] using ih t

/-- A successful local transaction has a positive finite length, reaches
    the requested ready state, and has no premature ready checkpoint. -/
structure FirstExit (step : Step S) (ready : S → Prop)
    (start finish : S) (length : Nat) : Prop where
  positive : 0 < length
  result : run step length start = some finish
  finishReady : ready finish
  internal : ∀ i, 0 < i → i < length →
    ∃ s, run step i start = some s ∧ ¬ ready s

/-- One first exit is unique even if another claimed derivation travels a
    different number of primitive steps. -/
theorem FirstExit.unique {step : Step S} {ready : S → Prop}
    {s u v : S} {n m : Nat}
    (a : FirstExit step ready s u n) (b : FirstExit step ready s v m) :
    n = m ∧ u = v := by
  have lengths : n = m := by
    rcases Nat.lt_trichotomy n m with lt | eq | gt
    · obtain ⟨t, e, nr⟩ := b.internal n a.positive lt
      rw [a.result] at e
      have h := Option.some.inj e
      exact (nr (h ▸ a.finishReady)).elim
    · exact eq
    · obtain ⟨t, e, nr⟩ := a.internal m b.positive gt
      rw [b.result] at e
      have h := Option.some.inj e
      exact (nr (h ▸ b.finishReady)).elim
  subst m
  exact ⟨rfl, Option.some.inj (a.result.symm.trans b.result)⟩

/-- Every prefix of a successful trace exists. -/
theorem run_prefix {step : Step S} {s f : S} {i n : Nat}
    (h : run step n s = some f) (le : i ≤ n) :
    ∃ t, run step i s = some t := by
  have eq : n = i + (n-i) := by omega
  rw [eq, run_append] at h
  cases e : run step i s with
  | none => simp [e] at h
  | some t => exact ⟨t, rfl⟩

/-- Recover a first exit from a finite successful trace. This never
    asserts that a later endpoint was the first one. -/
theorem extract_first {step : Step S} {ready : S → Prop}
    {s f : S} {n : Nat} (notStart : ¬ ready s)
    (h : run step n s = some f) (rf : ready f) :
    ∃ k t, k ≤ n ∧ FirstExit step ready s t k := by
  induction n using Nat.strongRecOn generalizing f with
  | ind n ih =>
    have pos : 0 < n := by
      by_cases z : n = 0
      · subst n
        have e : s = f := Option.some.inj h
        exact (notStart (e.symm ▸ rf)).elim
      · omega
    by_cases early : ∃ i, 0 < i ∧ i < n ∧
      ∃ t, run step i s = some t ∧ ready t
    · obtain ⟨i, _, lt, t, trace, rt⟩ := early
      obtain ⟨k, u, le, first⟩ := ih i lt trace rt
      exact ⟨k, u, by omega, first⟩
    · refine ⟨n, f, Nat.le_refl _, ⟨pos, h, rf, ?_⟩⟩
      intro i p lt
      obtain ⟨t, trace⟩ := run_prefix h (by omega : i ≤ n)
      exact ⟨t, trace, fun rt => early ⟨i,p,lt,t,trace,rt⟩⟩

/-- A source step may be represented by many distinct ready checkpoints
    (for example, a gear-chain configuration with irrelevant auxiliary state).
    Each local proof must therefore start from every related concrete state. -/
structure Simulation (source : Step A) (target : Step B)
    (related : A → B → Prop) (ready : B → Prop) (bound : Nat) : Prop where
  initialReady : ∀ a b, related a b → ready b
  localStep : ∀ a a' b, source a = some a' → related a b →
    ∃ k b', k ≤ bound ∧ FirstExit target ready b b' k ∧ related a' b'

/-- Every finite source prefix has a concrete trace of bounded overhead.
    No source transition is used as a target transition. -/
theorem Simulation.simulate {source : Step A} {target : Step B}
    {related : A → B → Prop} {ready : B → Prop} {bound : Nat}
    (sim : Simulation source target related ready bound)
    {a a' : A} {b : B} {n : Nat}
    (h : run source n a = some a') (r : related a b) :
    ∃ k b', n ≤ k ∧ k ≤ bound*n ∧
      run target k b = some b' ∧ related a' b' := by
  induction n generalizing a b with
  | zero =>
    have eq : a = a' := Option.some.inj h
    subst a'
    exact ⟨0, b, by omega, by simp, rfl, r⟩
  | succ n ih =>
    cases e : source a with
    | none => simp [run, e] at h
    | some next =>
      have tail : run source n next = some a' := by simpa [run, e] using h
      obtain ⟨k, c, ub, first, rel⟩ := sim.localStep a next b e r
      obtain ⟨l, d, lo, hi, path, rel'⟩ := ih tail rel
      have positive := first.positive
      refine ⟨k+l, d, by omega, ?_, ?_, rel'⟩
      · rw [Nat.mul_succ]
        omega
      · rw [run_append, first.result]
        exact path

/-- A valid result must be a real terminal configuration, not just
    an exhausted simulation budget. -/
def Halts (step : Step S) (q : S) : Prop := step q = none

/-- A finite successful trace cannot pass a terminal state and continue. -/
theorem terminal_stops {step : Step S} {s : S} (halt : Halts step s)
    (n : Nat) : run step (n+1) s = none := by
  change step s = none at halt
  simp [run, halt]

#print axioms run_append
#print axioms FirstExit.unique
#print axioms extract_first
#print axioms Simulation.simulate
#print axioms terminal_stops

end PriorArt.Common
