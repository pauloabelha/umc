import Transfer

/-!
A halting trace on the finite board has a halting source trace.

There is no oracle in the premise. We read an arbitrary trace of primitive
steps that ends in the distinguished halt sink. The one-cell theorem gives a
positive-length certified prefix. Determinism forces that very prefix to
occur, since a trace cannot end early at a sink and then keep moving.
-/

namespace FixedNeighbor.SignedReplay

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

/-- A move preceding an eventual halt cannot take either outward boundary wire. -/
private theorem successor_inside_of_halt {lo hi : Int} {c : Config}
    (fit : Fits lo hi c) (d : Direction) (q : Control)
    {m : Nat} {s t : Store (Address lo hi)}
    (path : Steps (signedWire lo hi) m (routeMove ⟨c.head, fit⟩ d q) s
      (.terminal .halt) t) : Fits lo hi (successor c d q) := by
  cases d with
  | left =>
    by_cases atEdge : c.head = lo
    · change Steps _ _ (left ⟨c.head, fit⟩ q.val) _ _ _ at path
      rw [signed_left_at_bound ⟨c.head, fit⟩ atEdge] at path
      cases path.terminal_only.2.1
    · simp only [Fits, successor, motion] at fit ⊢
      constructor <;> omega
  | right =>
    by_cases atEdge : c.head = hi
    · change Steps _ _ (right ⟨c.head, fit⟩ q.val) _ _ _ at path
      rw [signed_right_at_bound ⟨c.head, fit⟩ atEdge] at path
      cases path.terminal_only.2.1
    · simp only [Fits, successor, motion] at fit ⊢
      constructor <;> omega

/-- No spurious halts. From a ready board, every actual primitive run to halt
    reflects a sequence of legal, in-bounds Minsky moves followed by its halt
    instruction. The store of that same run encodes the final source tape. -/
theorem reflect_halt {lo hi : Int} {c : Config} {s t : Store (Address lo hi)}
    {k : Nat} (fit : Fits lo hi c) (ready : bankMatches c.tape s)
    (run : Steps (signedWire lo hi) k (actualInlet c fit) s (.terminal .halt) t) :
    ∃ n f, Prefix lo hi n c f ∧ instruction (output f) = none ∧ bankMatches f.tape t := by
  induction k using Nat.strongRecOn generalizing c s with
  | ind k ih =>
    obtain ⟨l, positive, _, u, transaction, updated⟩ := signed_source_step c fit s ready
    obtain ⟨m, clocks, tail⟩ := (Within.steps transaction).factor_terminal run
    cases kind : instruction (output c) with
    | none =>
      simp only [kind] at tail
      rw [halt_write c kind, tail.terminal_only.2.2] at updated
      exact ⟨0, c, .nil fit, kind, updated⟩
    | some pair =>
      obtain ⟨d, q⟩ := pair
      simp only [kind] at tail
      have inside := successor_inside_of_halt fit d q tail
      rw [routeMove_inside c fit d q inside] at tail
      obtain ⟨n, f, p, halt, final⟩ := ih m (by omega) inside updated tail
      exact ⟨n + 1, f, .more fit kind p, halt, final⟩

/-- On a fixed interval halt is equivalent to an in-bounds source halt. -/
theorem board_halt_iff {lo hi : Int} {c : Config} {s : Store (Address lo hi)}
    (fit : Fits lo hi c) (ready : bankMatches c.tape s) :
    (∃ k t, Steps (signedWire lo hi) k (actualInlet c fit) s (.terminal .halt) t) ↔
      ∃ n f, Prefix lo hi n c f ∧ instruction (output f) = none := by
  constructor
  · rintro ⟨k, t, path⟩
    obtain ⟨n, f, p, h, _⟩ := reflect_halt fit ready path
    exact ⟨n, f, p, h⟩
  · rintro ⟨n, f, p, h⟩
    obtain ⟨k, _, _, t, path, _⟩ := replay_to_terminal p s ready (.halt h)
    exact ⟨k, t, path⟩

#print axioms reflect_halt
#print axioms board_halt_iff
end FixedNeighbor.SignedReplay
