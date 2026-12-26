import CPUArithReady
import CPUArithInstruction

namespace MarbleCore.CPUArith
open PriorArt Certificate Common RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.RegisterFlagWord
open MarbleCore.Marbly8Fetch MarbleCore.ROMPath MarbleCore.CPUWordCallSegment
open MarbleCore.Dispatcher MarbleCore.QuietSegment

theorem readyPath_of_mem (s : List Nat) (rs : List Reader)
    (h : ∀ r ∈ rs, (s.drop r.base).take 4=MarbleCore.ROMReader.localState r.bit) :
    readyPath s rs := by
  induction rs with
  | nil => trivial
  | cons r rest ih =>
    exact ⟨h r (by simp),ih (by intro a ha; exact h a (by simp [ha]))⟩

theorem fetch_ready {d : Compact} {l : Layout} {f : FetchProof}
    (canonicalCheck : checkCanonical d l=true) (fetch : fetchCheck d l f=true)
    (rom : Array Word) (s : State) (op : rom[f.pc]!.op=f.op) :
    readyPath (canonical l rom s).toList f.readers := by
  apply readyPath_of_mem
  intro r hr
  obtain ⟨j,hj,eq⟩ := List.mem_iff_getElem.mp hr
  have hj' : j<f.readers.zipIdx.length := by simpa using hj
  have mem := List.getElem_mem hj'
  rw [List.getElem_zipIdx,eq] at mem
  simp only [Nat.zero_add] at mem
  simp only [fetchCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at fetch
  have a := List.all_eq_true.mp fetch.1.2 (r,j) mem
  simp only [Bool.and_eq_true,beq_iff_eq] at a
  rw [a.2,←op]
  exact op_reader_ready canonicalCheck a.1 rom s

theorem arith_canonical_frame {d : Compact} {l : Layout} {q : Projection} {sub : Bool}
    (canonicalCheck : checkCanonical d l=true) (shape : checkArith d q=true)
    (ready : arithReadyCheck l q=true) (rom : Array Word) (s : State) :
    ∃ between right,
      between.length+2912=(group q sub).base ∧
      (canonical l rom s).toList=state [] (load 8 (operandFrom s.a) (operandFrom s.b)) between right 16 none none := by
  let xs := (canonical l rom s).toList
  let base := (group q sub).base
  have len := canonical_length canonicalCheck rom s
  have hs := shape
  simp only [checkArith,Bool.and_eq_true] at hs
  have hc : groupCheck d q sub=true := by cases sub; exact hs.1.2; exact hs.2
  simp only [groupCheck,Bool.and_eq_true,decide_eq_true_eq] at hc
  have baseMin := hc.1.1.1.1.1.1.1.1
  have gcheck : groupCheck d q sub=true := by cases sub; exact hs.1.2; exact hs.2
  simp only [groupCheck,Bool.and_eq_true,decide_eq_true_eq] at gcheck
  have hs1 := gcheck.1.1.1.1.1.2
  simp only [MarbleCore.CPUFramedSlice.shapeCheck,Bool.and_eq_true,decide_eq_true_eq] at hs1
  have baseMax : base+192≤xs.length := by
    change base+192≤(canonical l rom s).toList.length
    rw [len]
    have h := hs1.1
    simp [ReadMarker.bank,ReadMarker.bank_length] at h
    simp [decode]
    omega
  have hr := arith_ready l q ready sub rom s
  have hp : (arithPlan 8 0).length=2912 := by
    have h := congrArg List.length (arith_plan_map 8 0 rom s)
    simpa only [List.length_map,load_count] using h
  rw [hp] at hr
  let tail := xs.drop 2912
  let gap := base-2912
  have eqB : 2912+gap=base := by dsimp [gap,base]; omega
  have hmid : (tail.drop gap).take 192=ReadMarker.store 16 none++ReadMarker.store 16 none := by
    simp only [tail,List.drop_drop,eqB]
    exact hr.2
  refine ⟨tail.take gap,(tail.drop gap).drop 192,?_,?_⟩
  · simp [tail,gap,base]
    omega
  · change xs = _ 
    have a := (List.take_append_drop 2912 xs).symm
    rw [hr.1] at a
    have b := (List.take_append_drop gap tail).symm
    have c := (List.take_append_drop 192 (tail.drop gap)).symm
    rw [hmid] at c
    rw [c] at b
    change xs=load 8 (operandFrom s.a) (operandFrom s.b)++tail at a
    rw [b] at a
    simpa [state,List.append_assoc] using a

theorem canonical_arithmetic_instruction {d : Compact} {l : Layout} {q : Projection} {sub : Bool}
    {f : FetchProof} (h : arithInstructionCheck d l q sub f=true)
    (canonicalCheck : checkCanonical d l=true) (shape : checkArith d q=true)
    (ready : arithReadyCheck l q=true) (quiet : arithmeticQuietCheck d q sub=true)
    (rom : Array Word) (s : State) (op : rom[f.pc]!.op=f.op) :
    let a := operandFrom s.a
    let b := operandFrom s.b
    let m := arithMode sub
    let steps := 32+(6+6+wordCost 8 m a b false+(12*(16-1-f.pc)+2)+10)
    let half := 16+(3+3+wordHalf 8 m a b false+(6*(16-1-f.pc)+1)+5)
    let start : Config := ⟨rawPosition (Int.ofNat d.entries[f.pc]!), (canonical l rom s).toList⟩
    let finish : Config := ⟨arithFinish d f.pc,
      load 8 a (resultOperand 8 m a b false) ++ (canonical l rom s).toList.drop 2912⟩
    FirstExit (Certificate.advance (decode d)) (fun z => cpuBoundary d z=true) start finish steps ∧
      meter (decode d) steps start=some ⟨finish,half,half⟩ := by
  dsimp only
  obtain ⟨between,right,betweenLen,frame⟩ := arith_canonical_frame (sub:=sub) canonicalCheck shape ready rom s
  have fetch := h
  simp only [arithInstructionCheck,Bool.and_eq_true,decide_eq_true_eq] at fetch
  have rd := fetch_ready canonicalCheck fetch.1.1.1.1 rom s op
  rw [frame] at rd
  have len := canonical_length canonicalCheck rom s
  rw [frame] at len
  have res := arithmetic_instruction d l q sub f h shape quiet (operandFrom s.a) (operandFrom s.b)
    between right betweenLen len rd
  dsimp only at res
  rw [frame]
  simpa [state,List.append_assoc,load_count] using res

#print axioms canonical_arithmetic_instruction
#print axioms fetch_ready
#print axioms arith_canonical_frame
end MarbleCore.CPUArith
