import Capacity

/-!
# Halting tape transfer for the ideal Universal Marble Computer

The reference is the literal seven-state table in Fixture.lean. A source run
counts ordinary moves. Its halt transaction takes one additional visit to a
cell. This module supplies a concrete readout of the resulting bit banks.
It makes no assumption about a compiler from arbitrary Turing machines.
-/

namespace FixedNeighbor.SignedReplay

/-- Sites 0 and 322 store the high and low bits of a ready symbol.
    The numerical order of symbols in the checked graph is 0, y, 1, A. -/
def readSymbol (b : Bank) : Sym :=
  if b.read 1024 0 then
    if b.read 1024 322 then 3 else 2
  else
    if b.read 1024 322 then 1 else 0

/-- Reading the actual bits in each of the four ready banks recovers its symbol. -/
theorem readSymbol_initial (a : Sym) : readSymbol initial[a.val]! = a := by
  obtain ⟨i, hi⟩ := a
  have h : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 := by omega
  rcases h with rfl | rfl | rfl | rfl <;> rfl

/-- Extend the observable contents of the board by blank symbols on either side. -/
def readTape {lo hi : Int} (t : Store (Address lo hi)) (x : Int) : Sym :=
  if h : lo ≤ x ∧ x ≤ hi then readSymbol (t ⟨x, h⟩) else 0

/-- The unique halt row preserves the scanned symbol. -/
private theorem halt_row (n : Nat) (hn : n < 28) :
    (instruction (oracle[n]!).1).isNone = true → (oracle[n]!).2 = n % 4 := by
  have rows :
      n = 0 ∨ n = 1 ∨ n = 2 ∨ n = 3 ∨ n = 4 ∨ n = 5 ∨ n = 6 ∨ n = 7 ∨
      n = 8 ∨ n = 9 ∨ n = 10 ∨ n = 11 ∨ n = 12 ∨ n = 13 ∨ n = 14 ∨ n = 15 ∨
      n = 16 ∨ n = 17 ∨ n = 18 ∨ n = 19 ∨ n = 20 ∨ n = 21 ∨ n = 22 ∨ n = 23 ∨
      n = 24 ∨ n = 25 ∨ n = 26 ∨ n = 27 := by omega
  rcases rows with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl |
    rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl |
    rfl | rfl | rfl | rfl | rfl | rfl <;> decide +kernel

/-- The terminal transaction leaves the whole source tape unchanged. -/
theorem halt_write (f : Config) (halt : instruction (output f) = none) :
    write f = f.tape := by
  have empty : (instruction (output f)).isNone = true := by rw [halt]; rfl
  have same : outputSymbol f = f.tape f.head :=
    Fin.ext ((halt_row (row f) (row_bound f) empty).trans (row_symbol f))
  funext x
  by_cases h : x = f.head
  · subst x
    simpa [write] using same
  · simp [write, h]

/-- A source prefix whose heads fit on the board never writes outside it. -/
theorem Prefix.off_board {lo hi : Int} {n : Nat} {c f : Config}
    (p : Prefix lo hi n c f) (x : Int) (outside : x < lo ∨ hi < x) :
    f.tape x = c.tape x := by
  induction p with
  | nil => rfl
  | @more n c f d q inside _ _ ih =>
    have ne : x ≠ c.head := by
      unfold Fits at inside
      omega
    exact ih.trans (show write c x = c.tape x from if_neg ne)

/-- On the board, two bits per cell determine the tape. Off the board, the
    inscription and every write are confined to the chosen interval. -/
theorem readTape_after_prefix {lo hi inLo inHi : Int} {n : Nat} {c f : Config}
    (p : Prefix lo hi n c f) (image : Int → Option Sym)
    (encoded : c.tape = load image) (support : FiniteImage image inLo inHi)
    (leftFits : lo ≤ inLo) (rightFits : inHi ≤ hi)
    (t : Store (Address lo hi)) (ready : bankMatches f.tape t) :
    readTape t = f.tape := by
  funext x
  by_cases h : lo ≤ x ∧ x ≤ hi
  · rw [readTape, dif_pos h, ready ⟨x, h⟩, readSymbol_initial]
  · have outside : x < lo ∨ hi < x := by
      by_cases hx : lo ≤ x
      · exact Or.inr (Int.lt_of_not_ge (fun h' => h ⟨hx, h'⟩))
      · exact Or.inl (Int.lt_of_not_ge hx)
    have blank : x < inLo ∨ inHi < x :=
      outside.imp (fun a => Int.lt_of_lt_of_le a leftFits)
        (fun a => Int.lt_of_le_of_lt rightFits a)
    rw [readTape, dif_neg h, p.off_board x outside, encoded]
    simp [load, support x blank]

/-- Every finitely inscribed source run that halts admits a sufficient interval.
    Every board containing that interval, initialized from the same inscription,
    reaches the designated halt sink and yields the entire final source tape.
    The interval may depend on the run. It need not be known at launch. -/
theorem halt_transfer {n : Nat} {c f : Config} {inLo inHi : Int}
    (run : SourceRun n c f) (halt : instruction (output f) = none)
    (image : Int → Option Sym) (encoded : c.tape = load image)
    (support : FiniteImage image inLo inHi) :
    ∃ low high : Int, low ≤ inLo ∧ inHi ≤ high ∧
      ∀ lo hi : Int, lo ≤ low → high ≤ hi →
        ∃ fit : Fits lo hi c, ∃ k : Nat, n + 1 ≤ k ∧ k ≤ 1500 * (n + 1) ∧
          ∃ t : Store (Address lo hi),
            Steps (signedWire lo hi) k (actualInlet c fit) (initStore (load image))
              (.terminal .halt) t ∧ bankMatches f.tape t ∧ readTape t = f.tape := by
  obtain ⟨low, high, hl, hr, _, small, _⟩ :=
    finite_prefix_with_inscription run image encoded support
  refine ⟨low, high, hl, hr, ?_⟩
  intro lo hi l r
  have p := small.weaken l r
  have ready : bankMatches c.tape (initStore (lo := lo) (hi := hi) (load image)) := by
    rw [encoded]
    exact initialized _
  obtain ⟨k, hk, hmax, t, path, finalBank⟩ :=
    replay_to_terminal p _ ready (TerminalSpec.halt halt)
  rw [halt_write f halt] at finalBank
  exact ⟨p.start, k, hk, hmax, t, path, finalBank,
    readTape_after_prefix p image encoded support (Int.le_trans l hl)
      (Int.le_trans hr r) t finalBank⟩

#print axioms readSymbol_initial
#print axioms halt_write
#print axioms readTape_after_prefix
#print axioms halt_transfer

end FixedNeighbor.SignedReplay
