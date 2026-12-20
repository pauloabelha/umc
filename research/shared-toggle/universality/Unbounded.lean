import Reflection

/-!
# One fixed network on the integer line

Every integer carries a copy of the same circuit. Nine public exits connect
to a neighbouring cell, and one connects to the halt sink. Neither the input
nor the duration of a run changes a wire. Only the starting inlet and the
initial bit banks depend on the configuration.

The one-cell frame lemma applies directly with cell type Int. It specifies
the *entire* next bank assignment, even though one transaction touches only
one cell. The result relation below uses just the primitive step function,
the halt sink and two observed bits per bank.
-/

namespace FixedNeighbor.SignedReplay

/-- Fixed connections from public exits to their neighbours. The numerical
    control indices are zero-based. The default catches malformed labels. -/
def lineLinks (x : Int) : Nat → Pos Int Stop
  | 3332 => .inlet (x - 1) inlets[0]!
  | 3333 => .inlet (x - 1) inlets[1]!
  | 3334 => .inlet (x - 1) inlets[2]!
  | 3335 => .inlet (x - 1) inlets[3]!
  | 3336 => .inlet (x - 1) inlets[6]!
  | 3337 => .inlet (x + 1) inlets[1]!
  | 3338 => .inlet (x + 1) inlets[4]!
  | 3339 => .inlet (x + 1) inlets[5]!
  | 3340 => .inlet (x + 1) inlets[6]!
  | 3341 => .terminal .halt
  | _ => .terminal .invalidExit

/-- Every primitive outlet has a fixed destination on the integer line. -/
def lineWire : Wire Int Stop := compile wires lineLinks

/-- The head position and control are carried by the input port. -/
def lineInlet (c : Config) : Pos Int Stop :=
  .inlet c.head inlets[c.control.val]!

/-- Initialize each bank independently from its single symbol. -/
def lineStore (a : Int → Sym) : Store Int := fun x => initial[(a x).val]!

/-- Pointwise tape readout from the two observed bits of each bank. -/
def lineRead (s : Store Int) : Int → Sym := fun x => readSymbol (s x)

/-- The readout recovers any tape, with no restriction on its support. -/
theorem lineRead_store (a : Int → Sym) : lineRead (lineStore a) = a := by
  funext x
  exact readSymbol_initial (a x)

/-- A result on the single fixed network is a finite primitive path ending
    at the halt sink with the requested observable tape. -/
def UnboundedResult (c : Config) (y : Int → Sym) : Prop :=
  ∃ k t, Steps lineWire k (lineInlet c) (lineStore c.tape) (.terminal .halt) t ∧
    lineRead t = y

/-- The ten public connectors implement the displacements and control ports
    specified by the table. Only the proof inspects a table output. -/
private theorem line_connector (c : Config) :
    lineLinks c.head (3332 + output c) =
      match instruction (output c) with
      | none => .terminal .halt
      | some (d, q) => lineInlet (successor c d q) := by
  have h : output c < 10 := (output_bounds (row c) (row_bound c)).1
  generalize output c = e at h ⊢
  have labels : e = 0 ∨ e = 1 ∨ e = 2 ∨ e = 3 ∨ e = 4 ∨
      e = 5 ∨ e = 6 ∨ e = 7 ∨ e = 8 ∨ e = 9 := by omega
  rcases labels with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> rfl

/-- A transaction makes positive progress. Every proper position stays
    inside the scanned cell and the entire assignment is ready at exit. -/
theorem unbounded_transaction (c : Config) :
    ∃ k, 0 < k ∧ k ≤ 1500 ∧
      Within lineWire c.head k (lineInlet c) (lineStore c.tape)
        (match instruction (output c) with
         | none => .terminal .halt
         | some (d, q) => lineInlet (successor c d q))
        (lineStore (write c)) := by
  have ready : lineStore c.tape c.head = initial[row c % 4]! := by
    rw [row_symbol]
    rfl
  have frame := minsky_cell_frame lineWire lineLinks c.head (row c)
    (row_bound c) (lineStore c.tape) (fun _ _ => rfl) ready
  obtain ⟨e, v, entry⟩ : ∃ e v, oracle[row c]! = (e, v) :=
    ⟨_, _, rfl⟩
  have exit : e = output c := by simp [output, entry]
  have symbol : v = (outputSymbol c).val := by simp [outputSymbol, entry]
  rw [entry] at frame
  obtain ⟨k, bound, positive, t, path, localBank, otherBanks⟩ := frame
  have full : t = lineStore (write c) := by
    funext x
    by_cases atHead : x = c.head
    · subst x
      simpa only [lineStore, write, if_pos rfl, symbol] using localBank
    · simpa only [lineStore, write, if_neg atHead] using otherBanks x atHead
  rw [row_control, exit, line_connector, full] at path
  exact ⟨k, positive, bound, path⟩

/-- Concatenate the transactions of any ordinary finite source run on the
    very same line. Both ends are exact ready configurations. -/
theorem unbounded_prefix {n : Nat} {c f : Config} (run : SourceRun n c f) :
    ∃ k, n ≤ k ∧ k ≤ 1500 * n ∧
      Steps lineWire k (lineInlet c) (lineStore c.tape)
        (lineInlet f) (lineStore f.tape) := by
  induction run with
  | nil c => exact ⟨0, by omega, by omega, .nil _ _⟩
  | @more n c f d q kind _ ih =>
    obtain ⟨k, positive, bound, first⟩ := unbounded_transaction c
    simp only [kind] at first
    obtain ⟨m, lower, upper, rest⟩ := ih
    exact ⟨k + m, by omega, by omega, (Within.steps first).append rest⟩

