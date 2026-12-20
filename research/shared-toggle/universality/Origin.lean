import Universality

/-!
# A common starting port

Translate the entire inscription, including its finite support and the tape
head. The scanned symbol is unchanged. Each write and move commutes with the
translation, so the two runs have the same length and translated output.
Choosing the negative of the initial head position places the head at zero.
-/

open FixedNeighbor.SignedReplay
namespace Seven

/-- Shift each symbol from x to x + d. -/
def shift (d : Int) (t : Tape) : Tape := fun x => t (x - d)

/-- Shift a bounded inscription and its head, preserving the control. -/
def translate (d : Int) (a : Start) : Start where
  image := fun x => a.image (x - d)
  lo := a.lo + d
  hi := a.hi + d
  support := by
    intro x hx
    exact a.support (x - d) (hx.imp (fun h => by omega) (fun h => by omega))
  head := a.head + d
  control := a.control

theorem translate_head (d : Int) (a : Start) :
    (translate d a).head = a.head + d := rfl

theorem translate_control (d : Int) (a : Start) :
    (translate d a).control = a.control := rfl

theorem translate_tape (d : Int) (a : Start) :
    (translate d a).config.tape = shift d a.config.tape := rfl

theorem shift_cancel (d : Int) (t : Tape) : shift (-d) (shift d t) = t := by
  funext x
  change t (x - -d - d) = t x
  rw [show x - -d - d = x by omega]

private def rebase (d : Int) (c : Config) : Config :=
  ⟨c.head + d, c.control, shift d c.tape⟩

private theorem rebase_cancel (d : Int) (c : Config) :
    rebase (-d) (rebase d c) = c := by
  simp only [rebase, shift_cancel, Int.add_neg_cancel_right]

/-- The control index and the scanned symbol select the same table row. -/
private theorem same_row (d : Int) (c : Config) : row (rebase d c) = row c := by
  simp only [row, rebase, shift, Int.add_sub_cancel]

private theorem same_output (d : Int) (c : Config) : output (rebase d c) = output c := by
  unfold output
  rw [same_row]

private theorem shifted_write (d : Int) (c : Config) :
    write (rebase d c) = shift d (write c) := by
  have same : outputSymbol (rebase d c) = outputSymbol c := by
    apply Fin.ext
    simp only [outputSymbol, same_row]
  funext x
  have hit : x = c.head + d ↔ x - d = c.head := by
    constructor <;> intro h <;> omega
  simp only [write, same]
  simp only [rebase, shift, hit, write]

private theorem shifted_move (d : Int) (c : Config) (dir : Direction) (q : Control) :
    successor (rebase d c) dir q = rebase d (successor c dir q) := by
  unfold successor
  rw [shifted_write]
  change Config.mk (c.head + d + motion dir) q _ = Config.mk (c.head + motion dir + d) q _
  rw [show c.head + d + motion dir = c.head + motion dir + d by omega]

/-- The same displacement works at every intermediate configuration. -/
private theorem shifted_run (d : Int) {n : Nat} {c f : Config} (run : SourceRun n c f) :
    SourceRun n (rebase d c) (rebase d f) := by
  induction run with
  | nil => exact .nil _
  | @more n c f dir q kind _ ih =>
    refine .more (d := dir) (q := q) ?_ ?_
    · rw [same_output, kind]
    · rw [shifted_move]
      exact ih

/-- Recentring a launch preserves and reflects each exact tape result. -/
theorem shift_result (d : Int) (a : Start) (y : Tape) :
    TableResult (translate d a) (shift d y) ↔ TableResult a y := by
  constructor
  · rintro ⟨n, f, run, stop, out⟩
    change SourceRun n (rebase d a.config) f at run
    have back := shifted_run (-d) run
    rw [rebase_cancel] at back
    refine ⟨n, rebase (-d) f, back, ?_, ?_⟩
    · rw [same_output, stop]
    · change shift (-d) f.tape = y
      rw [out, shift_cancel]
  · rintro ⟨n, f, run, stop, rfl⟩
    refine ⟨n, rebase d f, shifted_run d run, ?_, rfl⟩
    rw [same_output, stop]

/-- Undo the shift on an arbitrary output, before applying any decoder. -/
theorem unshift_result (d : Int) (a : Start) (t : Tape) :
    TableResult (translate d a) t ↔ TableResult a (shift (-d) t) := by
  have cancel : shift d (shift (-d) t) = t := by
    simpa only [Int.neg_neg] using shift_cancel (-d) t
  simpa only [cancel] using shift_result d a (shift (-d) t)

#print axioms shift_cancel
#print axioms shift_result
#print axioms unshift_result
end Seven
