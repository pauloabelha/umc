import BoundaryCapacity
import BoundaryAlternator

/-!
# Subdivision with binary mergers

Each source edge from x to y enters a private countdown at (y, rank x).
The rank distinguishes only predecessors of the same destination. It may
be unbounded. Every countdown configuration, including those never reached
from a real start, has at most two predecessors. Public stops may observe
only real states. Durations in the expanded graph are counted exactly.
-/
namespace PriorArt.BoundaryMerge
open Common BoundaryCapacity

inductive State (X : Type) where
  | real (x : X)
  | wait (y : X) (i : Nat)

open State
variable {X : Type} (f : Step X) (rank : X → Nat)

def Codes : Prop :=
  ∀ x u y, f x = some y → f u = some y → rank x = rank u → x = u

def expand : Step (State X)
  | .real x => (f x).map (fun y => .wait y (rank x))
  | .wait y 0 => some (.real y)
  | .wait y (i+1) => some (.wait y i)

def ready : State X → Prop
  | .real _ => True
  | .wait _ _ => False

theorem terminal_iff (x : X) : expand f rank (real x) = none ↔ f x = none := by
  cases h : f x <;> simp [expand,h]

private theorem enter (x y : X) (i : Nat) :
    expand f rank (real x) = some (wait y i) ↔ f x = some y ∧ rank x = i := by
  cases h : f x <;> simp [expand,h]

/-- The cover works on the entire expanded state space. A real state
    has just one incoming countdown. A positive or zero countdown has
    its successor index as a predecessor and at most one real source. -/
theorem binary (codes : Codes f rank) (A : State X → Prop) :
    BoundedPred (expand f rank) A 2 := by
  intro q
  cases q with
  | real y =>
    refine ⟨[wait y 0],by simp,?_⟩
    intro p _ h
    cases p with
    | real x =>
      cases e : f x <;> simp [expand,e] at h
    | wait z i =>
      cases i <;> simp [expand] at h
      subst z
      simp
  | wait y i =>
    by_cases ex : ∃ u, f u = some y ∧ rank u = i
    · obtain ⟨u,hu,ru⟩ := ex
      refine ⟨[real u,wait y (i+1)],by simp,?_⟩
      intro p _ h
      cases p with
      | real x =>
        obtain ⟨hx,rx⟩ := (enter _ _ _ _ _).mp h
        simp [codes x u y hx hu (rx.trans ru.symm)]
      | wait z j =>
        cases j <;> simp [expand] at h
        obtain ⟨rfl,rfl⟩ := h
        simp
    · refine ⟨[wait y (i+1)],by simp,?_⟩
      intro p _ h
      cases p with
      | real x => exact False.elim (ex ⟨x,(enter _ _ _ _ _).mp h⟩)
      | wait z j =>
        cases j <;> simp [expand] at h
        obtain ⟨rfl,rfl⟩ := h
        simp

theorem countdown (y : X) (j i : Nat) (le : j ≤ i) :
    run (expand f rank) j (wait y i) = some (wait y (i-j)) := by
  induction j generalizing i with
  | zero => simp [run]
  | succ j ih =>
    cases i with
    | zero => omega
    | succ i =>
      rw [run,expand,Option.bind_some]
      rw [show i + 1 - (j + 1) = i - j by omega]
      exact ih i (by omega)

/-- The first real position after a successful step has the prescribed
    destination and occurs after precisely rank x + 2 new steps. -/
theorem first {x y : X} (edge : f x = some y) :
    FirstExit (expand f rank) ready (real x) (real y) (rank x + 2) := by
  refine ⟨by omega,?_,trivial,?_⟩
  · rw [run,expand,edge,Option.map_some,Option.bind_some,run_append]
    rw [countdown f rank y _ _ (Nat.le_refl _),Nat.sub_self]
    rfl
  · intro j pos lt
    cases j with
    | zero => omega
    | succ j =>
      refine ⟨wait y (rank x - j),?_,id⟩
      rw [run,expand,edge,Option.map_some,Option.bind_some]
      exact countdown _ _ _ _ _ (by omega)

theorem first_iff (x y : X) (k : Nat) :
    FirstExit (expand f rank) ready (real x) (real y) k ↔
      f x = some y ∧ rank x + 2 = k := by
  constructor
  · intro path
    cases e : f x with
    | none =>
      have h := path.result
      cases k with
      | zero => exact False.elim ((Nat.lt_irrefl 0) path.positive)
      | succ k => simp [run,expand,e] at h
    | some z =>
      obtain ⟨len,eq⟩ := (first f rank e).unique path
      cases eq
      exact ⟨rfl,len⟩
  · rintro ⟨e,rfl⟩
    exact first f rank e

/-- On successful runs, sum the subdivision lengths at their sources.
    On failure this counts the steps up to the first missing edge. -/
def cost : Nat → X → Nat
  | 0, _ => 0
  | n+1, x => match f x with
    | none => 0
    | some y => rank x + 2 + cost n y

theorem lift {x y : X} {n : Nat} (p : run f n x = some y) :
    run (expand f rank) (cost f rank n x) (real x) = some (real y) := by
  induction n generalizing x with
  | zero =>
    have : x=y := Option.some.inj p
    subst x
    rfl
  | succ n ih =>
    cases e : f x with
    | none => simp [run,e] at p
    | some z =>
      have sub : run f n z = some y := by simpa [run,e] using p
      simp only [cost,e,run_append,(first f rank e).result,Option.bind_some]
      exact ih sub

/-- This includes returns to the starting state and does not presuppose
    an acyclic graph, a total function, or any time bound. -/
