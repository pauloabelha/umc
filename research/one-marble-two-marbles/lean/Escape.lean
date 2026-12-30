import Cuts
import Projection

/-!
The escape branch of the decision procedure.
A candidate pair of cuts is tested only after its indices are both
bounded by the number of firings so far. This horizon diverges on
every infinite execution. No computable last-visit times are needed.
-/
namespace Strip
open BatchCuts

variable {w : Nat}

/-- Compare cumulative arrival counts at all entry ports of a pair
    of nested cuts already reached by a legal firing prefix. -/
def escape (B : Board w) (W : List (Site w)) : Bool :=
  (List.range (W.length + 1)).any fun k =>
    (List.range (W.length + 1)).any fun l =>
      decide (k < l) && (W.any fun v => decide (k < v.1)) &&
        ((List.finRange w).all fun j => decide (flux B W k j ≤ flux B W l j))

namespace Escape

private theorem lanes (j : Lane w) : j ∈ List.finRange w := by
  induction w with
  | zero => exact Fin.elim0 j
  | succ w ih =>
    rw [List.finRange_succ]
    refine Fin.cases ?_ (fun k => ?_) j
    · simp
    · exact List.mem_cons_of_mem _ (List.mem_map.mpr ⟨k,ih k,rfl⟩)

theorem test_iff (B : Board w) (W : List (Site w)) :
    escape B W = true ↔
      ∃ k, k ≤ W.length ∧ ∃ l, l ≤ W.length ∧
        (k < l ∧ ∃ v ∈ W, k < v.1) ∧
        ∀ j, flux B W k j ≤ flux B W l j := by
  simp only [escape, List.any_eq_true,List.mem_range,Nat.lt_succ_iff,
    Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true,lanes,forall_const]

/-- A nondecreasing bounded sequence of natural numbers is eventually
    constant. If its given upper bound is never hit, reduce the bound. -/
private theorem stabilises {f : Nat → Nat}
    (mono : ∀ s t, s ≤ t → f s ≤ f t) {m : Nat} (bound : ∀ t, f t ≤ m) :
    ∃ s, ∀ t, s ≤ t → f t = f s := by
  induction m with
  | zero => exact ⟨0,fun t _ => by have := bound t; have := bound 0; omega⟩
  | succ m ih =>
    by_cases e : ∃ s, f s = m+1
    · obtain ⟨s,hs⟩ := e
      refine ⟨s,fun t ht => ?_⟩
      have := mono s t ht
      have := bound t
      omega
    · apply ih
      intro t
      have := bound t
      have : f t ≠ m+1 := fun eq => e ⟨t,eq⟩
      omega

private theorem common_time {A : Type} (P : A → Nat → Nat)
    (each : ∀ a, ∃ s, ∀ t, s ≤ t → P a t = P a s) (xs : List A) :
    ∃ s, ∀ t, s ≤ t → ∀ a ∈ xs, P a t = P a s := by
  induction xs with
  | nil => exact ⟨0,by simp⟩
  | cons v vs ih =>
    obtain ⟨s,hs⟩ := each v
    obtain ⟨r,hr⟩ := ih
    refine ⟨max s r,?_⟩
    intro t ht a ha
    rcases List.mem_cons.mp ha with h|h
    · subst a
      rw [hs t (by omega),hs (max s r) (by omega)]
    · rw [hr t (by omega) a h,hr (max s r) (by omega) a h]

theorem freeze (T : Nat → List (Site w))
    (mono : ∀ s t, s ≤ t → ∀ v, count (T s) v ≤ count (T t) v)
    (fin : ∀ v, ∃ m, ∀ t, count (T t) v ≤ m) (k : Nat) :
    ∃ s, ∀ t, s ≤ t → ∀ v, v.1 ≤ k → count (T t) v = count (T s) v := by
  let P := fun (a : Site w) (t : Nat) => count (T t) a
  have each : ∀ a, ∃ s, ∀ t, s ≤ t → P a t = P a s := by
    intro a
    obtain ⟨m,hm⟩ := fin a
    exact stabilises (fun s t h => mono s t h a) hm
  let xs := (List.range (k+1)).flatMap (row w)
  obtain ⟨s,hs⟩ := common_time P each xs
  refine ⟨s,?_⟩
  rintro t ht ⟨n,j⟩ hn
  apply hs t ht
  exact List.mem_flatMap.mpr ⟨n, List.mem_range.mpr (by omega),
    List.mem_map.mpr ⟨j,lanes _,rfl⟩⟩

