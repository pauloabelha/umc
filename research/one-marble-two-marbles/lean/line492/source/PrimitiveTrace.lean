import Neighbor

/-! Consecutive primitive paths, independent of any compiler or machine. -/
namespace FixedNeighbor.SignedReplay

/-- Actual consecutive primitive steps, not observation ticks. -/
inductive Steps [DecidableEq Cell] (wire : Wire Cell Terminal) :
    Nat → Pos Cell Terminal → Store Cell → Pos Cell Terminal → Store Cell → Prop
  | nil (p s) : Steps wire 0 p s p s
  | more {n p s p₁ s₁ p₂ s₂} :
      step wire p s = some (p₁,s₁) → Steps wire n p₁ s₁ p₂ s₂ →
      Steps wire (n+1) p s p₂ s₂

theorem Steps.append [DecidableEq Cell] {wire : Wire Cell Terminal}
    {k l p s q t r u} (x : Steps wire k p s q t) (y : Steps wire l q t r u) :
    Steps wire (k+l) p s r u := by
  induction x with
  | nil => simpa using y
  | more move _ rest =>
    simpa [Nat.succ_add] using Steps.more move (rest y)

/-- Any primitive path out of a terminal has length zero and preserves its store. -/
theorem Steps.terminal_only [DecidableEq Cell] {wire : Wire Cell Terminal}
    {n : Nat} {a b : Terminal} {s t : Store Cell}
    (path : Steps wire n (.terminal a) s (.terminal b) t) :
    n = 0 ∧ a = b ∧ s = t := by
  cases path with
  | nil => exact ⟨rfl, rfl, rfl⟩
  | more move _ => simp [step] at move

/-- Cancel a certified path from a path to a sink with the same initial state.
    A separate length comparison is unnecessary because sinks have no successor. -/
theorem Steps.factor_terminal [DecidableEq Cell] {wire : Wire Cell Terminal}
    {k n : Nat} {p q : Pos Cell Terminal} {s u t : Store Cell} {z : Terminal}
    (part : Steps wire k p s q u)
    (whole : Steps wire n p s (.terminal z) t) :
    ∃ m, n = k + m ∧ Steps wire m q u (.terminal z) t := by
  induction part generalizing n with
  | nil => exact ⟨n, (Nat.zero_add n).symm, whole⟩
  | more first _ ih =>
    cases whole with
    | nil => simp [step] at first
    | more other rest =>
      rw [first] at other
      obtain ⟨rfl, rfl⟩ := Prod.mk.inj (Option.some.inj other)
      obtain ⟨m, clocks, path⟩ := ih rest
      exact ⟨m, by omega, path⟩

end FixedNeighbor.SignedReplay
