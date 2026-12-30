import StrongProduction
import Emitter

/-!
Cutting one feedback wire leaves a component that always empties and
returns n or n-1 tokens. Its entire input-output function is the
identity precisely when the source machine does not halt.
-/
namespace StrongWire
open Dilate
open Production (Node Site processed Drains Run Increasing action finish noOverdraw)
open StrongProduction
open Strong (output tight)
variable (S : System)

def cut (n : Nat) (x : Node S → Nat) (u : Node S) : Nat :=
  if u = .head then n else graph S x u

theorem mono (n : Nat) : Increasing (cut S n) := by
  intro x y h u
  unfold cut
  split
  · exact Nat.le_refl _
  · exact inc S x y h u

theorem fixed_cut (n : Nat) : ∀ u, cut S n (candidate S n) u = candidate S n u := by
  intro u
  by_cases e : u = .head
  · subst u; rfl
  · rw [cut,if_neg e]; exact tail_fixed S n u e

theorem total (n : Nat) : Drains (cut S n) :=
  finish (mono S n) (fixed_cut S n) (finite S n)

def observed (x : Node S → Nat) := x (.back 0) / (3*S.clauses.length+1)

theorem readout (n : Nat) {L : List (Node S)} (r : Run (cut S n) L)
    (q : ∀ u, cut S n (processed L) u = processed L u) :
    observed S (processed L) = output S n := by
  apply Nat.le_antisymm
  · exact Nat.div_le_div_right (action (mono S n) r (fixed_cut S n) (.back 0))
  · exact lower S n (processed L) (q .head) (fun u ne => by
      have h := q u
      rw [cut,if_neg ne] at h
      exact h)

theorem all_runs (n : Nat) :
    (∃ K, ∀ L, Run (cut S n) L → L.length ≤ K) ∧
    (∀ L, Run (cut S n) L →
      (∀ v, ¬ processed L v < cut S n (processed L) v) →
      observed S (processed L) ≤ n ∧ n ≤ observed S (processed L) + 1 ∧
      (observed S (processed L) < n ↔ Valid S n)) := by
  obtain ⟨z,_,fix⟩ := total S n
  refine ⟨⟨z.length,fun _ r =>
    BatchCuts.length_mono (action (mono S n) r fix)⟩,?_⟩
  intro L r done
  have q (v) := Nat.le_antisymm (Nat.le_of_not_gt (done v)) (noOverdraw (mono S n) r v)
  rw [readout S n r q]
  exact tight S n

def Identity : Prop :=
  ∀ n L, Run (cut S n) L →
    (∀ v, cut S n (processed L) v = processed L v) →
    observed S (processed L) = n

theorem identity : Identity S ↔ ¬ Drains (graph S) := by
  rw [StrongProduction.reduction]
  constructor
  · intro h
    rintro ⟨n,ok⟩
    obtain ⟨L,r,q⟩ := total S n
    have e := h n L r q
    rw [readout S n r q] at e
    exact Nat.ne_of_lt ((tight S n).2.2.mpr ok) e
  · intro none n L r q
    rw [readout S n r q]
    exact Nat.le_antisymm (tight S n).1 (Nat.le_of_not_gt (fun h =>
      none ⟨n,(tight S n).2.2.mp h⟩))

theorem machine {Q G : Type} [DecidableEq Q] [DecidableEq G] (M : Machine.TM Q G) :
    Identity (Machine.compile M) ↔ ¬ Machine.Halts M := by
  rw [identity,StrongProduction.machine]

#print axioms total
#print axioms readout
#print axioms all_runs
#print axioms machine
end StrongWire