theorem flux_eq (B : Board w) {W Z : List (Site w)} {k : Nat}
    (eq : ∀ v, v.1 ≤ k → count W v = count Z v) (j : Lane w) :
    flux B W k j = flux B Z k j := by
  have aux (xs : List (Site w)) (bound : ∀ v ∈ xs, v.1 ≤ k) :
      fromSites (net B) (count W) (k+1,j) xs =
        fromSites (net B) (count Z) (k+1,j) xs := by
    induction xs with
    | nil => rfl
    | cons v vs ih =>
      have hv := eq v (bound v (by simp))
      have he := ih (fun u hu => bound u (List.mem_cons_of_mem _ hu))
      simp only [fromSites,hv,he]
  apply aux
  intro v hv
  obtain ⟨i,_,rfl⟩ := List.mem_map.mp hv
  exact Nat.le_refl _

private theorem count_zero {V : Type} [DecidableEq V] {W : List V} {v : V} (h : v ∉ W) :
    count W v = 0 := List.count_eq_zero.mpr h

/-- Once counts in the first k+1 rows have stopped changing, a strictly
    longer history must have a firing outside these rows. -/
theorem longer {W Z : List (Site w)} {k : Nat}
    (eq : ∀ v, v.1 ≤ k → count W v = count Z v) (lt : Z.length < W.length) :
    ∃ v ∈ W, k < v.1 := by
  apply Classical.byContradiction
  intro h
  apply Nat.not_le.mpr lt
  apply Cuts.totals
  intro v
  change count W v ≤ count Z v
  by_cases low : v.1 ≤ k
  · exact Nat.le_of_eq (eq v low)
  · have bad : v ∉ W := fun hv => h ⟨v,hv,by omega⟩
    exact Nat.le_trans (Nat.le_of_eq (count_zero bad)) (Nat.zero_le _)

end Escape

theorem escape_sound {B : Board w} {W z : List (Site w)}
    (hw : Legal (net B) (init B) W) (hz : Quiet (net B) (init B) (count z)) :
    escape B W = false := by
  cases h : escape B W with
  | false => rfl
  | true =>
    obtain ⟨k,_,l,_,⟨lt,used⟩,cmp⟩ := (Escape.test_iff B W).mp h
    exact (cut hw hz lt used cmp).elim

theorem escape_complete (B : Board w) (T : Nat → List (Site w))
    (long : ∀ t, (T t).length = t)
    (mono : ∀ s t, s ≤ t → ∀ v, count (T s) v ≤ count (T t) v)
    (fin : ∀ v, ∃ m, ∀ t, count (T t) v ≤ m) :
    ∃ t, escape B (T t) = true := by
  let h := Escape.freeze T mono fin
  let last := fun k => Classical.choose (h k)
  have frozen (k t : Nat) (ht : last k ≤ t) :
      ∀ v, v.1 ≤ k → count (T t) v = count (T (last k)) v :=
    Classical.choose_spec (h k) t ht
  let f := fun k => flux B (T (last k)) k
  obtain ⟨k,l,lt,cmp⟩ := Cuts.dickson (List.finRange w) f
  let t := max l (max (last k + 1) (last l))
  have ks : last k < t := by unfold t; omega
  have ls : last l ≤ t := by unfold t; omega
  have ht : l ≤ (T t).length := by rw [long]; exact Nat.le_max_left _ _
  have used := Escape.longer (frozen k t (Nat.le_of_lt ks)) (by simp [long,ks])
  refine ⟨t,(Escape.test_iff B (T t)).mpr ⟨k,by omega,l,ht,⟨lt,used⟩,?_⟩⟩
  intro j
  rw [Escape.flux_eq B (frozen k t (Nat.le_of_lt ks)),Escape.flux_eq B (frozen l t ls)]
  exact cmp j (Escape.lanes j)

#print axioms escape_sound
#print axioms escape_complete
end Strip
