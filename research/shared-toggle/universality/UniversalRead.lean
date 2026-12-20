import Read
import Codes

/-!
# A single reader for every compiled machine

The reader starts at the first cell after the book. It skips leading blanks,
checks the unary format and duplicate pairs, then recovers the scanned bit
and state from the header. The two tape halves are unary counts. The reader
requires neither the source transition table nor its number of states.
-/
namespace Seven
open Cocke
variable {n : Nat}

private def parseCounts : List Nat → Option (Nat × Nat)
  | 6 :: xs => (parseCounts xs).map fun v => (v.1+1, v.2)
  | 8 :: xs => if xs = List.replicate xs.length 10 then some (0, xs.length) else none
  | _ => none

private theorem parseCounts_ok (l r : Nat) :
    parseCounts (List.replicate l 6 ++ 8 :: List.replicate r 10) = some (l,r) := by
  induction l with
  | zero => simp [parseCounts]
  | succ l ih =>
    rw [List.replicate_succ, List.cons_append, parseCounts, ih]
    rfl

private def decodeCodes : List Nat → Option (Nat × Bool × Nat × Nat)
  | [] => none
  | h :: xs =>
    if 12 ≤ h ∧ h%2 = 0 then
      (parseCounts xs).map fun v => ((h-12)/4, decide (h%4 = 2), v.1, v.2)
    else none

private theorem decodeCodes_ok (q : Nat) (b : Bool) (l r : Nat) :
    decodeCodes ((12+4*q+2*b.toNat) :: (List.replicate l 6 ++ 8 :: List.replicate r 10)) =
      some (q,b,l,r) := by
  cases b <;> simp only [Bool.toNat_false, Bool.toNat_true, decodeCodes] <;>
    rw [if_pos (by constructor <;> omega), parseCounts_ok, Option.map_some]
  · rw [decide_eq_false (by omega)]
    congr 2
    omega
  · rw [decide_eq_true (by omega)]
    congr 2
    omega

private theorem mapped_paired {α β : Type} (f : α → β) (w : List α) :
    (paired w).map f = paired (w.map f) := by
  simp only [paired, List.map_flatMap, List.flatMap_map, List.map_cons, List.map_nil]

/-- Decode the terminal data as the unbounded state index, scanned bit,
    left tape and right tape. -/
def readUniversal (w : W) : Option (Nat × Bool × Nat × Nat) :=
  ((readCodes w).bind unpaired).bind decodeCodes

theorem readUniversal_ok (M : Machine n) (c : Config n) (g z : Nat) :
    readUniversal (zs g ++ [1,3] ++ items (compiler M) (paired (payload c)) ++ [3] ++ zs z) =
      some (c.state.val, c.read, c.left, c.right) := by
  rw [readUniversal, readCodes_ok, mapped_paired, Option.bind_some, unpaired_paired,
    Option.bind_some]
  simp only [payload, List.map_cons, List.map_append, List.map_replicate, code_state,
    code_L, code_M, code_R]
  exact decodeCodes_ok _ _ _ _

#print axioms readUniversal_ok
end Seven
