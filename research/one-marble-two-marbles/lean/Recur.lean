import Dead
import Run

/-!
At each site, a cyclic list repeats every outlet unboundedly often.
A global bound on pending stock and absorptions forces the sites with
unbounded firing counts to form an exit-free forward-closed region.
This argument requires no fairness condition or monotone enumeration.
-/
namespace Strip
open BatchCuts

variable {w : Nat} {B : Board w}

/-- Number of whole batches absorbed among the first n firings at u. -/
def outs (B : Board w) (u : Site w) : Nat → Nat
  | 0 => 0
  | i+1 => outs B u i + if dest B u i = none then 1 else 0

private theorem repeats (B : Board w) (u : Site w) (i m : Nat) :
    ∃ j, m ≤ j ∧ dest B u j = dest B u i := by
  let D := dev B u
  have pos : 0 < D.period := Nat.succ_pos _
  refine ⟨i + D.period * m, Nat.le_trans (Nat.le_mul_of_pos_left m pos) (Nat.le_add_left _ _), ?_⟩
  change land u.1 (D.out _) = land u.1 (D.out i)
  simp only [Device.out,Nat.add_mul_mod_self_left]

private theorem grows (B : Board w) (u : Site w) (i : Nat) (f : Nat → Nat)
    (mono : ∀ k, f k ≤ f (k+1))
    (gain : ∀ k, dest B u k = dest B u i → f k < f (k+1)) (n : Nat) :
    ∃ m, ∀ k, m ≤ k → n ≤ f k := by
  induction n with
  | zero => exact ⟨0,fun _ _ => Nat.zero_le _⟩
  | succ n ih =>
    obtain ⟨m,hm⟩ := ih
    obtain ⟨k,hk,he⟩ := repeats B u i m
    have inc : n+1 ≤ f (k+1) := Nat.lt_of_le_of_lt (hm k hk) (gain k he)
    refine ⟨k+1, ?_⟩
    intro a ha
    induction ha with
    | refl => exact inc
    | step _ h => exact Nat.le_trans h (mono _)

private theorem one_predecessor (G : Network (Site w)) (n : Site w → Nat)
    (u v : Site w) (l : List (Site w)) (h : u ∈ l) :
    sent G u v (n u) ≤ fromSites G n v l := by
  induction l with
  | nil => simp at h
  | cons x xs ih =>
    rw [fromSites]
    rcases List.mem_cons.mp h with e|e
    · rw [e]; exact Nat.le_add_right _ _
    · exact Nat.le_trans (ih e) (Nat.le_add_left _ _)

theorem recurrent (T : Nat → List (Site w)) (K : Nat)
    (stocks : ∀ t v, incoming (net B) (count (T t)) v ≤ count (T t) v * (dev B v).load + K)
    (exits : ∀ t u, outs B u (count (T t) u) ≤ K)
    (u : Site w) (big : ∀ m, ∃ t, m < count (T t) u) : dead B u = true := by
  refine dead_iff.mpr ⟨fun v => ∀ m, ∃ t, m < count (T t) v, big, ?_⟩
  intro v hv i
  cases route : dest B v i with
  | none =>
    have grow := grows B v i (outs B v) (fun k => by rw [outs]; omega)
      (fun k he => by rw [outs,he,route]; simp) (K+1)
    obtain ⟨m,hm⟩ := grow
    obtain ⟨t,ht⟩ := hv m
    exact False.elim ((Nat.not_le.mpr (Nat.lt_succ_of_le (exits t v))) (hm _ (Nat.le_of_lt ht)))
  | some y =>
    refine ⟨y,rfl,?_⟩
    intro a
    have grow := grows B v i (sent (net B) v y)
      (fun k => by rw [sent]; omega)
      (fun k he => by rw [sent]; simp [net,he,route,Device.load])
      (a * (dev B y).load + K + 1)
    obtain ⟨m,hm⟩ := grow
    obtain ⟨t,ht⟩ := hv m
    have mem : v ∈ preds y := List.count_pos_iff.mp (by rw [pred_count route]; decide)
    have bound := Nat.le_trans (one_predecessor (net B) (count (T t)) v y _ mem) (stocks t y)
    have low := hm _ (Nat.le_of_lt ht)
    refine ⟨t, Nat.lt_of_not_ge ?_⟩
    intro h
    have := Nat.mul_le_mul_right (dev B y).load h
    omega

#print axioms recurrent
end Strip
