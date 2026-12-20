import Paths

/-!
# Soundness of cut notation

Each elementary Path constructor describes one move of the literal 7 × 4
table. Two positions of the cut may represent q7. Only the position of the
head relative to the cut changes. Absolute tape addresses are preserved.
-/

open FixedNeighbor.SignedReplay

namespace Seven

/-- An inscription starts at address zero and has blank tails in both directions. -/
def tape (w : W) (x : Int) : Sym :=
  if x < 0 then 0 else w[x.toNat]?.getD 0

theorem tape_nat (w : W) (i : Nat) : tape w i = w[i]?.getD 0 := by
  simp [tape, Int.not_lt.mpr (Int.natCast_nonneg i)]

theorem tape_inside (w : W) (i : Nat) (h : i < w.length) : tape w i = w[i] := by
  rw [tape_nat, List.getElem?_eq_getElem h]
  rfl

theorem tape_focus (l : W) (a : Sym) (r : W) :
    tape (l ++ a :: r) l.length = a := by
  rw [tape_nat, List.getElem?_append_right (Nat.le_refl _), Nat.sub_self]
  rfl

theorem tape_outside (w : W) (x : Int) (h : x < 0 ∨ (w.length : Int) ≤ x) :
    tape w x = 0 := by
  rcases h with neg | far
  · exact if_pos neg
  · rw [tape, if_neg (by omega), List.getElem?_eq_none (by omega)]
    rfl

/-- The finite inscription interface used by the capacity theorem. -/
def wordImage (w : W) (x : Int) : Option Sym :=
  if x < 0 then none else w[x.toNat]?

theorem tape_load (w : W) : tape w = load (wordImage w) := by
  funext x
  by_cases neg : x < 0 <;> simp [tape, load, wordImage, neg]

theorem wordImage_finite (w : W) : FiniteImage (wordImage w) 0 (w.length - 1 : Int) := by
  intro x outside
  by_cases neg : x < 0
  · exact if_pos neg
  · rw [wordImage, if_neg neg]
    exact List.getElem?_eq_none (by omega)

/-- A write at the cut updates the focused symbol and no other address. -/
private theorem tape_change (l r : W) (a b : Sym) :
    (fun x : Int => if x = (l.length : Int) then b else tape (l ++ a :: r) x) =
      tape (l ++ b :: r) := by
  funext x
  by_cases atCut : x = (l.length : Int)
  · subst x
    simp [tape_focus]
  rw [if_neg atCut]
  by_cases neg : x < 0
  · exact (tape_outside _ _ (.inl neg)).trans (tape_outside _ _ (.inl neg)).symm
  simp only [tape, if_neg neg]
  by_cases earlier : x.toNat < l.length
  · rw [List.getElem?_append_left earlier, List.getElem?_append_left earlier]
  · have later : l.length ≤ x.toNat := by omega
    rw [List.getElem?_append_right later, List.getElem?_append_right later,
        show x.toNat - l.length = (x.toNat - l.length - 1) + 1 by omega]
    rfl

theorem tape_append_zero (l : W) : tape (l ++ [0]) = tape l := by
  funext x
  by_cases neg : x < 0
  · exact (tape_outside _ _ (.inl neg)).trans (tape_outside _ _ (.inl neg)).symm
  by_cases earlier : x.toNat < l.length
  · simp only [tape, if_neg neg, List.getElem?_append_left earlier]
  by_cases atCut : x = (l.length : Int)
  · subst x
    exact (tape_focus l 0 []).trans (tape_outside l _ (.inr (Int.le_refl _))).symm
  exact (tape_outside _ _ (.inr (by simp; omega))).trans
    (tape_outside _ _ (.inr (by omega))).symm

/-- The seven control indices are zero-based in the source semantics. -/
def Mode.control : Mode → Control
  | .s1 => 0
  | .s2 => 1
  | .s3 => 2
  | .s4 => 3
  | .s5 => 4
  | .s6 => 5
  | .s7 | .turn => 6

/-- The last symbol on the left or the first one on the right may be scanned. -/
def Mode.position (l : W) : Mode → Int
  | .s1 | .s3 | .s4 | .turn => (l.length : Int) - 1
  | .s2 | .s5 | .s6 | .s7 => l.length

def cfg (l : W) (q : Mode) (r : W) : Config :=
  ⟨q.position l, q.control, tape (l ++ r)⟩

/-- A left-scanning q3 at a zero is the table's halt. -/
theorem cfg_halt (l r : W) : instruction (output (cfg (l ++ [0]) .s3 r)) = none := by
  simp [cfg, Mode.position, Mode.control, output, row, tape_focus]
  rfl

