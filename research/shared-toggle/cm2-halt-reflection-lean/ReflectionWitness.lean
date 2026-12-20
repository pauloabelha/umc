import HaltReflection
import Example

namespace UMC.CM2HaltReflection

open UMC.CM2Dispatch
open UMC.CM2Refinement
open UMC.CounterDispatch (physical)

def input : Config := ⟨0,⟨1,1⟩⟩

/-- Feed the literal 406-tick halt to reflection. The theorem retrieves
    an arithmetic run and its two outputs, without receiving that run. -/
theorem aaB_readback : ∃ d path, SourcePath aaB input path d ∧ step aaB d = none ∧ d.regs = ⟨0,1⟩ := by
  have w : Positive ⟨1,1⟩ := by intro r; cases r <;> decide
  have f : Fits ⟨1,1⟩ input := by intro r; cases r <;> decide
  obtain ⟨d,path,source,halt,result,_⟩ := reflectsReadback w f aaB_witness
  exact ⟨d,path,source,halt,result⟩

/-- Neither the model's broken-edge terminal nor a capacity terminal
    may later become halt, even with unlimited extra ticks. -/
example {p : Program} {ticks : Nat} {a b : UMC.CounterDispatch.Banks} {tags more : List Nat} :
    UMC.CM2Dispatch.run p ticks (.stopped .broken a tags) ≠ some (.stopped .halt b more) := by
  intro h
  exact Stop.noConfusion (haltNoSuffix h).2.1

theorem unitOverflow (ticks : Nat) (output : UMC.CounterDispatch.Banks) (tags : List Nat) :
    UMC.CM2Dispatch.run [.inc .a] ticks (init [.inc .a] 0 [true] [false]) ≠
      some (.stopped .halt output tags) := by
  let widths : Widths := ⟨1,1⟩
  let c : Config := ⟨0,⟨1,0⟩⟩
  let w : Words := ⟨[true],[false]⟩
  have positive : Positive widths := by intro r; cases r <;> decide
  have represented : Represents widths c w := by intro r; cases r <;> decide
  exact capacityCannotHalt positive represented (r := .a) rfl rfl

#print axioms aaB_readback
#print axioms unitOverflow

end UMC.CM2HaltReflection
