import CPUArithSegment
import CPUArithValue
import Dispatcher

namespace MarbleCore.CPUArith
open PriorArt Certificate Common RippleMeter FullImportCheck OneBarrelReceiptAdapter
open MarbleCore.RegisterFlagWord MarbleCore.Marbly8Checked MarbleCore.Marbly8Fetch MarbleCore.ROMPath
open MarbleCore.CPUWordCallSegment MarbleCore.Dispatcher MarbleCore.QuietSegment

def arithOpcode (sub : Bool) : Nat := if sub then 14 else 3
def arithFinish (d : Compact) (i : Nat) : Certificate.Position :=
  rawPosition (if i=15 then -3 else Int.ofNat d.entries[i+1]!)

def arithInstructionCheck (d : Compact) (l : Layout) (proj : Projection) (sub : Bool) (f : FetchProof) : Bool :=
  fetchCheck d l f &&
  decide (f.op=arithOpcode sub) &&
  decide (f.pc<16) &&
  decide (rawPosition f.target=port (group proj sub).base (ReadMarker.callerEntry f.pc)) &&
  cpuBoundary d ⟨arithFinish d f.pc,[]⟩

def arithmeticQuietCheck (d : Compact) (proj : Projection) (sub : Bool) : Bool :=
  quietRegion d 0 (wordCircuit 8).sites.length &&
  quietRegion d (group proj sub).base (ReadMarker.bank 16).sites.length &&
  quietRegion d ((group proj sub).base+96) (ReadMarker.bank 16).sites.length &&
  sharedCheck (wordCircuit 8) && sharedCheck (ReadMarker.bank 16)

theorem arithmetic_instruction (d : Compact) (l : Layout) (proj : Projection) (sub : Bool)
    (f : FetchProof) (h : arithInstructionCheck d l proj sub f=true)
    (shape : checkArith d proj=true) (quiet : arithmeticQuietCheck d proj sub=true)
    (a b : Operand) (between right : List Nat)
    (betweenLen : between.length+2912=(group proj sub).base)
    (len : (state [] (load 8 a b) between right 16 none none).length=(decode d).sites.length)
    (rd : readyPath (state [] (load 8 a b) between right 16 none none) f.readers) :
    let m := arithMode sub
    let steps := 32+(6+6+wordCost 8 m a b false+(12*(16-1-f.pc)+2)+10)
    let half := 16+(3+3+wordHalf 8 m a b false+(6*(16-1-f.pc)+1)+5)
    let s : Config := ⟨rawPosition (Int.ofNat d.entries[f.pc]!),state [] (load 8 a b) between right 16 none none⟩
    let t : Config := ⟨arithFinish d f.pc,state [] (load 8 a (resultOperand 8 m a b false)) between right 16 none none⟩
    FirstExit (Certificate.advance (decode d)) (fun z => cpuBoundary d z=true) s t steps ∧
      meter (decode d) steps s=some ⟨t,half,half⟩ := by
  dsimp only
  simp only [arithInstructionCheck,Bool.and_eq_true,decide_eq_true_eq] at h
  simp only [arithmeticQuietCheck,Bool.and_eq_true] at quiet
  have seg := arith_body_segment d proj shape sub quiet.1.1.1.1 quiet.1.1.1.2 quiet.1.1.2
    (sharedCheck_sound quiet.1.2) (sharedCheck_sound quiet.2) f.pc h.1.1.2 a b between right betweenLen len
  dsimp only at seg
  change Segment d ⟨port (group proj sub).base (ReadMarker.callerEntry f.pc), _⟩ _ _ at seg
  rw [←h.1.2] at seg
  have finish : cpuBoundary d ⟨rawPosition (if f.pc=15 then -3 else Int.ofNat d.entries[f.pc+1]!),
      state [] (load 8 a (resultOperand 8 (arithMode sub) a b false)) between right 16 none none⟩=true := by
    simpa only [cpuBoundary,checkpoint,arithFinish] using h.2
  exact dispatch h.1.1.1.1 len rd seg finish

#print axioms arithmetic_instruction
end MarbleCore.CPUArith
