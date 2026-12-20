import Exact
import Unbounded

/-!
# One marble, seven states

The equality below is between input/output relations. On the machine side
the result comes from the final tape of the seven-state transition table.
On the marble side we inspect two sites per cell after an actual halt.

The argument has a useful finite consequence. Even two boards with different
left and right boundaries must agree whenever both halt. Enlarge them to a
common interval and use determinism there. No bound on the running time and
no prior choice of a universal tape size are needed.

The last two results separate the semantic and effectiveness obligations.
The universality of the particular seven-state table is an external theorem.
-/

namespace FixedNeighbor.SignedReplay

variable {a : Start} {x y : Tape} {l h lo hi : Int}

/-- The finite and infinite boards share the same interpretation of an input. -/
theorem unbounded_exact (a : Start) (y : Tape) :
    TableResult a y ↔ UnboundedResult a.config y :=
  unbounded_tape a.config y

/-- Every specific successful board remains successful under extension.
    Reflect its trace, enlarge the interval, and replay the same source moves. -/
theorem BoardResult.extend (result : BoardResult a l h y)
    (left : lo ≤ l) (right : h ≤ hi) : BoardResult a lo hi y := by
  obtain ⟨hl, hr, fit, _, t, path, rfl⟩ := result
  obtain ⟨n, f, p, halt, banks⟩ := reflect_halt fit (initialized _) path
  have old := readTape_after_prefix p a.image rfl a.support hl hr t banks
  have bigger := p.weaken left right
  have hl' := Int.le_trans left hl
  have hr' := Int.le_trans hr right
  obtain ⟨k, _, _, u, steps, endBanks⟩ :=
    replay_to_terminal bigger _ (initialized _) (.halt halt)
  rw [halt_write f halt] at endBanks
  have fresh := readTape_after_prefix bigger a.image rfl a.support hl' hr' u endBanks
  exact ⟨hl', hr', bigger.start, k, u, steps, fresh.trans old.symm⟩

/-- From a common start, a trace ending at a sink has no proper extension. -/
theorem BoardResult.unique (r : BoardResult a lo hi x) (s : BoardResult a lo hi y) :
    x = y := by
  obtain ⟨_, _, _, _, _, p, rfl⟩ := r
  obtain ⟨_, _, _, _, _, q, rfl⟩ := s
  obtain ⟨_, _, tail⟩ := p.factor_terminal q
  exact congrArg readTape tail.terminal_only.2.2

/-- The boards may overlap without either one containing the other. -/
theorem boards_agree {l' h' : Int} (r : BoardResult a l h x)
    (s : BoardResult a l' h' y) : x = y :=
  (r.extend (Int.min_le_left l l') (Int.le_max_left h h')).unique
    (s.extend (Int.min_le_right l l') (Int.le_max_right h h'))

/-- Exact simulation, reflection of halting, and sufficiency of finite space.
    All four predicates are defined independently of a compiler for source programs. -/
theorem main_theorem (a : Start) (y : Tape) :
    (TableResult a y ↔ UnboundedResult a.config y) ∧
    (UnboundedResult a.config y ↔ SomeBoard a y) ∧
    (SomeBoard a y ↔ AllLarger a y) :=
  ⟨unbounded_exact a y, (unbounded_exact a y).symm.trans (exact_tape a y),
    stable_tape a y⟩

/-- A correct representation for Minsky's machine works on the infinite wire
    network with exactly the same input and output maps. This is conditional
    on correctness of those maps. Their effectiveness is a separate obligation. -/
theorem reuse_encoding {Program Input Output : Type}
    (encode : Program → Input → Start) (decode : Tape → Output → Prop)
    (computes : Program → Input → Output → Prop)
    (simulation : ∀ p i z, computes p i z ↔ ∃ t, TableResult (encode p i) t ∧ decode t z)
    (p : Program) (i : Input) (z : Output) :
    computes p i z ↔ ∃ t, UnboundedResult (encode p i).config t ∧ decode t z := by
  rw [simulation]
  exact exists_congr fun t => and_congr_left' (unbounded_exact (encode p i) t)

/-!
## A decoder cannot hide a spurious halt

An equality between *decoded* answers alone would let a decoder reject a
malformed tape and thereby conceal a halt. We therefore require two clauses.
The first identifies the domain of termination before any decoding. The
second specifies all the answers on each tape that is actually returned.
-/

/-- Read the fixed integer line with the same type of input as a finite board. -/
def LineResult (a : Start) : Tape → Prop := UnboundedResult a.config

/-- Semantic correctness of an interpreter, independent of resource bounds.
    A proof that the two representation maps are effective must be supplied
    separately when this definition is used to establish universality. -/
def Realizes {Program Input Output : Type}
    (run : Start → Tape → Prop) (encode : Program → Input → Start)
    (decode : Tape → Output → Prop) (computes : Program → Input → Output → Prop) : Prop :=
  ∀ p x,
    ((∃ t, run (encode p x) t) ↔ ∃ z, computes p x z) ∧
    ∀ t, run (encode p x) t → ∀ z, decode t z ↔ computes p x z

/-- For a *fixed* representation, any of the four devices can replace any
    other. The equality is established before supplying a source language. -/
theorem same_interpreter {Program Input Output : Type}
    (encode : Program → Input → Start) (decode : Tape → Output → Prop)
    (computes : Program → Input → Output → Prop) :
    let correct := fun run => Realizes run encode decode computes
    (correct TableResult ↔ correct LineResult) ∧
    (correct LineResult ↔ correct SomeBoard) ∧
    (correct SomeBoard ↔ correct AllLarger) := by
  have line : TableResult = LineResult :=
    funext fun a => funext fun t => propext (main_theorem a t).1
  have finite : LineResult = SomeBoard :=
    funext fun a => funext fun t => propext (main_theorem a t).2.1
  have stable : SomeBoard = AllLarger :=
    funext fun a => funext fun t => propext (main_theorem a t).2.2
  rw [line, finite, stable]
  exact ⟨Iff.rfl, Iff.rfl, Iff.rfl⟩

#print axioms BoardResult.extend
#print axioms boards_agree
#print axioms main_theorem
#print axioms reuse_encoding
#print axioms same_interpreter
end FixedNeighbor.SignedReplay
