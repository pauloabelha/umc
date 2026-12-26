import Std

/-! First-occurrence milestone monitor for an isolated rocker visit.
These events are projections of a trace, not the physical dynamics. In
particular the readiness event may be emitted only by an independent,
sound readiness test. No timing or physical-refinement theorem is claimed. -/
namespace UMC.Mechanics.RockerOrder

inductive Event where
  | divider | departure | board | departureAndBoard | zero | exit | ready
  deriving DecidableEq, Repr

inductive Phase where
  | entry | afterDivider | afterDeparture | afterBoard | afterBoth
  | afterZero | afterExit | complete
  deriving DecidableEq, Repr

def step : Phase → Event → Option Phase
  | .entry, .divider => some .afterDivider
  | .afterDivider, .departure => some .afterDeparture
  | .afterDivider, .board => some .afterBoard
  | .afterDivider, .departureAndBoard => some .afterBoth
  | .afterDeparture, .board => some .afterBoth
  | .afterBoard, .departure => some .afterBoth
  | .afterBoth, .zero => some .afterZero
  | .afterZero, .exit => some .afterExit
  | .afterExit, .ready => some .complete
  | _, _ => none

def run : Phase → List Event → Option Phase
  | p, [] => some p
  | p, e :: es => match step p e with
    | none => none
    | some q => run q es

/-- Complete allowed suffixes, stated independently of the transition fold. -/
def language : Phase → List (List Event)
  | .entry => [[.divider,.departure,.board,.zero,.exit,.ready],
                [.divider,.board,.departure,.zero,.exit,.ready],
                [.divider,.departureAndBoard,.zero,.exit,.ready]]
  | .afterDivider => [[.departure,.board,.zero,.exit,.ready],
                       [.board,.departure,.zero,.exit,.ready],
                       [.departureAndBoard,.zero,.exit,.ready]]
  | .afterDeparture => [[.board,.zero,.exit,.ready]]
  | .afterBoard => [[.departure,.zero,.exit,.ready]]
  | .afterBoth => [[.zero,.exit,.ready]]
  | .afterZero => [[.exit,.ready]]
  | .afterExit => [[.ready]]
  | .complete => [[]]

theorem run_iff_suffix (p : Phase) (es : List Event) :
    run p es = some .complete ↔ es ∈ language p := by
  induction es generalizing p with
  | nil => cases p <;> simp [run, language]
  | cons e es ih =>
    cases p <;> cases e <;> simp [run, step, language, ih]

theorem accepts_three_orders (es : List Event) :
    run .entry es = some .complete ↔
    es = [.divider,.departure,.board,.zero,.exit,.ready] ∨
    es = [.divider,.board,.departure,.zero,.exit,.ready] ∨
    es = [.divider,.departureAndBoard,.zero,.exit,.ready] := by
  rw [run_iff_suffix]
  simp [language]

theorem run_append (p : Phase) (a b : List Event) :
    run p (a ++ b) = (run p a).bind (fun q => run q b) := by
  induction a generalizing p with
  | nil => rfl
  | cons e es ih =>
    simp only [List.cons_append, run]
    cases step p e with
    | none => rfl
    | some q => exact ih q

/-- The three archived prefix shapes all stop at the same non-ready phase. -/
theorem exit_prefixes :
    run .entry [.divider,.departure,.board,.zero,.exit] = some .afterExit ∧
    run .entry [.divider,.board,.departure,.zero,.exit] = some .afterExit ∧
    run .entry [.divider,.departureAndBoard,.zero,.exit] = some .afterExit := by decide

theorem cannot_count_exit_as_ready (es : List Event)
    (h : run .entry es = some .afterExit) :
    run .entry es ≠ some .complete ∧
    run .entry (es ++ [.ready]) = some .complete := by
  constructor
  · simp [h]
  · rw [run_append, h]
    rfl

#print axioms run_iff_suffix
#print axioms accepts_three_orders
#print axioms run_append
#print axioms exit_prefixes
#print axioms cannot_count_exit_as_ready

end UMC.Mechanics.RockerOrder
