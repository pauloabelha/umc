import CPUArithSuccessor
import Marbly8UniformBase

namespace MarbleCore.CPUArith
open PriorArt Certificate Common RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.Marbly8Fetch
open MarbleCore.Marbly8Uniform MarbleCore.Marbly8JMP

theorem arith_honesty_progress {d : Compact} {l : Layout} {q : Projection} {sub : Bool}
    {f : FetchProof} (h : arithInstructionCheck d l q sub f=true)
    (canonicalCheck : checkCanonical d l=true) (shape : checkArith d q=true)
    (ready : arithReadyCheck l q=true) (suffix : arithSuffixCheck l=true)
    (quiet : arithmeticQuietCheck d q sub=true)
    {rom : Array Word} {s : State} (legal : Legal rom s f.pc)
    (op : rom[f.pc]!.op=f.op) :
    HonestyProgress d l rom s f.pc := by
  have good := h
  simp only [arithInstructionCheck,Bool.and_eq_true,decide_eq_true_eq] at good
  have hop : rom[f.pc]!.op=arithOpcode sub := op.trans good.1.1.1.2
  have legalCopy := legal
  obtain ⟨_,_,hpc,pcBound,hfault,ha,hb,_,_,_,_,_⟩ := legalCopy
  have dest : architecturalPosition d (step rom[f.pc]! s)=arithFinish d f.pc := by
    cases sub <;> simp only [step,hop,arithOpcode,if_true] <;> by_cases p : f.pc=15 <;>
      simp [arithFinish,architecturalPosition,outcome,hpc,hfault,p,pcPosition,rawPosition]
  have result := exact_arithmetic_instruction h canonicalCheck shape ready suffix quiet rom s op ha hb
  dsimp only at result
  unfold HonestyProgress
  dsimp only
  rw [representation_pc legal]
  have dst : representation d l rom (step rom[f.pc]! s)=
      ⟨arithFinish d f.pc,(canonical l rom (step rom[f.pc]! s)).toList⟩ := by simp [representation,dest]
  rw [dst]
  exact ⟨_,_,_, result.1,result.2⟩

#print axioms arith_honesty_progress
end MarbleCore.CPUArith