/-- Verify a literal transition, then use the tape update lemma to account
    for the complete successor configuration, including both blank tails. -/
private theorem hop (l r : W) (q p : Control) (a b : Sym) (d : Direction)
    (route : instruction (oracle[4 * q.val + a.val]!).1 = some (d, p))
    (symbol : (oracle[4 * q.val + a.val]!).2 = b.val) :
    ∃ n, SourceRun (n + 1) ⟨l.length, q, tape (l ++ a :: r)⟩
      ⟨l.length + motion d, p, tape (l ++ b :: r)⟩ := by
  let c : Config := ⟨l.length, q, tape (l ++ a :: r)⟩
  have index : row c = 4 * q.val + a.val := by simp only [row, c, tape_focus]
  have act : instruction (output c) = some (d, p) := by
    simpa only [output, index] using route
  have data : outputSymbol c = b := by
    apply Fin.ext
    change (oracle[row c]!).2 = b.val
    rw [index, symbol]
  have updated : write c = tape (l ++ b :: r) := by
    unfold write
    rw [data]
    exact tape_change l r a b
  have path := SourceRun.more act (SourceRun.nil _)
  unfold successor at path
  rw [updated] at path
  exact ⟨0, path⟩

private theorem join_runs {m n : Nat} {c d f : Config}
    (a : SourceRun m c d) (b : SourceRun n d f) : SourceRun (m + n) c f := by
  induction a with
  | nil => simpa using b
  | more h _ ih => simpa only [Nat.succ_add] using SourceRun.more h (ih b)

/-- Each cut path executes a positive number of actual table moves. -/
theorem Path.sound {l q r m p s} (h : Path l q r m p s) :
    ∃ n, SourceRun (n + 1) (cfg l q r) (cfg m p s) := by
  induction h with
  | s1_0 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 0 0 0 0 .left rfl rfl
  | s1_1 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 0 0 1 0 .left rfl rfl
  | s1_3 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 0 0 3 2 .left rfl rfl
  | s1_2 l r x =>
    have start : (l.length : Int) + 2 - 1 = l.length + 1 := by omega
    have finish : (l.length : Int) + 1 + -1 = l.length := by omega
    simpa [cfg, Mode.position, Mode.control, motion, start, finish] using
      hop (l ++ [x]) r 0 1 2 2 .left rfl rfl
  | s2_0 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 1 1 0 1 .right rfl rfl
  | s2_2 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 1 1 2 3 .right rfl rfl
  | s2_1 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 1 0 1 0 .left rfl rfl
  | s2_3 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 1 5 3 1 .right rfl rfl
  | s3_1 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 2 2 1 1 .left rfl rfl
  | s3_2 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 2 2 2 3 .left rfl rfl
  | s3_3 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 2 3 3 2 .left rfl rfl
  | s4_1 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 3 3 1 1 .left rfl rfl
  | s4_3 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 3 3 3 2 .left rfl rfl
  | s4_0 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 3 4 0 1 .right rfl rfl
  | s4_2 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 3 6 2 2 .left rfl rfl
  | s5_1 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 4 4 1 1 .right rfl rfl
  | s5_2 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 4 4 2 3 .right rfl rfl
  | s5_3 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 4 4 3 2 .right rfl rfl
  | s5_0 l =>
    simpa [cfg, Mode.position, Mode.control, motion, tape_append_zero] using
      hop l [] 4 2 0 1 .left rfl rfl
  | s6_1 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 5 5 1 1 .right rfl rfl
  | s6_2 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 5 5 2 3 .right rfl rfl
  | s6_3 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 5 5 3 2 .right rfl rfl
  | s6_0 l =>
    simpa [cfg, Mode.position, Mode.control, motion, tape_append_zero] using
      hop l [] 5 2 0 3 .left rfl rfl
  | turn_0 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 6 5 0 1 .right rfl rfl
  | turn_2 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 6 6 2 2 .right rfl rfl
  | s7_1 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 6 6 1 0 .right rfl rfl
  | s7_2 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 6 6 2 2 .right rfl rfl
  | s7_3 l r =>
    simpa [cfg, Mode.position, Mode.control, motion] using
      hop l r 6 1 3 0 .right rfl rfl
  | trans _ _ ih₁ ih₂ =>
    obtain ⟨a, first⟩ := ih₁
    obtain ⟨b, second⟩ := ih₂
    exact ⟨a + 1 + b, join_runs (m := a + 1) (n := b + 1) first second⟩

#print axioms tape_inside
#print axioms tape_outside
#print axioms wordImage_finite
#print axioms cfg_halt
#print axioms Path.sound
end Seven
