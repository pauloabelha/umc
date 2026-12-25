import CPUWordCall
import RegisterFlagWordSpec
import RegisterFlagWordNative

set_option maxHeartbeats 1000000
set_option maxRecDepth 50000
namespace MarbleCore.CPUArith
open PriorArt Certificate Common RippleSeries RippleMeter FullImportCheck
open MarbleCore.CPUFramedSlice MarbleCore.CPUWordCall
open MarbleCore.RegisterFlagWord

structure ProjectionGroup where
  base : Nat
  entry : Nat
  next : Array Int
  paths : Array Nat
  deriving Lean.FromJson

structure Projection where
  out : Array Int
  add : ProjectionGroup
  sub : ProjectionGroup
  deriving Lean.FromJson

def GroupOut (g : ProjectionGroup) (side : Bool) (e : Nat) : Certificate.Position :=
  if e=0 then .exit 1 else
    let i := (e-1)/3
    let kind := (e-1)%3
    if kind=0 then port (g.base+(if side then 0 else 96)) (ReadMarker.clearEntry i)
    else if kind=1 then
      if side then rawPosition (Int.ofNat g.entry)
      else port (g.base+96) (ReadMarker.callerEntry i)
    else rawPosition g.next[i]!

def wordOut (q : Projection) (e : Nat) : Certificate.Position := rawPosition q.out[e]!
def arithMode (sub : Bool) : Mode := if sub then .sub else .add
def arithOffset (sub : Bool) : Nat := if sub then 2 else 0
def group (q : Projection) (sub : Bool) : ProjectionGroup := if sub then q.sub else q.add

def groupCheck (d : Compact) (q : Projection) (sub : Bool) : Bool :=
  let g := group q sub
  let p := arithOffset sub
  decide (g.base≥2912) &&
  decide (rawPosition (Int.ofNat g.entry)=entryWord 8 (arithMode sub) false) &&
  shapeCheck d g.base (ReadMarker.bank 16) (GroupOut g false) &&
  shapeCheck d (g.base+96) (ReadMarker.bank 16) (GroupOut g true) &&
  decide (wordOut q p=port g.base (ReadMarker.scanEntry 16)) &&
  decide (wordOut q (p+1)=port (g.base+96) (ReadMarker.scanEntry 16)) &&
  decide (g.next.size=16) &&
  (List.range 16).all (fun i => g.next[i]! == if i=15 then -3 else Int.ofNat d.entries[i+1]!) &&
  (List.range 16).all (fun i => g.paths[i]! == i)

def checkArith (d : Compact) (q : Projection) : Bool :=
  shapeCheck d 0 (wordCircuit 8) (wordOut q) &&
  groupCheck d q false && groupCheck d q true

theorem groupArm (g : ProjectionGroup) (i : Nat) (side : Bool) :
    GroupOut g side (3*i+2) =
      if side then rawPosition (Int.ofNat g.entry)
      else port (g.base+96) (ReadMarker.callerEntry i) := by
  have h1 : 3*i+2 ≠ 0 := by omega
  have h2 : (3*i+2-1)/3=i := by omega
  have h3 : (3*i+2-1)%3=1 := by omega
  simp only [GroupOut,if_neg h1,h2,h3]; simp

theorem groupHit (g : ProjectionGroup) (i : Nat) (side : Bool) :
    GroupOut g side (3*i+1) =
      port (g.base+(if side then 0 else 96)) (ReadMarker.clearEntry i) := by
  have h1 : 3*i+1 ≠ 0 := by omega
  have h2 : (3*i+1-1)/3=i := by omega
  have h3 : (3*i+1-1)%3=0 := by omega
  simp only [GroupOut,if_neg h1,h2,h3]; simp

theorem groupClear (g : ProjectionGroup) (i : Nat) (side : Bool) :
    GroupOut g side (3*i+3)=rawPosition g.next[i]! := by
  have h1 : 3*i+3 ≠ 0 := by omega
  have h2 : (3*i+3-1)/3=i := by omega
  have h3 : (3*i+3-1)%3=2 := by omega
  simp only [GroupOut,if_neg h1,h2,h3]; simp

