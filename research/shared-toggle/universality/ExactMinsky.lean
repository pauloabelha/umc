import Finish
import Origin
import Window

/-!
# Arbitrary binary machines on one fixed line

The marble starts at q7 in cell zero. Put the table to its left and the
data to its right. The number of states and every entry of the interpreted
machine affect only this finite inscription. In particular, the two gaps
in the proof below are measured quantities, never parameters of the wiring.
-/
open FixedNeighbor.SignedReplay
namespace Seven
variable {n : Nat} (M : Cocke.Machine n)

def Halts (c f : Cocke.Config n) : Prop :=
  ∃ k, Cocke.Trace M k c f ∧ M f.state f.read = none

/-- A path ending at a halt row must include every forced prefix.
    This decreases the remaining number of *table* steps, even if an
    interpreted program returns to its initial configuration. -/
private theorem cancel {c d f : Config} {a b : Nat} (p : SourceRun a c d)
    (run : SourceRun b c f) (stop : instruction (output f) = none) :
    ∃ r, b = a + r ∧ SourceRun r d f := by
  induction p generalizing b with
  | nil => exact ⟨_, (Nat.zero_add _).symm, run⟩
  | more act _ ih =>
    cases run with
    | nil => rw [stop] at act; cases act
    | more next tail =>
      rw [act] at next
      obtain ⟨rfl,rfl⟩ := Prod.mk.inj (Option.some.inj next)
      obtain ⟨r, eq, rest⟩ := ih tail
      exact ⟨r, by rw [eq, Nat.succ_add], rest⟩

theorem reflect_program {c : Cocke.Config n} {g k : Nat} {t : Config}
    (p : SourceRun k (atWord (Cocke.compiler M) (Cocke.word c) g) t)
    (stop : instruction (output t) = none) : ∃ f, Halts M c f := by
  induction k using Nat.strongRecOn generalizing c g with
  | ind k ih =>
    cases act : M c.state c.read with
    | none => exact ⟨c, 0, .nil _, act⟩
    | some a =>
      obtain ⟨m, tag⟩ := Cocke.macro_step act
      obtain ⟨h, b, lower, span⟩ := interpret _ tag g
      obtain ⟨r, clock, rest⟩ := cancel span p stop
      obtain ⟨f, j, trace, halt⟩ := ih r (by omega) rest
      exact ⟨f, j+1, .more act trace, halt⟩

def instructions := book (Cocke.compiler M)
def data (c : Cocke.Config n) := items (Cocke.compiler M) (Cocke.word c)
def text (c : Cocke.Config n) : W := instructions M ++ data M c

private def raw (c : Cocke.Config n) : Start where
  image := wordImage (text M c)
  lo := 0
  hi := (text M c).length - 1
  support := wordImage_finite _
  head := (instructions M).length
  control := 6

/-- The only machine-dependent input to the ideal network. -/
def encode (c : Cocke.Config n) : Start := translate (-((instructions M).length : Int)) (raw M c)

theorem same_inlet (c : Cocke.Config n) :
    (encode M c).head = 0 ∧ (encode M c).control = 6 := by
  rw [encode, translate_head]
  exact ⟨by simp only [raw]; omega, rfl⟩

private theorem raw_start (c : Cocke.Config n) : (raw M c).config = launch M c := by
  unfold launch atWord cfg
  rw [show book (Cocke.compiler M) ++ zs 0 = instructions M by
    simp [instructions,zs], tape_load]
  rfl

/-- All terminals have a marker. This includes a completely blank simulated tape. -/
def body (f : Cocke.Config n) (g : Nat) : W :=
  zs g ++ [1,3] ++ items (Cocke.compiler M) (Cocke.paired (Cocke.payload f))

def outTape (f : Cocke.Config n) (g : Nat) : Tape :=
  shift (-((instructions M).length : Int)) (tape (answer M f g ++ [3]))

theorem writes_answer {c f : Cocke.Config n} (run : Halts M c f) :
    ∃ g, TableResult (encode M c) (outTape M f g) := by
  obtain ⟨_, p, stop⟩ := run
  obtain ⟨g, m, t, path, terminal, out⟩ := run_to_answer M p stop
  refine ⟨g, (shift_result _ _ _).mpr ⟨m, t, ?_, terminal, out⟩⟩
  rw [raw_start]
  exact path

/-- Reflection is independent of the output parser. -/
theorem reads_answer {c : Cocke.Config n} {y : Tape} (res : TableResult (encode M c) y) :
    ∃ f g, Halts M c f ∧ y = outTape M f g := by
  obtain ⟨_, t, p, stop, _⟩ := (unshift_result _ _ _).mp res
  rw [raw_start] at p
  obtain ⟨f, h⟩ := reflect_program M p stop
  obtain ⟨g, good⟩ := writes_answer M h
  obtain ⟨_, _, left⟩ := (exact_tape _ _).mp res
  obtain ⟨_, _, right⟩ := (exact_tape _ _).mp good
  exact ⟨f, g, h, boards_agree left right⟩

/-- The program occupies negative addresses. The same observation
    procedure will work from zero for *every* program and input. -/
theorem output_at (f : Cocke.Config n) (g i : Nat) :
    outTape M f g i = tape (body M f g ++ [3]) i := by
  have format : answer M f g ++ [3] = instructions M ++ (body M f g ++ [3]) := by
    simp only [answer, instructions, body, List.append_assoc]
  rw [outTape, format, shift, show (i : Int) - -((instructions M).length : Int) =
    ((↑((instructions M).length + i) : Int)) by omega, tape_nat, tape_nat,
    List.getElem?_append_right (Nat.le_add_right _ _), Nat.add_sub_cancel_left]

theorem sample_output (f : Cocke.Config n) (g k : Nat) :
    sample (outTape M f g) k = sample (tape (body M f g ++ [3])) k := by
  unfold sample
  exact congrArg List.ofFn (funext fun i => output_at M f g i.val)

theorem table_domain (c : Cocke.Config n) :
    (∃ f, Halts M c f) ↔ ∃ y, TableResult (encode M c) y := by
  constructor
  · rintro ⟨_, run⟩
    obtain ⟨_, res⟩ := writes_answer M run
    exact ⟨_, res⟩
  · rintro ⟨_, res⟩
    obtain ⟨_, _, h, _⟩ := reads_answer M res
    exact ⟨_, h⟩

#print axioms same_inlet
#print axioms reflect_program
#print axioms writes_answer
#print axioms reads_answer
#print axioms output_at
#print axioms table_domain
end Seven
