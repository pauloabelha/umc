import CompilerBridge
import FractionCM2Result

namespace UMC.FractionBoard

open UMC

def program (table : List FractionLayout.F) : CM2Dispatch.Program :=
  CompilerBridge.program (FractionLayout.machine table)

def input (table : List FractionLayout.F) (x : Nat) : CM2Refinement.Config :=
  CompilerBridge.config (FractionLayout.start table x)

/-- Compile any fixed positive fraction table once. For every canonical
    input whose reference computation halts, enough limbs give an ideal
    board run with the exact output and zero scratch register. -/
theorem realizesHalt (table : List FractionLayout.F) (x y : Nat)
    (h : ∃ s, FractionProgram.iter (FractionPriority.refStep table) s (.ready x) = .halt y) :
    let p := program table
    let init := input table x
    ∃ (width : CM2Refinement.Widths) (out : CM2Refinement.Words) (n : Nat),
      CM2Refinement.Positive width ∧
      CM2Dispatch.run p n
        (CM2Refinement.observe p init (CM2Refinement.encode width init)) =
        some (.stopped .halt out.banks (CM2Dispatch.clearTags p.length)) ∧
      CounterLimbs.value out.a = y ∧ CounterLimbs.value out.b = 0 := by
  obtain ⟨s,hs⟩ := h
  obtain ⟨ticks,stopped,output⟩ :=
    (FractionLayout.resultIff table x ⟨y,0⟩).2 ⟨s,y,hs,rfl⟩
  obtain ⟨path,hpath⟩ := CompilerBridge.pathOfTicks
    (FractionLayout.machine table) ticks (FractionLayout.start table x)
  have hrefHalt := (CompilerBridge.halt _ _).2 stopped
  obtain ⟨width,out,n,pos,_,run,stored⟩ :=
    CM2Refinement.finiteHaltingTrace hpath hrefHalt
  refine ⟨width,out,n,pos,run,?_,?_⟩
  · simpa [CM2Refinement.Registers.get, CompilerBridge.config, output] using (stored .a).2
  · simpa [CM2Refinement.Registers.get, CompilerBridge.config, output] using (stored .b).2

#print axioms realizesHalt
end UMC.FractionBoard
