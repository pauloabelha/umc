import Binary
import Book

/-!
# Program-independent output codes

The stop production contributes three slots, and each subsequent output
letter occupies two. In the state block each control occurs twice, once
for each scanned bit. These positions precede all program-dependent rules.
-/
namespace Seven
open Cocke
variable {n : Nat} (M : Machine n)

theorem code_L : code (compiler M) .L = 6 := by rfl

theorem code_M : code (compiler M) .M = 8 := by rfl

theorem code_R : code (compiler M) .R = 10 := by rfl

private def states (xs : List (Fin n)) : List (Letter n) :=
  (xs.flatMap fun q => [Key.mk q false,Key.mk q true]).map fun i => .state i.q i.bit

private theorem state_offset (q : Fin n) (b : Bool) (rest : List (Letter n))
    (xs ys : List (Fin n)) (h : q ∉ xs) :
    offset (compiler M) (.state q b) (states (xs ++ q :: ys) ++ rest) =
      4 * xs.length + 2 * b.toNat := by
  induction xs with
  | nil => cases b <;> simp [states, offset, weight, compiler, Cocke.production]
  | cons x xs ih =>
    have hx : q ≠ x := fun eq => h (List.mem_cons.mpr (.inl eq))
    have tail : q ∉ xs := fun hq => h (List.mem_cons.mpr (.inr hq))
    change offset (compiler M) (.state q b)
      (.state x false :: .state x true :: (states (xs ++ q :: ys) ++ rest)) = _
    rw [offset, if_neg (by simp [hx]), offset, if_neg (by simp [hx]), ih tail, List.length_cons]
    change 2 + (2 + (4 * xs.length + 2 * b.toNat)) = _
    omega

theorem code_state (q : Fin n) (b : Bool) :
    code (compiler M) (.state q b) = 12 + 4*q.val + 2*b.toNat := by
  have lt : q.val < (List.finRange n).length := by simp
  let pre := (List.finRange n).take q.val
  have len : pre.length = q.val := List.length_take_of_le (Nat.le_of_lt lt)
  have absent : q ∉ pre := by
    intro h
    obtain ⟨i,hi,eq⟩ := List.mem_iff_getElem.mp h
    have vi : i = q.val := by
      unfold pre at eq
      rw [List.getElem_take, List.getElem_finRange] at eq
      exact congrArg Fin.val eq
    omega
  have parts : List.finRange n = pre ++ q :: (List.finRange n).drop (q.val+1) := by
    have eq := List.take_append_drop q.val (List.finRange n)
    rw [List.drop_eq_getElem_cons lt, List.getElem_finRange] at eq
    exact eq.symm
  let tail : List (Letter n) := (keys n).flatMap fun i => kinds.map (.tag i)
  change 3 + (2 + (2 + (2 + (2 + offset (compiler M) (.state q b)
    (states (List.finRange n) ++ tail))))) + 1 = _
  rw [parts, state_offset M q b tail _ _ absent, len]
  omega

#print axioms code_state
end Seven
