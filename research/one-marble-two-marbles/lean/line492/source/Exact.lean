import Transfer
import Reflection

/-!
# Exact input/output correspondence for the finite boards

The marble relation quantifies over an actual trace of primitive steps.
No reference trace occurs in its definition. A board must contain the initial
head and the complete finite inscription. Output means the zero-extended tape
decoded from the final bit banks. The reference machine is the pinned table.
-/

namespace FixedNeighbor.SignedReplay

/-- A finite inscription carries explicit bounds on its support. -/
structure Inscription where
  image : Int → Option Sym
  lo : Int
  hi : Int
  support : FiniteImage image lo hi

/-- Supply a starting head position and control state as well as a tape. -/
structure Start extends Inscription where
  head : Int
  control : Control

def Start.config (a : Start) : Config := ⟨a.head, a.control, load a.image⟩

abbrev Tape := Int → Sym

/-- Exact tape result of the reference table, including its halt test. -/
def TableResult (a : Start) (y : Tape) : Prop :=
  ∃ n f, SourceRun n a.config f ∧ instruction (output f) = none ∧ f.tape = y

/-- Only the initial encoding, raw primitive motion and direct final readout
    occur on the board side. Neither overflow port counts as a halt. -/
def BoardResult (a : Start) (lo hi : Int) (y : Tape) : Prop :=
  lo ≤ a.lo ∧ a.hi ≤ hi ∧
  ∃ fit : Fits lo hi a.config, ∃ k : Nat, ∃ t : Store (Address lo hi),
    Steps (signedWire lo hi) k (actualInlet a.config fit) (initStore (load a.image))
      (.terminal .halt) t ∧ readTape t = y

def SomeBoard (a : Start) (y : Tape) : Prop :=
  ∃ lo hi, BoardResult a lo hi y

def AllLarger (a : Start) (y : Tape) : Prop :=
  ∃ l h : Int, ∀ lo hi : Int, lo ≤ l → h ≤ hi → BoardResult a lo hi y

theorem Prefix.to_source {lo hi : Int} {n : Nat} {c f : Config}
    (p : Prefix lo hi n c f) : SourceRun n c f := by
  induction p with
  | nil => exact .nil _
  | more _ kind _ ih => exact .more kind ih

theorem TableResult.all_larger {a : Start} {y : Tape}
    (result : TableResult a y) : AllLarger a y := by
  obtain ⟨n, f, run, halt, rfl⟩ := result
  obtain ⟨l, h, lfit, hfit, each⟩ := halt_transfer run halt a.image rfl a.support
  refine ⟨l, h, ?_⟩
  intro lo hi left right
  obtain ⟨fit, k, _, _, t, path, _, readout⟩ := each lo hi left right
  exact ⟨Int.le_trans left lfit, Int.le_trans hfit right, fit, k, t, path, readout⟩

theorem AllLarger.some_board {a : Start} {y : Tape}
    (result : AllLarger a y) : SomeBoard a y := by
  obtain ⟨l, h, each⟩ := result
  exact ⟨l, h, each l h (Int.le_refl _) (Int.le_refl _)⟩

theorem SomeBoard.table_result {a : Start} {y : Tape}
    (result : SomeBoard a y) : TableResult a y := by
  obtain ⟨lo, hi, left, right, fit, k, t, path, readout⟩ := result
  obtain ⟨n, f, p, stop, banks⟩ := reflect_halt fit (initialized _) path
  have tape := readTape_after_prefix p a.image rfl a.support left right t banks
  exact ⟨n, f, p.to_source, stop, tape.symm.trans readout⟩

/-- Equivalence of partial input/output relations, valid for every finite
    inscription, initial head and control, and every candidate result tape. -/
theorem exact_tape (a : Start) (y : Tape) :
    TableResult a y ↔ SomeBoard a y :=
  ⟨fun h => h.all_larger.some_board, SomeBoard.table_result⟩

/-- A successful result persists upon all sufficiently large extensions.
    This does not assert a computable a priori bound on the required size. -/
theorem stable_tape (a : Start) (y : Tape) :
    SomeBoard a y ↔ AllLarger a y :=
  ⟨fun h => h.table_result.all_larger, AllLarger.some_board⟩

#print axioms exact_tape
#print axioms stable_tape
end FixedNeighbor.SignedReplay