theorem arithCostPositive (sub : Bool) (a b : Operand) :
    0 < wordCost 8 (arithMode sub) a b false := by
  have h := (word_first 7 (arithMode sub) a b false).positive
  exact h

theorem terminal_eq (sub f : Bool) : terminal (arithMode sub) f=arithOffset sub+f.toNat := by cases sub <;> cases f <;> rfl

theorem zero_port_word (sub : Bool) : port 0 (entryWord 8 (arithMode sub) false)=entryWord 8 (arithMode sub) false := by cases sub <;> rfl

theorem arith_body_meter (d : Compact) (q : Projection)
    (checked : checkArith d q=true) (sub : Bool)
    (i : Nat) (hi : i<16) (a b : Operand)
    (between right : List Nat)
    (betweenLen : between.length+2912=(group q sub).base)
    (len : (CPUWordCall.state [] (load 8 a b) between right 16 none none).length=(decode d).sites.length) :
    let g := group q sub
    let m := arithMode sub
    let half := 3+3+wordHalf 8 m a b false+(6*(16-1-i)+1)+5
    let steps := 6+6+wordCost 8 m a b false+(12*(16-1-i)+2)+10
    meter (decode d) steps
      ⟨port g.base (ReadMarker.callerEntry i),CPUWordCall.state [] (load 8 a b) between right 16 none none⟩ =
      some ⟨⟨rawPosition (if i=15 then -3 else Int.ofNat d.entries[i+1]!),
        CPUWordCall.state [] (load 8 a (resultOperand 8 m a b false)) between right 16 none none⟩,half,half⟩ := by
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
    cases f <;> simp [groupHit]
  have rwCost : meter (wordCircuit 8) (wordCost 8 m a b false)
      ⟨entryWord 8 m false,load 8 a b⟩ =
      some ⟨⟨.exit (arithOffset sub+f.toNat),load 8 a (resultOperand 8 m a b false)⟩,
        wordHalf 8 m a b false,wordHalf 8 m a b false⟩ := by
    have z := word_meter 8 8 m a b false
    change meter (wordCircuit 8) (wordCost 8 m a b false) ⟨entryWord 8 m false,load 8 a b⟩ = some ⟨⟨.exit (terminal m f),load 8 a (resultOperand 8 m a b false)⟩,wordHalf 8 m a b false,wordHalf 8 m a b false⟩ at z
    rw [terminal_eq sub f] at z
    exact z
  have z := CPUWordCall.word_call_meter d (wordCircuit 8) (wordOut q) (GroupOut g false) (GroupOut g true)
    [] (load 8 a b) (load 8 a (resultOperand 8 m a b false)) between right
    16 i f (entryWord 8 m false) (wordCost 8 m a b false) (wordHalf 8 m a b false) (arithOffset sub)
    (arithCostPositive sub a b) hi (by rw [load_count]; exact (wordAux_size 8 8).symm) (by simp only [load_count]) len shapeData
    (by rw [b0]; exact shape0) (by rw [b1]; exact shape1)
    (by rw [b1]; exact groupArm g i false)
    (by rw [groupArm]; change rawPosition (Int.ofNat g.entry) = port 0 (entryWord 8 m false); rw [zero_port_word]; exact entry)
    (by rw [b0,b1]; exact endRoute)
    (by rw [b0,b1]; exact hit) rwCost
  have clear : (if f then GroupOut g false else GroupOut g true) (3*i+3)=rawPosition g.next[i]! := by
    cases f <;> simp [groupClear]
  rw [b0,clear] at z
  have cont : g.next[i]! = if i=15 then -3 else Int.ofNat d.entries[i+1]! := by
    have eq := List.all_eq_true.mp next i (List.mem_range.mpr hi)
    simpa using eq
  rw [cont] at z
  exact z

#print axioms arith_body_meter
end MarbleCore.CPUArith
