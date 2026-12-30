import Sound
import Universality

/-!
# Finite extraction from the marble tape

The output's last A is a nonblank cell. A finite board returning the output
must contain this cell. Thus its right boundary is enough to determine how
many tape symbols to inspect, without first knowing the answer's length.
-/

open FixedNeighbor.SignedReplay

namespace Seven

/-- Read addresses 0 through n − 1 in increasing order. -/
def sample (t : Tape) (n : Nat) : W :=
  List.ofFn fun i : Fin n => t i.val

theorem sample_length (t : Tape) (n : Nat) : (sample t n).length = n :=
  List.length_ofFn

/-- A long enough sample differs from the inscription only by a blank tail. -/
theorem sample_tape (w : W) (n : Nat) (h : w.length ≤ n) :
    sample (tape w) n = w ++ zs (n - w.length) := by
  apply List.ext_getElem
  · rw [sample_length, List.length_append, List.length_replicate]
    omega
  intro i hi hi'
  simp only [sample, List.getElem_ofFn]
  by_cases inside : i < w.length
  · rw [List.getElem_append_left inside]
    exact tape_inside w i inside
  · have tail := Nat.le_of_not_gt inside
    rw [List.getElem_append_right tail, List.getElem_replicate]
    exact tape_outside w i (.inr (by omega))

/-- The zero-extension of a board never creates a nonblank symbol. -/
theorem board_contains {a : Start} {lo hi : Int} {t : Tape}
    (h : BoardResult a lo hi t) (x : Int) (nonblank : t x ≠ 0) :
    lo ≤ x ∧ x ≤ hi := by
  obtain ⟨_, _, _, _, banks, _, rfl⟩ := h
  by_cases inside : lo ≤ x ∧ x ≤ hi
  · exact inside
  · exact False.elim (nonblank (dif_neg inside))

/-- Reading through the right boundary always includes the last A.
    The number of additional blanks depends only on that boundary and
    the inscription length. -/
theorem sample_board {a : Start} {lo hi : Int} {w : W}
    (h : BoardResult a lo hi (tape (w ++ [3]))) :
    ∃ z, sample (tape (w ++ [3])) (hi.toNat + 1) = w ++ [3] ++ zs z := by
  have marker : tape (w ++ [3]) w.length ≠ 0 := by
    rw [tape_focus w 3 []]
    decide
  have right := (board_contains h w.length marker).2
  have fits : (w ++ [3]).length ≤ hi.toNat + 1 := by
    simp only [List.length_append, List.length_cons, List.length_nil]
    omega
  exact ⟨_, sample_tape _ _ fits⟩

#print axioms sample_tape
#print axioms board_contains
#print axioms sample_board

end Seven
