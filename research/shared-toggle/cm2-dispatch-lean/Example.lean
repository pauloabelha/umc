import Checkpoint

namespace UMC.CM2Dispatch

open UMC.CounterDispatch
open UMC.CounterLimbs

/-- Two callers of the same physical A.DEC inlet. Instruction 0 is
    invoked twice before instruction 1; no alternation assumption. -/
def aaB : Program := [.dec .a 0,.dec .a 1]

theorem aaB_first :
    run aaB 122 (init aaB 0 [true] [true]) =
      some (init aaB 0 [false] [true]) := by
  exact firstRealizes (decInstruction aaB 0 0 .a (physical [true]) [true] rfl (by decide) (by decide)).1

theorem aaB_second :
    run aaB 120 (init aaB 0 [false] [true]) =
      some (init aaB 1 [false] [true]) := by
  exact firstRealizes (zeroInstruction aaB 0 0 .a (physical [true]) [false] rfl (by decide) rfl)

theorem aaB_last :
    run aaB 164 (init aaB 1 [false] [true]) =
      some (.stopped .halt ⟨physical [false],physical [true]⟩ (clearTags 2)) := by
  exact firstRealizes (zeroInstruction aaB 1 1 .a (physical [true]) [false] rfl (by decide) rfl)

set_option maxRecDepth 5000 in
theorem aaB_witness :
    run aaB 406 (init aaB 0 [true] [true]) =
      some (.stopped .halt ⟨physical [false],physical [true]⟩ (clearTags 2)) :=
  chain (chain aaB_first aaB_second) aaB_last

#print axioms aaB_witness

end UMC.CM2Dispatch
