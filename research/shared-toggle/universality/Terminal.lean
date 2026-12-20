import Unbounded

/-!
# The terminal sweep of the seven-state machine

If the head enters the first A of A A w 0 in q7, with w any word over y and A,
the machine halts on the leading zero of 0 y w A. Its surrounding tape is
arbitrary. Controls q1 through q7 are represented by 0 through 6. The four
symbols 0, y, 1, A are represented by 0, 1, 2, 3.
-/

namespace FixedNeighbor.SignedReplay.TerminalSweep

abbrev Tape := Int → Sym

/-- Replace one symbol, leaving all other addresses intact. -/
def put (t : Tape) (i : Int) (a : Sym) : Tape := fun x => if x = i then a else t x

/-- The next n symbols, starting at j, form a word over y and A. -/
def Word (t : Tape) (j : Int) (n : Nat) : Prop :=
  ∀ x : Int, j ≤ x → x < j + n → t x = 1 ∨ t x = 3

/-- The rightward scan in q6 changes A to 1 and preserves y. -/
def mark (a : Sym) : Sym := if a = 3 then 2 else a

private theorem chain {m n : Nat} {c d f : Config}
    (a : SourceRun m c d) (b : SourceRun n d f) : SourceRun (m + n) c f := by
  induction a with
  | nil => simpa using b
  | more h _ ih => simpa only [Nat.succ_add] using SourceRun.more h (ih b)

/-- A one-move certificate checked against the actual reference table. -/
private theorem move {t : Tape} {i : Int} {a : Sym} (q : Control)
    (b : Sym) (d : Direction) (r : Control) (scan : t i = a)
    (route : instruction (oracle[4 * q.val + a.val]!).1 = some (d, r))
    (symbol : (oracle[4 * q.val + a.val]!).2 = b.val) :
    SourceRun 1 ⟨i, q, t⟩ ⟨i + motion d, r, put t i b⟩ := by
  let c : Config := ⟨i, q, t⟩
  have index : row c = 4 * q.val + a.val := by simp only [c, row, scan]
  have act : instruction (output c) = some (d, r) := by
    simpa only [output, index] using route
  have data : outputSymbol c = b := by
    apply Fin.ext
    change (oracle[row c]!).2 = b.val
    rw [index, symbol]
  have updated : write c = put t i b := by
    funext x
    simp only [write, data, c, put]
  have path := SourceRun.more act (SourceRun.nil _)
  unfold successor at path
  rw [updated] at path
  exact path

/-- Scan outward to the blank, replace it with A, then retrace the word.
    Each induction step encloses the shorter sweep between a mark and its
    inverse. No assumption is made about what lies outside the interval. -/
theorem sweep {t : Tape} {j : Int} {n : Nat} (word : Word t j n)
    (blank : t (j + n) = 0) :
    SourceRun (2 * n + 1) ⟨j, 5, t⟩ ⟨j - 1, 2, put t (j + n) 3⟩ := by
  induction n generalizing t j with
  | zero =>
    rw [show j + ↑(0 : Nat) = j by omega] at blank ⊢
    exact move 5 3 .left 2 blank rfl rfl
  | succ n ih =>
    let u := put t j (mark (t j))
    let endPos := j + 1 + (n : Int)
    have far : endPos ≠ j := by unfold endPos; omega
    have start := word j (Int.le_refl j) (by omega)
    have out : SourceRun 1 ⟨j, 5, t⟩ ⟨j + 1, 5, u⟩ := by
      unfold u
      rcases start with h | h
      · rw [h]
        exact move 5 (mark 1) .right 5 h rfl rfl
      · rw [h]
        exact move 5 (mark 3) .right 5 h rfl rfl
    have inner : Word u (j + 1) n := by
      intro x lower upper
      have diff : x ≠ j := by omega
      simp only [u, put, if_neg diff]
      exact word x (by omega) (by omega)
    have last : u endPos = 0 := by
      rw [show u endPos = t endPos from if_neg far]
      exact (congrArg t (show endPos = j + ↑(n+1) by unfold endPos; omega)).trans blank
    have mid := ih inner last
    rw [show j + 1 - 1 = j by omega] at mid
    let v := put u endPos 3
    have atHead : v j = mark (t j) := by
      simp [v, put, Ne.symm far, u]
    have back : SourceRun 1 ⟨j, 2, v⟩ ⟨j - 1, 2, put v j (t j)⟩ := by
      rcases start with h | h
      · rw [h] at atHead ⊢
        exact move 2 1 .left 2 atHead rfl rfl
      · rw [h] at atHead ⊢
        exact move 2 3 .left 2 atHead rfl rfl
    have restored : put v j (t j) = put t endPos 3 := by
      funext x
      by_cases hx : x = j
      · subst x
        simp [put, Ne.symm far]
      · simp only [put, v, u, if_neg hx]
    rw [restored] at back
    rw [show 2 * (n + 1) + 1 = 1 + (2 * n + 1) + 1 by omega,
      show j + ↑(n+1) = endPos by unfold endPos; omega]
    exact chain (chain out mid) back

