import Book
import Decode

/-!
# Reading the halted seven-state tape

The finite reader checks the program prefix, skips the blank gap, then
parses the unary codes between delimiters. Each lookup scans a finite
alphabet. Equal adjacent letters are collapsed before the configuration
decoder checks the state, scanned bit and both unary sides of the source tape.
-/
namespace Cocke
variable {α : Type} [DecidableEq α]

/-- Remove paired redundancy, rejecting a final singleton or any unequal pair. -/
def unpaired : List α → Option (List α)
  | [] => some []
  | [_] => none
  | a::b::rest =>
    if a = b then (unpaired rest).map (a :: ·) else none

@[simp] theorem unpaired_paired (u : List α) : unpaired (paired u) = some u := by
  induction u with
  | nil => rfl
  | cons x u ih =>
    change unpaired (x :: x :: paired u) = _
    rw [unpaired, if_pos rfl, ih]
    rfl

theorem unpaired_iff {w u : List α} : unpaired w = some u ↔ w = paired u := by
  refine ⟨fun h => ?_, fun h => h.symm ▸ unpaired_paired u⟩
  induction w using unpaired.induct generalizing u with
  | case1 => cases h; rfl
  | case2 => cases h
  | case3 b rest ih =>
    rw [unpaired, if_pos rfl] at h
    obtain ⟨tail, ok, rfl⟩ := Option.map_eq_some_iff.mp h
    rw [ih ok]
    rfl
  | case4 a b rest e => rw [unpaired, if_neg e] at h; cases h

end Cocke

namespace Seven
open Cocke
open FixedNeighbor.SignedReplay (Sym)
variable {α : Type} [DecidableEq α] (P : Cocke.Tag α)

/-- Look up a unary count in the program's finite alphabet. -/
private def lookupCode (k : Nat) : Option α :=
  P.letters.find? fun a => decide (code P a = k)

private theorem lookup_ok (a : α) : lookupCode P (code P a) = some a := by
  unfold lookupCode
  cases e : P.letters.find? (fun b => decide (code P b = code P a)) with
  | none =>
    have absent := List.find?_eq_none.mp e a (P.complete a)
    exact (absent (decide_eq_true rfl)).elim
  | some b =>
    have h := List.find?_some e
    exact congrArg some (code_injective P b a (of_decide_eq_true h))

/-- The argument k counts the y symbols since the last A. Reading an A
    completes a code. A blank is legal only at the start of a blank suffix. -/
private def scan (k : Nat) : W → Option (List Nat)
  | [] => if k = 0 then some [] else none
  | x :: xs =>
    if x = 1 then scan (k+1) xs
    else if x = 3 then
      (scan 0 xs).map (k :: ·)
    else if x = 0 ∧ k = 0 ∧ xs = zs xs.length then some [] else none

private theorem scan_ys (k m : Nat) (w : W) :
    scan k (ys m ++ w) = scan (k + m) w := by
  induction m generalizing k with
  | zero => rfl
  | succ m ih =>
    rw [ys, List.replicate_succ, List.cons_append, scan, if_pos rfl,
      show k + (m+1) = (k+1)+m by omega]
    exact ih _

private theorem scan_zs (z : Nat) : scan 0 (zs z) = some [] := by
  cases z with
  | zero => rfl
  | succ z =>
    rw [zs, List.replicate_succ, scan, if_neg (by decide), if_neg (by decide)]
    simp [zs]

/-- Give the separating A to the preceding code instead of the next one. -/
private def chunks (w : List α) : W := w.flatMap fun a => ys (code P a) ++ [3]

private theorem chunks_eq (w : List α) :
    items P w ++ [3] = 3 :: chunks P w := by
  induction w with
  | nil => rfl
  | cons a w ih =>
    change (3 :: (ys (code P a) ++ items P w)) ++ [3] =
      3 :: ((ys (code P a) ++ [3]) ++ chunks P w)
    rw [List.cons_append, List.append_assoc, ih, List.append_assoc]
    rfl

private theorem scan_chunks (w : List α) (z : Nat) :
    scan 0 (chunks P w ++ zs z) = some (w.map (code P)) := by
  induction w with
  | nil => exact scan_zs z
  | cons a w ih =>
    change scan 0 (((ys (code P a) ++ [3]) ++ chunks P w) ++ zs z) = _
    rw [List.append_assoc, List.append_assoc, scan_ys, Nat.zero_add]
    change scan (code P a) (3 :: (chunks P w ++ zs z)) = _
    rw [scan, if_neg (by decide), if_pos rfl, ih]
    rfl

private def skipGap (w : W) := w.dropWhile (· == 0)

private theorem skip_ok (g : Nat) (w : W) :
    skipGap (zs g ++ 1 :: w) = 1 :: w := by
  induction g with
  | zero => rfl
  | succ g ih =>
    rw [zs, List.replicate_succ, List.cons_append, skipGap,
      List.dropWhile_cons_of_pos (by decide)]
    exact ih

/-- Parse unary data codes to the right of the book. -/
def readCodes (t : W) : Option (List Nat) :=
  match skipGap t with
  | a :: b :: c :: w =>
    if a = 1 ∧ b = 3 ∧ c = 3 then scan 0 w else none
  | _ => none

theorem readCodes_ok (w : List α) (g z : Nat) :
    readCodes (zs g ++ [1,3] ++ items P w ++ [3] ++ zs z) = some (w.map (code P)) := by
  rw [List.append_assoc (zs g ++ [1,3]) (items P w), chunks_eq]
  simp only [List.append_assoc, List.cons_append, List.nil_append]
  rw [readCodes, skip_ok]
  exact scan_chunks P w z

private def lettersOfCodes : List Nat → Option (List α)
  | [] => some []
  | k :: ks => (lookupCode P k).bind fun a => (lettersOfCodes ks).map (a :: ·)

private theorem lettersOfCodes_ok (w : List α) :
    lettersOfCodes P (w.map (code P)) = some w := by
  induction w with
  | nil => rfl
  | cons a w ih =>
    rw [List.map_cons, lettersOfCodes, lookup_ok, Option.bind_some, ih]
    rfl

private def readItems (t : W) : Option (List α) :=
  if t.take (book P).length = book P then
    (readCodes (t.drop (book P).length)).bind (lettersOfCodes P)
  else none

private theorem readItems_ok (w : List α) (g z : Nat) :
    readItems P (book P ++ zs g ++ [1,3] ++ items P w ++ [3] ++ zs z) = some w := by
  have eq : book P ++ zs g ++ [1,3] ++ items P w ++ [3] ++ zs z =
      book P ++ (zs g ++ [1,3] ++ items P w ++ [3] ++ zs z) := by
    simp only [List.append_assoc]
  rw [eq, readItems, List.take_left, if_pos rfl, List.drop_left, readCodes_ok,
    Option.bind_some, lettersOfCodes_ok]

variable {n : Nat}

/-- Decode a finite terminal tape, allowing arbitrary blank padding at the end. -/
def recover (M : Machine n) (t : W) : Option (Config n) :=
  ((readItems (compiler M) t).bind unpaired).bind decode

theorem recover_ok (M : Machine n) (c : Config n) (g z : Nat) :
    recover M (book (compiler M) ++ zs g ++ [1,3] ++
      items (compiler M) (paired (payload c)) ++ [3] ++ zs z) = some c := by
  rw [recover, readItems_ok, Option.bind_some, unpaired_paired, Option.bind_some,
    decode_payload]

#print axioms recover_ok
end Seven
