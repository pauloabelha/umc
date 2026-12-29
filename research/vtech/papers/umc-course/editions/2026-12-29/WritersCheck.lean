import Examples
import UniversalRead
import Writers

/-! Chapter 11. Check the inscriptions and the complete readout of the two writers.
    The runs themselves are proved in Seven.Examples and Direct.Writers. -/

namespace Chapter11
open Seven Seven.Examples
open Cocke.Examples (writer)

example (b : Bool) : data (writer b) blank =
    3 :: (ys 20 ++ 3 :: (ys 4 ++ 3 :: (ys 28 ++ 3 :: ys 4))) := by
  cases b <;> rfl

example (b : Bool) : (data (writer b) blank).length = 60 := by
  cases b <;> rfl

example : (instructions (writer false)).length = 13351 := by decide +kernel
example : (instructions (writer true)).length = 13605 := by decide +kernel

/-- Read from cell zero for any gap and any sample long enough to cover the block. -/
theorem writer_output (b : Bool) (g k : Nat)
    (long : (body (writer b) (result b) g ++ [3]).length ≤ k) :
    let w := sample (outTape (writer b) (result b) g) k
    readCodes w = some (if b then [18,18,8,8,10,10] else [18,18,8,8]) ∧
    readUniversal w = some (1, true, 0, b.toNat) := by
  dsimp only
  rw [sample_output, sample_tape _ _ long, body, readCodes_ok, readUniversal_ok]
  cases b <;> exact ⟨rfl, rfl⟩

#print axioms writer_output
#print axioms Seven.Examples.two_programs
#print axioms Direct.Writers.two_writers
end Chapter11