/-- The tape contains A A w 0 at i, where w has n letters drawn from y and A. -/
structure Window (t : Tape) (i : Int) (n : Nat) : Prop where
  first : t i = 3
  second : t (i + 1) = 3
  middle : Word t (i + 2) n
  stop : t (i + 2 + n) = 0

/-- Exactly three single-site replacements turn A A w 0 into 0 y w A. -/
def finished (t : Tape) (i : Int) (n : Nat) : Tape :=
  put (put (put t i 0) (i + 1) 1) (i + 2 + n) 3

theorem preserved {t : Tape} {i x : Int} {n : Nat}
    (h₀ : x ≠ i) (h₁ : x ≠ i + 1) (h₂ : x ≠ i + 2 + n) :
    finished t i n x = t x := by
  simp [finished, put, h₀, h₁, h₂]

/-- Start in q7 on the first A. After exactly 2n + 4 ordinary moves the
    head returns to i in q3 scanning zero, the unique halt instruction. -/
theorem terminal_run {t : Tape} {i : Int} {n : Nat} (w : Window t i n) :
    SourceRun (2 * n + 4) ⟨i, 6, t⟩ ⟨i, 2, finished t i n⟩ ∧
    instruction (output ⟨i, 2, finished t i n⟩) = none := by
  let u := put t i 0
  let v := put u (i + 1) 1
  have first : SourceRun 1 ⟨i, 6, t⟩ ⟨i + 1, 1, u⟩ :=
    move 6 0 .right 1 w.first rfl rfl
  have readA : u (i + 1) = 3 := by
    simp [u, put, show i + 1 ≠ i by omega, w.second]
  have second := move 1 1 .right 5 readA rfl rfl
  change SourceRun 1 ⟨i + 1, 1, u⟩ ⟨i + 1 + 1, 5, v⟩ at second
  rw [show i + 1 + 1 = i + 2 by omega] at second
  have tail (x : Int) (hx : i + 2 ≤ x) : v x = t x := by
    simp [v, u, put, show x ≠ i + 1 by omega, show x ≠ i by omega]
  have word : Word v (i + 2) n := by
    intro x lo hi
    rw [tail x lo]
    exact w.middle x lo hi
  have middle := sweep word ((tail _ (by omega : i + 2 ≤ i + 2 + n)).trans w.stop)
  rw [show i + 2 - 1 = i + 1 by omega] at middle
  have readY : finished t i n (i + 1) = 1 := by
    simp [finished, put, show i + 1 ≠ i + 2 + n by omega]
  have last := move 2 1 .left 2 readY rfl rfl
  have unchanged : put (finished t i n) (i + 1) 1 = finished t i n := by
    funext x
    by_cases h : x = i + 1
    · subst x
      simp [put, readY]
    · simp [put, h]
  rw [unchanged, show i + 1 + motion .left = i by simp only [motion]; omega] at last
  constructor
  · rw [show 2 * n + 4 = 1 + 1 + (2 * n + 1) + 1 by omega]
    exact chain (chain (chain first second) middle) last
  · have readZero : finished t i n i = 0 := by
      simp [finished, put, show i ≠ i + 2 + n by omega, show i ≠ i + 1 by omega]
    simp only [output, row, readZero]
    rfl

/-- On the fixed, unbounded ideal network, count the extra halt transaction.
    The final stored banks and their two-bit readout both match the specification. -/
theorem terminal_marble {t : Tape} {i : Int} {n : Nat} (w : Window t i n) :
    ∃ k, 2 * n + 5 ≤ k ∧ k ≤ 1500 * (2 * n + 5) ∧
      Steps lineWire k (lineInlet ⟨i, 6, t⟩) (lineStore t)
        (.terminal .halt) (lineStore (finished t i n)) ∧
      lineRead (lineStore (finished t i n)) = finished t i n := by
  obtain ⟨run, halt⟩ := terminal_run w
  obtain ⟨k, lower, upper, path⟩ := unbounded_halt run halt
  exact ⟨k, lower, upper, path, lineRead_store _⟩

#print axioms sweep
#print axioms preserved
#print axioms terminal_run
#print axioms terminal_marble

end FixedNeighbor.SignedReplay.TerminalSweep
