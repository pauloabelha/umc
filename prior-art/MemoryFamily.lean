import Common

/-!
# Uniform extensible memory

A finite-prefix capacity theorem is different from a simulation theorem on
one bounded machine. The following candidate layer was extracted after
checking that both native Bickford and Pitt developments need such a
separate obligation.

The caller supplies a source extent function (e.g. one plus the maximum
used address, including finite input support), a family of finite target
builds, and local first-exit proofs that preserve the relation whenever
both endpoints fit. The theorem chooses a sufficient finite extent for
each successful finite source prefix. Building a specific input machine
does not require knowing its future trace: the initializer depends only
on the input and the chosen extent.

This remains about ideal finite networks; an energized physical build is
a separate obligation. A finite board cannot promise every unbounded run.
-/
namespace PriorArt.MemoryFamily
open Common

/-- A finite source path whose every checkpoint fits a single extent. -/
inductive FitsRun (source : Step A) (need : A → Nat) (extent : Nat) :
    Nat → A → A → Prop where
  | nil (a : A) (fits : need a ≤ extent) : FitsRun source need extent 0 a a
  | cons (step : source a = some b) (fits : need a ≤ extent)
      (tail : FitsRun source need extent n b f) :
      FitsRun source need extent (n+1) a f

theorem FitsRun.initial {source : Step A} {need : A → Nat} {extent k : Nat}
    {a f : A} (path : FitsRun source need extent k a f) : need a ≤ extent := by
  cases path with
  | nil a h => exact h
  | cons e h tail => exact h

theorem FitsRun.expand {source : Step A} {need : A → Nat} {extent wider k : Nat}
    {a f : A} (path : FitsRun source need extent k a f) (le : extent ≤ wider) :
    FitsRun source need wider k a f := by
  induction path with
  | nil a fit => exact .nil a (Nat.le_trans fit le)
  | cons h fit tail ih => exact .cons h (Nat.le_trans fit le) ih

/-- A finite source trace always has a finite maximum of finite extents.
    This is the mathematical reason an ideal unbounded tape requires only
    a sequence of arbitrarily large finite realizations. -/
theorem finite_extent (source : Step A) (need : A → Nat) (k : Nat)
    (a f : A) (path : run source k a = some f) :
    ∃ extent, FitsRun source need extent k a f := by
  induction k generalizing a with
  | zero =>
    have e : a = f := Option.some.inj path
    subst a
    exact ⟨need f,.nil f (Nat.le_refl _)⟩
  | succ k ih =>
    cases h : source a with
    | none => simp [run,h] at path
    | some b =>
      have tail : run source k b = some f := by simpa [run,h] using path
      obtain ⟨extent,p⟩ := ih b tail
      exact ⟨max extent (need a),.cons h (Nat.le_max_right _ _)
        (p.expand (Nat.le_max_left _ _))⟩

/-- A family of concrete finite target realizations. No universal
    executor is supplied: each instance must prove its local step. -/
structure Family (A : Type) (B : Nat → Type) where
  source : Step A
  need : A → Nat
  target : (extent : Nat) → Step (B extent)
  ready : (extent : Nat) → B extent → Prop
  related : (extent : Nat) → A → B extent → Prop
  load : (extent : Nat) → (a : A) → Option (B extent)
  bound : Nat → Nat
  init_correct : ∀ extent a, need a ≤ extent →
    ∃ b, load extent a = some b ∧ related extent a b
  local_step : ∀ extent a a' b,
    source a = some a' → need a ≤ extent → need a' ≤ extent →
    related extent a b →
    ∃ k b', k ≤ bound extent ∧
      FirstExit (target extent) (ready extent) b b' k ∧ related extent a' b'

variable (m : Family A B)

theorem lift_fitting_prefix {extent k : Nat} {a f : A} {b : B extent}
    (path : FitsRun m.source m.need extent k a f)
    (rel : m.related extent a b) :
    ∃ visits b', k ≤ visits ∧ visits ≤ m.bound extent*k ∧
      run (m.target extent) visits b = some b' ∧ m.related extent f b' := by
  induction path generalizing b with
  | nil a fit => exact ⟨0,b,by omega,by simp,rfl,rel⟩
  | cons h fit tail ih =>
    obtain ⟨visits,c,ub,first,rel'⟩ :=
      m.local_step extent _ _ b h fit tail.initial rel
    obtain ⟨rest,d,lo,hi,trace,r⟩ := ih rel'
    have positive := first.positive
    refine ⟨visits+rest,d,by omega,?_,?_,r⟩
    · rw [Nat.mul_succ]; omega
    · rw [run_append,first.result]; exact trace

/-- A sufficient extent exists, and EVERY larger extent can independently
    implement the finite source prefix by the same local proof recipe. -/
theorem every_finite_prefix (k : Nat) (a f : A)
    (path : run m.source k a = some f) :
    ∃ minimum, ∀ extent, minimum ≤ extent →
      ∃ b b' visits, m.load extent a = some b ∧
        k ≤ visits ∧ visits ≤ m.bound extent*k ∧
        run (m.target extent) visits b = some b' ∧ m.related extent f b' := by
  obtain ⟨minimum,p⟩ := finite_extent m.source m.need k a f path
  refine ⟨minimum,?_⟩
  intro extent le
  have wide := p.expand le
  obtain ⟨b,h,rel⟩ := m.init_correct extent a wide.initial
  obtain ⟨visits,b',lo,hi,tr,r⟩ := lift_fitting_prefix m wide rel
  exact ⟨b,b',visits,h,lo,hi,tr,r⟩

/-- Stronger, optional obligation: preserve actual old primitive steps
    under embedding. A replica may implement the same source prefix with
    different microsteps; this additional law certifies literal trace
    preservation whenever every old step was non-capacity. -/
structure Widening (B : Nat → Type) (target : (extent : Nat) → Step (B extent)) where
  embed : ∀ {small large : Nat}, small ≤ large → B small → B large
  survives : (small : Nat) → B small → Prop
  commute : ∀ {small large : Nat} (le : small ≤ large) (b next : B small),
    target small b = some next → survives small next →
    target large (embed le b) = some (embed le next)

inductive SurvivingRun {B : Nat → Type} {target : (extent : Nat) → Step (B extent)}
    (m : Widening B target) (small : Nat) : Nat → B small → B small → Prop where
  | nil (a : B small) : SurvivingRun m small 0 a a
  | cons (step : target small a = some b) (survives : m.survives small b)
      (tail : SurvivingRun m small n b f) : SurvivingRun m small (n+1) a f

theorem literal_extension {B : Nat → Type} {target : (extent : Nat) → Step (B extent)}
    (m : Widening B target) {small large k : Nat} (le : small ≤ large)
    {a f : B small} (path : SurvivingRun m small k a f) :
    run (target large) k (m.embed le a) = some (m.embed le f) := by
  induction path with
  | nil => rfl
  | cons step survives tail ih =>
    simp [run,m.commute le _ _ step survives,ih]

#print axioms finite_extent
#print axioms lift_fitting_prefix
#print axioms every_finite_prefix
#print axioms literal_extension
end PriorArt.MemoryFamily