theorem runs_iff (x y : X) (k : Nat) :
    run (expand f rank) k (real x) = some (real y) ↔
      ∃ n, run f n x = some y ∧ cost f rank n x = k := by
  constructor
  · induction k using Nat.strongRecOn generalizing x with
    | ind k ih =>
      intro p
      by_cases zero : k = 0
      · subst k
        have h : real x = real y := Option.some.inj p
        cases h
        exact ⟨0,rfl,rfl⟩
      cases e : f x with
      | none =>
        cases k with
        | zero => contradiction
        | succ k => simp [run,expand,e] at p
      | some z =>
        have path := first f rank e
        have le : rank x + 2 ≤ k := by
          apply Classical.byContradiction; intro short
          obtain ⟨u,atK,privateK⟩ := path.internal k (by omega) (by omega)
          rw [p] at atK
          cases atK
          exact privateK trivial
        let j := k - (rank x + 2)
        have split : k = rank x + 2 + j := by unfold j; omega
        rw [split,run_append,path.result,Option.bind_some] at p
        obtain ⟨n,tail,dur⟩ := ih j (by omega) z p
        exact ⟨n+1,by simpa [run,e] using tail,by simp [cost,e,dur,← split]⟩
  · rintro ⟨n,p,rfl⟩
    exact lift f rank p

theorem positive_iff (x y : X) :
    (∃ k, 0 < k ∧ run (expand f rank) k (real x) = some (real y)) ↔
    (∃ n, 0 < n ∧ run f n x = some y) := by
  constructor
  · rintro ⟨k,pos,p⟩
    obtain ⟨n,r,dur⟩ := (runs_iff _ _ _ _ _).mp p
    cases n with
    | zero => simp [cost] at dur; omega
    | succ n => exact ⟨_,Nat.succ_pos _,r⟩
  · rintro ⟨n,pos,r⟩
    refine ⟨_,?_,lift f rank r⟩
    cases n with
    | zero => omega
    | succ n =>
      cases e : f x with
      | none => simp [run,e] at r
      | some z => simp [cost,e]; omega

#print axioms binary
#print axioms first_iff
#print axioms runs_iff
#print axioms positive_iff

section Public
open Network SelectiveOperational SelectiveResidual OperationalQuotient

variable {Site I O E J S : Type} [DecidableEq Site]
    (c : Circuit Site I O E S) (entry : J → Site × I)
    (code : Config Site I E S → Nat)

/-- A public traversal of the expanded system begins and ends at real
    copies of public coordinates. It can pass any number of private
    states or real coordinates before the observer stops it. -/
def traversal (s : Site → S) (a : (J ⊕ E) × (J ⊕ E)) (t : Site → S) : Prop :=
  ∃ k, 0 < k ∧ run (expand (advance c) code) k (real ⟨publicPos entry a.1,s⟩) =
    some (real ⟨publicPos entry a.2,t⟩)

def observed (W : J → Bool) (s : Site → S) (a : (J ⊕ E) × (J ⊕ E)) (t : Site → S) : Prop :=
  (idle s a t ∨ ∃ o, a.2=.inr o ∧ traversal c entry code s a t) ∨
    ∃ j, W j=false ∧ a.2=.inl j ∧ traversal c entry code s a t

theorem observed_eq (W : J → Bool) :
    observed c entry code W = WithExtra (strict c entry) (extra c entry) W := by
  funext s a t
  apply propext
  have eq : traversal c entry code s a t ↔ moved c entry s a t :=
    positive_iff _ _ _ _
  unfold observed WithExtra strict extra
  simp only [eq]

def agrees (W : J → Bool) (s : Site → S) : Prop :=
  ∀ w, Legal (observed c entry code W) s w ↔
    Legal (observed c entry code (fun _ => true)) s w

/-- In particular, the language comparison on a binary subdivision
    agrees with the original literal masked quotient test. -/
theorem agrees_iff [DecidableEq J] (inj : Function.Injective entry)
    (out : ∀ o, ∃ i p, c.wire i p = .exit o) (W : J → Bool) (r : J → S) (s : Site → S) :
    agrees c entry code W s ↔
      ∀ w, wrappedQuotient c entry W r s w ↔
        ∃ calls, BoundaryInsulation.Decorated w calls ∧
          IOLanguage.accepts (DirectedWiring.hidden c entry) s calls := by
  have all : observed c entry code (fun _ => true) = strict c entry := by
    rw [observed_eq]
    funext u a v
    simp [WithExtra]
  unfold agrees
  apply forall_congr'
  intro w
  rw [all,observed_eq,wrapped_quotient_iff c entry inj out,actual_eq c entry inj,
    strict_legal_iff]

end Public

open BoundaryAlternator ResetTable

/-- The two-inlet example after subdivision. Unlimited time is allowed
    to complete each call. The bound counts all configurations, even
    unreachable ones. The right conjunct uses no timing observations. -/
theorem alternator (x : X) (code : Network.Config Unit Bool Unit (X × Bool) → Nat)
    (codes : Codes (Network.advance (circuit (table f x))) code) :
    BoundedPred (expand (Network.advance (circuit (table f x))) code) (fun _ => True) 2 ∧
    (agrees (circuit (table f x)) entry code (fun _ => false) (fun _ => (x,false)) ↔
      ¬ BoundaryAlternator.Halts f x) :=
  ⟨binary _ _ codes _,
    (agrees_iff _ _ _ entry_inj (terminal_rep _) _ (fun _ => (x,false)) _).trans
      (quotient_iff_not_halts f x _)⟩

#print axioms agrees_iff
#print axioms alternator

end PriorArt.BoundaryMerge
