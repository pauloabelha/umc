import CPUArith
import CPUWordCallSegment
namespace MarbleCore.CPUArith
open PriorArt Certificate Common RippleSeries RippleMeter FullImportCheck
open MarbleCore.CPUFramedSlice MarbleCore.CPUWordCallSegment
open MarbleCore.RegisterFlagWord MarbleCore.QuietSegment OneBarrelReceiptAdapter
set_option maxHeartbeats 1000000
set_option maxRecDepth 50000
theorem arith_body_segment (d : Compact) (q : Projection)
    (checked : checkArith d q=true) (sub : Bool)
    (qd : quietRegion d 0 (wordCircuit 8).sites.length=true)
    (q0 : quietRegion d (group q sub).base (ReadMarker.bank 16).sites.length=true)
    (q1 : quietRegion d ((group q sub).base+96) (ReadMarker.bank 16).sites.length=true)
    (sd : Shared (wordCircuit 8)) (sb : Shared (ReadMarker.bank 16))
    (i : Nat) (hi : i<16) (a b : Operand)
    (between right : List Nat)
    (betweenLen : between.length+2912=(group q sub).base)
    (len : (CPUWordCallSegment.state [] (load 8 a b) between right 16 none none).length=(decode d).sites.length) :
    let g := group q sub
    let m := arithMode sub
    let half := 3+3+wordHalf 8 m a b false+(6*(16-1-i)+1)+5
    let steps := 6+6+wordCost 8 m a b false+(12*(16-1-i)+2)+10
    Segment d
      ⟨port g.base (ReadMarker.callerEntry i),CPUWordCallSegment.state [] (load 8 a b) between right 16 none none⟩ steps
      ⟨⟨rawPosition (if i=15 then -3 else Int.ofNat d.entries[i+1]!),
        CPUWordCallSegment.state [] (load 8 a (resultOperand 8 m a b false)) between right 16 none none⟩,half,half⟩ := by
  dsimp only
  have h := checked
  simp only [checkArith,Bool.and_eq_true] at h
  have shapeData := h.1.1
  have hGroup : groupCheck d q sub=true := by
    cases sub
    · exact h.1.2
    · exact h.2
  let g := group q sub
  let m := arithMode sub
  let f := finalFlag 8 m a b false
  simp only [groupCheck,Bool.and_eq_true,decide_eq_true_eq] at hGroup
  obtain ⟨⟨⟨⟨⟨⟨⟨⟨base,entry⟩,shape0⟩,shape1⟩,end0⟩,end1⟩,nextLen⟩,next⟩,paths⟩ := hGroup
  have b0 : bank0 [] (load 8 a b) between=g.base := by simp only [bank0,List.length_nil,Nat.zero_add,load_count]; change 364*8+between.length=(group q sub).base; omega
  have b1 : bank1 [] (load 8 a b) between 16=g.base+96 := by simp [bank1,b0]
  have endRoute : wordOut q (arithOffset sub+f.toNat)=
      port (if f then g.base+96 else g.base) (ReadMarker.scanEntry 16) := by
    cases hf : f <;> simp <;> assumption
  have hit : (if f then GroupOut g true else GroupOut g false) (3*i+1)=
      port (if f then g.base else g.base+96) (ReadMarker.clearEntry i) := by
    cases f <;> simp [groupHit] <;> rfl
  have rwCost : meter (wordCircuit 8) (wordCost 8 m a b false)
      ⟨entryWord 8 m false,load 8 a b⟩ =
      some ⟨⟨.exit (arithOffset sub+f.toNat),load 8 a (resultOperand 8 m a b false)⟩,
        wordHalf 8 m a b false,wordHalf 8 m a b false⟩ := by
    have z := word_meter 8 8 m a b false
    change meter (wordCircuit 8) (wordCost 8 m a b false) ⟨entryWord 8 m false,load 8 a b⟩ = some ⟨⟨.exit (terminal m f),load 8 a (resultOperand 8 m a b false)⟩,wordHalf 8 m a b false,wordHalf 8 m a b false⟩ at z
    rw [terminal_eq sub f] at z
    exact z
  have z := CPUWordCallSegment.word_call_segment d (wordCircuit 8) (wordOut q) (GroupOut g false) (GroupOut g true)
    [] (load 8 a b) (load 8 a (resultOperand 8 m a b false)) between right
    16 i f (entryWord 8 m false) (wordCost 8 m a b false) (wordHalf 8 m a b false) (arithOffset sub)
    (arithCostPositive sub a b) hi (by rw [load_count]; exact (wordAux_size 8 8).symm) (by simp only [load_count]) len shapeData
    (by rw [b0]; exact shape0) (by rw [b1]; exact shape1) qd (by rw [b0]; exact q0) (by rw [b1]; exact q1) sd sb
    (by rw [b1]; exact groupArm g i false)
    (by change GroupOut g true (3*i+2) = CPUWordCall.port 0 (entryWord 8 m false); rw [groupArm]; change rawPosition (Int.ofNat g.entry) = CPUWordCall.port 0 (entryWord 8 m false); rw [zero_port_word]; exact entry)
    (by rw [b0,b1]; exact endRoute)
    (by rw [b0,b1]; exact hit) rwCost
  have clear : (if f then GroupOut g false else GroupOut g true) (3*i+3)=rawPosition g.next[i]! := by
    cases f <;> simp [groupClear]
  change Segment d ⟨port (bank0 [] (load 8 a b) between) (ReadMarker.callerEntry i), CPUWordCallSegment.state [] (load 8 a b) between right 16 none none⟩ _ _ at z
  rw [b0,clear] at z
  have cont : g.next[i]! = if i=15 then -3 else Int.ofNat d.entries[i+1]! := by
    have eq := List.all_eq_true.mp next i (List.mem_range.mpr hi)
    simpa using eq
  rw [cont] at z
  exact z

#print axioms arith_body_segment
end MarbleCore.CPUArith
