import CompilerBridge
import FractionCM2Result
import HaltReflection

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

/-- Acceptance means a genuine halt, not leaving executable code due
    to capacity or a fault. This is a relation over finite board widths. -/
def HaltsWith (table : List FractionLayout.F) (x : Nat)
    (out : CM2Refinement.Registers Nat) : Prop :=
  let p := program table
  let s := input table x
  ∃ (width : CM2Refinement.Widths) (ticks : Nat) (actual : CounterDispatch.Banks)
      (tags : List Nat), CM2Refinement.Positive width ∧ CM2Refinement.Fits width s ∧
    CM2Dispatch.run p ticks (CM2Dispatch.init p s.pc
      (CM2Refinement.digits width.a s.regs.a) (CM2Refinement.digits width.b s.regs.b)) =
      some (.stopped .halt actual tags) ∧
    out = ⟨CM2HaltReflection.decode actual.a, CM2HaltReflection.decode actual.b⟩

theorem haltIff (table : List FractionLayout.F) (x y : Nat) :
    HaltsWith table x ⟨y,0⟩ ↔
      ∃ n, FractionProgram.iter (FractionPriority.refStep table) n (.ready x) = .halt y := by
  unfold HaltsWith
  rw [← CM2HaltReflection.familyHaltIff]
  constructor
  · rintro ⟨dest,path,walk,serr,data⟩
    have mapping := CompilerBridge.ticksOfPath (FractionLayout.machine table) walk
      (FractionLayout.start table x) rfl
    let stopped := CM2Lower.iter (CM2Lower.tgtStep (FractionLayout.machine table))
      path.length (FractionLayout.start table x)
    have hs : CM2Lower.targetHalted (FractionLayout.machine table) stopped := by
      apply (CompilerBridge.halt _ _).1
      rwa [mapping]
    have hw : stopped.word = ⟨y,0⟩ := by
      have ha := congrArg CM2Refinement.Registers.a
        ((congrArg CM2Refinement.Config.regs mapping).trans data)
      have hb := congrArg CM2Refinement.Registers.b
        ((congrArg CM2Refinement.Config.regs mapping).trans data)
      change stopped.word.a = y at ha
      change stopped.word.b = 0 at hb
      cases eq : stopped.word with
      | mk a b =>
        rw [eq] at ha hb
        cases ha
        cases hb
        rfl
    obtain ⟨n,z,trace,equal⟩ := (FractionLayout.resultIff table x ⟨y,0⟩).1
      ⟨path.length,hs,hw⟩
    have yz : y = z := congrArg CM2Lower.Word.a equal
    exact ⟨n,by simpa [yz] using trace⟩
  · rintro ⟨n,trace⟩
    obtain ⟨k,stopped,output⟩ :=
      (FractionLayout.resultIff table x ⟨y,0⟩).2 ⟨n,y,trace,rfl⟩
    obtain ⟨path,hpath⟩ := CompilerBridge.pathOfTicks
      (FractionLayout.machine table) k (FractionLayout.start table x)
    have hrefHalt := (CompilerBridge.halt _ _).2 stopped
    refine ⟨_,path,hpath,hrefHalt,?_⟩
    simp [CompilerBridge.config,output]

#print axioms haltIff
end UMC.FractionBoard
