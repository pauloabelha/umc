import CompilerBridge
import FractionLayout

namespace UMC.WorkedFraction

open UMC

set_option maxRecDepth 8000 in
theorem halfStops :
    CM2Lower.iter (CM2Lower.tgtStep FractionLayout.exCode)
      211 FractionLayout.exStart = ⟨60, ⟨3, 0⟩⟩ := rfl

/-- A complete worked path from the compiled list [1/2] to the halt of
    the ideal board. No claim about three-dimensional placement follows. -/
theorem halfOnIdealBoard :
    let p := CompilerBridge.program FractionLayout.exCode
    let init := CompilerBridge.config FractionLayout.exStart
    ∃ (width : CM2Refinement.Widths) (out : CM2Refinement.Words) (n : Nat),
      CM2Refinement.Positive width ∧
      CM2Dispatch.run p n
        (CM2Refinement.observe p init (CM2Refinement.encode width init)) =
        some (.stopped .halt out.banks (CM2Dispatch.clearTags p.length)) ∧
      CounterLimbs.value out.a = 3 ∧ CounterLimbs.value out.b = 0 := by
  obtain ⟨path, hpath⟩ :=
    CompilerBridge.pathOfTicks FractionLayout.exCode 211 FractionLayout.exStart
  rw [halfStops] at hpath
  have outside : CM2Lower.targetHalted FractionLayout.exCode ⟨60, ⟨3, 0⟩⟩ := by
    change FractionLayout.exCode.length ≤ 60
    decide
  have stopped := (CompilerBridge.halt FractionLayout.exCode ⟨60, ⟨3, 0⟩⟩).2 outside
  obtain ⟨width, out, n, pos, _, run, stored⟩ :=
    CM2Refinement.finiteHaltingTrace hpath stopped
  exact ⟨width, out, n, pos, run, (stored .a).2, (stored .b).2⟩

#print axioms halfStops
#print axioms halfOnIdealBoard
end UMC.WorkedFraction
