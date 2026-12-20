import Paths

/-!
# Static program encoding for the seven-state machine

The unary code of a letter is one plus the number of output slots
preceding its production. A slot is consumed by each emitted letter,
including the three positions of the reserved stop block. Enumeration
need not be duplicate-free because lookup selects the first occurrence.
-/
namespace Seven
open FixedNeighbor.SignedReplay
variable {α : Type} [DecidableEq α] (P : Cocke.Tag α)

def weight (a : α) : Nat :=
  if a = P.stop then 3 else (P.rule a).length

private theorem weight_pos (a : α) : 0 < weight P a := by
  unfold weight
  split
  · decide
  · exact List.length_pos_iff.mpr (P.nonempty a)

def offset (a : α) : List α → Nat
  | [] => 0
  | x :: xs => if a = x then 0 else weight P x + offset a xs

def code (a : α) : Nat := offset P a P.letters + 1

theorem code_pos (a : α) : 0 < code P a := Nat.succ_pos _

private theorem offset_injective (a b : α) (xs : List α) (ha : a ∈ xs) (hb : b ∈ xs)
    (h : offset P a xs = offset P b xs) : a = b := by
  induction xs with
  | nil => simp at ha
  | cons x xs ih =>
    have hw := weight_pos P x
    by_cases ax : a = x <;> by_cases bx : b = x
    · exact ax.trans bx.symm
    · simp only [offset, if_pos ax, if_neg bx] at h
      omega
    · simp only [offset, if_neg ax, if_pos bx] at h
      omega
    · simp only [offset, if_neg ax, if_neg bx] at h
      exact ih ((List.mem_cons.mp ha).resolve_left ax) ((List.mem_cons.mp hb).resolve_left bx)
        (Nat.add_left_cancel h)

theorem code_injective (a b : α) : code P a = code P b → a = b :=
  fun h => offset_injective P a b P.letters (P.complete a) (P.complete b) (Nat.succ.inj h)

def items (w : List α) : W := w.flatMap fun a => 3 :: ys (code P a)

theorem items_data (w : List α) : Data (items P w) := by
  intro x hx
  obtain ⟨a, _, h⟩ := List.mem_flatMap.mp hx
  rcases List.mem_cons.mp h with h | h
  · exact .inr h
  · exact .inl (List.mem_replicate.mp h).2

def production (a : α) : W :=
  if a = P.stop then [3,3,3] else items P (P.rule a)

private theorem production_head (a : α) :
    ∃ u : W, production P a = 3 :: u ∧ Data u := by
  unfold production
  split
  · exact ⟨[3,3], rfl, by simp [Data]⟩
  · have h := items_data P (P.rule a)
    cases e : P.rule a with
    | nil => exact (P.nonempty a e).elim
    | cons x xs =>
      rw [e] at h
      exact ⟨ys (code P x) ++ items P xs, rfl, fun y hy => h y (List.mem_cons_of_mem _ hy)⟩

private def entry (a : α) : W := [2,2] ++ frag ((production P a).drop 1)

/-- Lay the entries in reverse order, with a final delimiter. -/
def book : W := P.letters.reverse.flatMap (entry P) ++ [2,2]

private theorem frag_unary (k : Nat) (w : W) : frag (ys k ++ w) = frag w ++ zs k := by
  induction k with
  | zero => simp [ys, zs]
  | succ k ih =>
    rw [show ys (k+1) = 1 :: ys k from List.replicate_succ, List.cons_append, frag, ih,
      show zs (k+1) = zs k ++ [0] from List.replicate_succ', List.append_assoc,
      if_neg (by decide : (1 : Sym) ≠ 3)]

/-- Each item adds one internal 01 separator. -/
private theorem skip_items (xs : List α) {n : Nat} {w : W} (h : Skip n w) :
    Skip (xs.length + n) (frag (items P xs) ++ w) := by
  induction xs generalizing n w with
  | nil => simpa [items, frag] using h
  | cons a xs ih =>
    have step := ih (Skip.more 0 (.inl rfl) (code P a) h)
    rw [show items P (a :: xs) = 3 :: (ys (code P a) ++ items P xs) from rfl,
      frag, frag_unary, if_pos rfl, List.length_cons,
      show xs.length + 1 + n = xs.length + (n+1) by omega]
    simpa only [List.append_assoc] using step

/-- At the end of a block the separator is 11, replacing its last 01. -/
private theorem skip_entry (a : α) {n : Nat} {w : W} (h : Skip n w) :
    Skip (weight P a + n) (frag ((production P a).drop 1) ++ [2,2] ++ w) := by
  by_cases ha : a = P.stop
  · rw [weight, production, if_pos ha, if_pos ha, Nat.add_comm]
    exact .more 0 (.inl rfl) 0 (.more 0 (.inl rfl) 0 (.more 2 (.inr rfl) 0 h))
  · rw [weight, production, if_neg ha, if_neg ha]
    cases e : P.rule a with
    | nil => exact (P.nonempty a e).elim
    | cons b xs =>
      have step := skip_items P xs (Skip.more 2 (.inr rfl) (code P b) h)
      rw [show (items P (b :: xs)).drop 1 = ys (code P b) ++ items P xs from rfl,
        frag_unary, List.length_cons, show xs.length + 1 + n = xs.length + (n+1) by omega]
      simpa only [List.append_assoc] using step

private theorem locate_aux (a : α) (xs : List α) (ha : a ∈ xs) {n : Nat} {t : W}
    (ht : Skip n t) :
    ∃ l rest : W, xs.reverse.flatMap (entry P) ++ [2,2] ++ t =
      l ++ entry P a ++ [2,2] ++ rest ∧ Skip (offset P a xs + n) rest := by
  induction xs generalizing n t with
  | nil => simp at ha
  | cons x xs ih =>
    rw [List.reverse_cons, List.flatMap_append, List.flatMap_singleton, offset]
    by_cases ax : a = x
    · rw [if_pos ax, Nat.zero_add, ax]
      exact ⟨_, _, rfl, ht⟩
    · rw [if_neg ax]
      obtain ⟨l, rest, eq, hs⟩ := ih ((List.mem_cons.mp ha).resolve_left ax) (skip_entry P x ht)
      refine ⟨l, rest, ?_, ?_⟩
      · simpa only [entry, List.append_assoc] using eq
      · rw [show weight P x + offset P a xs + n = offset P a xs + (weight P x + n) by omega]
        exact hs

/-- Lookup selects an entire production by skipping one slot for each
    letter of each preceding production. No runtime lookup is needed. -/
theorem locate (a : α) : ∃ l rest u : W,
    book P = l ++ [2,2] ++ frag u ++ [2,2] ++ rest ∧ production P a = 3 :: u ∧
    Data u ∧ Skip (code P a - 1) rest := by
  obtain ⟨l, rest, eq, hs⟩ := locate_aux P a P.letters (P.complete a) .nil
  obtain ⟨u, hu, hd⟩ := production_head P a
  refine ⟨l, rest, u, ?_, hu, hd, ?_⟩
  · simpa only [book, List.append_nil, entry, hu, List.drop_succ_cons, List.drop_zero,
      List.append_assoc] using eq
  · simpa only [code, Nat.add_zero, Nat.add_sub_cancel] using hs

#print axioms code_injective
#print axioms locate
end Seven
