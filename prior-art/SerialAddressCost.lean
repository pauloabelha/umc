import SerialAddressNative

namespace MarbleCore.SerialRAMGenerator
open PriorArt

private theorem sum_append (l r : List Nat) : (l++r).sum = l.sum+r.sum := by
  induction l with
  | nil => simp
  | cons x xs ih => simp only [List.cons_append,List.sum_cons,ih]; omega

theorem powers_sum (k : Nat) : ((List.range k).map fun i => 2^i).sum = 2^k-1 := by
  induction k with
  | zero => rfl
  | succ k ih =>
    rw [List.range_eq_range',List.range'_1_concat,List.map_append,sum_append]
    rw [←List.range_eq_range',ih,Nat.pow_succ]
    have p : 0 < 2^k := Nat.pow_pos (by decide)
    simp; omega

private theorem sum_mul (l : List Nat) (a : Nat) :
    (l.map fun x => a*x).sum = a*l.sum := by
  induction l with
  | nil => simp
  | cons x xs ih => simp [ih,Nat.mul_add]

/-- Every one of the decoder's 3w(2^k-1) address readers belongs to
one of the k setter levels. -/
theorem all_address_replicas (s : Shape) :
    ((List.range s.k).map (levelCount s)).sum = addrCells s := by
  have h := sum_mul ((List.range s.k).map fun i => 2^i) (contexts s)
  rw [List.map_map,powers_sum] at h
  exact h

def fullAddressBudget (s : Shape) (old new : Nat) : Nat :=
  ((List.range s.k).map fun d =>
    levelCount s d * writeCalls (bitAt old (s.k-1-d)) (bitAt new (s.k-1-d))).sum

private theorem sum_le {f g : Nat → Nat} (l : List Nat) (h : ∀ i, f i ≤ g i) :
    (l.map f).sum ≤ (l.map g).sum := by
  induction l with
  | nil => simp
  | cons i l ih => have q := h i; simp only [List.map_cons,List.sum_cons]; omega

/-- Aggregate logical switch budget of k actual SETADDR-bit invocations,
one at each depth, from old to new. The total lies between eight and
eighteen per replicated address reader; the latter factor depends on
whether a bit changes. These are k separately completed calls, not a
single additional full-address wire-loop proof. -/
theorem full_address_budget_bound (s : Shape) (old new : Nat) :
    8*addrCells s ≤ fullAddressBudget s old new ∧
      fullAddressBudget s old new ≤ 18*addrCells s := by
  have lo : ∀ d, 8*levelCount s d ≤
      levelCount s d * writeCalls (bitAt old (s.k-1-d)) (bitAt new (s.k-1-d)) := by
    intro d
    unfold writeCalls
    rw [Nat.mul_comm 8]
    split
    · omega
    · exact Nat.mul_le_mul_left _ (by decide)
  have hi : ∀ d, levelCount s d * writeCalls (bitAt old (s.k-1-d)) (bitAt new (s.k-1-d)) ≤
      18*levelCount s d := by
    intro d
    unfold writeCalls
    rw [Nat.mul_comm 18]
    split
    · exact Nat.mul_le_mul_left _ (by decide)
    · omega
  have l := sum_le (List.range s.k) lo
  have u := sum_le (List.range s.k) hi
  have h₁ := sum_mul ((List.range s.k).map (levelCount s)) 8
  have h₂ := sum_mul ((List.range s.k).map (levelCount s)) 18
  rw [List.map_map,all_address_replicas] at h₁ h₂
  change ((List.range s.k).map (fun i => 8*levelCount s i)).sum = 8*addrCells s at h₁
  change ((List.range s.k).map (fun i => 18*levelCount s i)).sum = 18*addrCells s at h₂
  rw [h₁] at l
  rw [h₂] at u
  exact ⟨l,u⟩

#print axioms all_address_replicas
#print axioms full_address_budget_bound
end MarbleCore.SerialRAMGenerator