/-- A source halt takes one further transaction after the ordinary moves. -/
theorem unbounded_halt {n : Nat} {c f : Config} (run : SourceRun n c f)
    (halt : instruction (output f) = none) :
    ∃ k, n + 1 ≤ k ∧ k ≤ 1500 * (n + 1) ∧
      Steps lineWire k (lineInlet c) (lineStore c.tape)
        (.terminal .halt) (lineStore f.tape) := by
  obtain ⟨k, lower, upper, path⟩ := unbounded_prefix run
  obtain ⟨m, positive, bound, last⟩ := unbounded_transaction f
  simp only [halt, halt_write f halt] at last
  exact ⟨k + m, by omega, by omega, path.append (Within.steps last)⟩

/-- Conversely, every primitive halt has a source witness with the same
    *complete* bank assignment. Cancel one forced transaction at a time. -/
theorem unbounded_reflect {c : Config} {k : Nat} {t : Store Int}
    (path : Steps lineWire k (lineInlet c) (lineStore c.tape) (.terminal .halt) t) :
    ∃ n f, SourceRun n c f ∧ instruction (output f) = none ∧
      t = lineStore f.tape ∧ n + 1 ≤ k ∧ k ≤ 1500 * (n + 1) := by
  induction k using Nat.strongRecOn generalizing c with
  | ind k ih =>
    obtain ⟨l, positive, bound, first⟩ := unbounded_transaction c
    obtain ⟨m, clocks, tail⟩ := (Within.steps first).factor_terminal path
    cases kind : instruction (output c) with
    | none =>
      simp only [kind, halt_write c kind] at tail
      obtain ⟨zero, _, same⟩ := tail.terminal_only
      exact ⟨0, c, .nil c, kind, same.symm, by omega, by omega⟩
    | some pair =>
      obtain ⟨d, q⟩ := pair
      simp only [kind] at tail
      obtain ⟨n, f, run, halt, same, lower, upper⟩ :=
        ih m (by omega) (c := successor c d q) tail
      exact ⟨n + 1, f, .more kind run, halt, same, by omega, by omega⟩

/-- Equality of partial tape results for arbitrary initial configurations.
    The quantifier on the input follows the choice of a single fixed network. -/
theorem unbounded_tape (c : Config) (y : Int → Sym) :
    (∃ n f, SourceRun n c f ∧ instruction (output f) = none ∧ f.tape = y) ↔
      UnboundedResult c y := by
  constructor
  · rintro ⟨n, f, run, halt, rfl⟩
    obtain ⟨k, _, _, path⟩ := unbounded_halt run halt
    exact ⟨k, lineStore f.tape, path, lineRead_store f.tape⟩
  · rintro ⟨k, t, path, readout⟩
    obtain ⟨n, f, run, halt, rfl, _, _⟩ := unbounded_reflect path
    exact ⟨n, f, run, halt, (lineRead_store f.tape).symm.trans readout⟩

/-- A primitive trace has a prefix of every shorter length. -/
private theorem take_steps [DecidableEq Cell] {wire : Wire Cell Terminal}
    {k : Nat} {p q : Pos Cell Terminal} {s t : Store Cell}
    (path : Steps wire k p s q t) {m : Nat} (bound : m ≤ k) :
    ∃ r u, Steps wire m p s r u := by
  induction path generalizing m with
  | nil =>
    have zero : m = 0 := by omega
    subst m
    exact ⟨_, _, .nil _ _⟩
  | more first _ ih =>
    cases m with
    | zero => exact ⟨_, _, .nil _ _⟩
    | succ m =>
      obtain ⟨r, u, rest⟩ := ih (m := m) (by omega)
      exact ⟨r, u, .more first rest⟩

/-- The table prescribes another move whenever its halt row is absent. -/
private theorem source_continues (c : Config)
    (live : ¬ ∃ n f, SourceRun n c f ∧ instruction (output f) = none)
    (m : Nat) : ∃ f, SourceRun m c f := by
  induction m generalizing c with
  | zero => exact ⟨c, .nil c⟩
  | succ m ih =>
    cases kind : instruction (output c) with
    | none => exact False.elim (live ⟨0, c, .nil c, kind⟩)
    | some pair =>
      obtain ⟨d, q⟩ := pair
      have next : ¬ ∃ n f, SourceRun n (successor c d q) f ∧ instruction (output f) = none := by
        rintro ⟨n, f, run, halt⟩
        exact live ⟨n + 1, f, .more kind run, halt⟩
      obtain ⟨f, run⟩ := ih _ next
      exact ⟨f, .more kind run⟩

/-- Divergence is preserved and reflected. Since the primitive step is a
    partial function, all finite paths from the same state agree up to
    the shorter length. No other terminal can fake a nonhalting computation. -/
theorem source_nonhalting_iff_arbitrarily_long_traces (c : Config) :
    (¬ ∃ n f, SourceRun n c f ∧ instruction (output f) = none) ↔
      ∀ k, ∃ p t, Steps lineWire k (lineInlet c) (lineStore c.tape) p t := by
  constructor
  · intro live k
    obtain ⟨f, run⟩ := source_continues c live k
    obtain ⟨m, lower, _, path⟩ := unbounded_prefix run
    exact take_steps path lower
  · intro always
    rintro ⟨n, f, run, halt⟩
    obtain ⟨k, _, _, path⟩ := unbounded_halt run halt
    obtain ⟨_, _, longer⟩ := always (k + 1)
    obtain ⟨_, clocks, _⟩ := longer.factor_terminal path
    omega

#print axioms unbounded_transaction
#print axioms unbounded_prefix
#print axioms unbounded_halt
#print axioms unbounded_reflect
#print axioms unbounded_tape
#print axioms source_nonhalting_iff_arbitrarily_long_traces

end FixedNeighbor.SignedReplay
