import CPUFramedSlice
import ReadMarker

namespace MarbleCore.CPUWordCall
open PriorArt Certificate Common RippleSeries RippleMeter FullImportCheck
open MarbleCore.CPUFramedSlice
open MarbleCore.ReadMarker

def state (left data between right : List Nat) (n : Nat) (a b : Option Nat) : List Nat :=
  left ++ data ++ between ++ store n a ++ store n b ++ right

def bank0 (left data between : List Nat) : Nat := left.length+data.length+between.length
def bank1 (left data between : List Nat) (n : Nat) : Nat := bank0 left data between+6*n
def port (base : Nat) (p : Position) : Position := shiftPos base Position.exit p

/-- Every phase executes its actual local graph slice. The retained source
    may occupy a full ALU digit, not just a naked RegCell. Other physical
    state includes arbitrary active ancestor markers. -/
theorem word_call_meter (d : Compact) (g : Circuit) (dataOut out0 out1 : Nat → Position)
    (left data dataNew between right : List Nat) (n i : Nat) (b : Bool) (p : Position)
    (readCost readHalf terminalBase : Nat) (readPositive : 0<readCost)
    (hi : i<n) (dlen : data.length=g.sites.length) (newLen : dataNew.length=data.length)
    (len : (state left data between right n none none).length=(decode d).sites.length)
    (shapeData : shapeCheck d left.length g dataOut=true)
    (shape0 : shapeCheck d (bank0 left data between) (bank n) out0=true)
    (shape1 : shapeCheck d (bank1 left data between n) (bank n) out1=true)
    (arm0 : out0 (3*i+2)=port (bank1 left data between n) (callerEntry i))
    (arm1 : out1 (3*i+2)=port left.length p)
    (readEnd : dataOut (terminalBase+b.toNat)=
        port (if b then bank1 left data between n else bank0 left data between) (scanEntry n))
    (hit : (if b then out1 else out0) (3*i+1)=
        port (if b then bank0 left data between else bank1 left data between n) (clearEntry i))
    (readProof : meter g readCost ⟨p,data⟩=some ⟨⟨.exit (terminalBase+b.toNat),dataNew⟩,readHalf,readHalf⟩) :
    meter (decode d) (6+6+readCost+(12*(n-1-i)+2)+10)
      ⟨port (bank0 left data between) (callerEntry i),state left data between right n none none⟩ =
      some ⟨⟨(if b then out0 else out1) (3*i+3),state left dataNew between right n none none⟩,
        3+3+readHalf+(6*(n-1-i)+1)+5,3+3+readHalf+(6*(n-1-i)+1)+5⟩ := by
  have eqLen (a c : Option Nat) :
      (state left data between right n a c).length=(decode d).sites.length := by
    simpa [state,store_length] using len
  have eqNew (a c : Option Nat) :
      (state left dataNew between right n a c).length=(decode d).sites.length := by
    simpa [state,store_length,newLen] using len
  have b0new : (left++dataNew++between).length=bank0 left data between := by simp [bank0,newLen]; omega
  have b1new (a : Option Nat) : (left++dataNew++between++store n a).length=bank1 left data between n := by
    simp [bank0,bank1,store_length,newLen]; omega
  have b0len : (left++data++between).length=bank0 left data between := by simp [bank0]; omega
  have b1len (a : Option Nat) : (left++data++between++store n a).length=bank1 left data between n := by
    simp [bank0,bank1,store_length]; omega
  have shiftEntry (base : Nat) (out : Nat → Position) :
      shiftPos base out (callerEntry i)=port base (callerEntry i) := rfl
  have shiftScan (base : Nat) (out : Nat → Position) :
      shiftPos base out (scanEntry n)=port base (scanEntry n) := by
    cases n with | zero => omega | succ n => rfl
  have shiftClear (base : Nat) (out : Nat → Position) :
      shiftPos base out (clearEntry i)=port base (clearEntry i) := rfl
  have pIn : ∃ j k, p=.inlet j k := by
    -- Caller contract must start from a real inlet. Its projected entry
    -- is only independent of exit map when this holds.
    cases p with
    | inlet j k => exact ⟨j,k,rfl⟩
    | exit e =>
      -- The correct local contract always includes positive read cost;
      -- make this a separate explicit hypothesis below.
      cases readCost with | zero => omega | succ n => simp [meter] at readProof
  obtain ⟨j,k,rfl⟩ := pIn
  have a0 := slice_meter_explicit shape0 (right:=store n none++right) b0len
    (by simp [bank,bank_length]) (by simpa [state,List.append_assoc] using eqLen none none)
    (arm_bank n n i hi)
  have a0' : meter (decode d) 6
      ⟨port (bank0 left data between) (callerEntry i),state left data between right n none none⟩ =
      some ⟨⟨port (bank1 left data between n) (callerEntry i),state left data between right n (some i) none⟩,3,3⟩ := by
    simpa [shiftEntry,arm0,state,List.append_assoc] using a0
  have a1 := slice_meter_explicit shape1 (right:=right) (b1len (some i))
    (by simp [bank,bank_length]) (by simpa [state,List.append_assoc] using eqLen (some i) none)
    (arm_bank n n i hi)
  have a1' : meter (decode d) 6
      ⟨port (bank1 left data between n) (callerEntry i),state left data between right n (some i) none⟩ =
      some ⟨⟨port left.length (.inlet j k),state left data between right n (some i) (some i)⟩,3,3⟩ := by
    simpa [shiftEntry,arm1,state,List.append_assoc] using a1
  have read := slice_meter_explicit shapeData (left:=left) (right:=between++store n (some i)++store n (some i)++right) rfl dlen
    (by simpa [state,List.append_assoc] using eqLen (some i) (some i)) readProof
  have read' : meter (decode d) readCost
      ⟨port left.length (.inlet j k),state left data between right n (some i) (some i)⟩ =
      some ⟨⟨port (if b then bank1 left data between n else bank0 left data between) (scanEntry n),
        state left dataNew between right n (some i) (some i)⟩,readHalf,readHalf⟩ := by
    simpa [port,shiftPos,readEnd,state,List.append_assoc] using read
  have first := meter_append _ _ _ _ _ _ a0' a1'
  have through := meter_append _ _ _ _ _ _ first read'
  cases b with
  | false =>
    simp at hit
    have scan := slice_meter_explicit shape0 (right:=store n (some i)++right) b0new
      (by simp [bank,bank_length]) (by simpa [state,List.append_assoc] using eqNew (some i) (some i))
      (return_bank n n i hi)
    have scan' : meter (decode d) (12*(n-1-i)+2)
        ⟨port (bank0 left data between) (scanEntry n),state left dataNew between right n (some i) (some i)⟩ =
        some ⟨⟨port (bank1 left data between n) (clearEntry i),state left dataNew between right n none (some i)⟩,
          6*(n-1-i)+1,6*(n-1-i)+1⟩ := by
      simpa [shiftScan,hit,state,List.append_assoc] using scan
    have clear := slice_meter_explicit shape1 (right:=right) (b1new none)
      (by simp [bank,bank_length]) (by simpa [state,List.append_assoc] using eqNew none (some i))
      (clear_bank n n i hi)
    have clear' : meter (decode d) 10
        ⟨port (bank1 left data between n) (clearEntry i),state left dataNew between right n none (some i)⟩ =
        some ⟨⟨out1 (3*i+3),state left dataNew between right n none none⟩,5,5⟩ := by
      simpa [shiftClear,state,List.append_assoc] using clear
    exact meter_append _ _ _ _ _ _ (meter_append _ _ _ _ _ _ through scan') clear'
  | true =>
    simp at hit
    have scan := slice_meter_explicit shape1 (right:=right) (b1new (some i))
      (by simp [bank,bank_length]) (by simpa [state,List.append_assoc] using eqNew (some i) (some i))
      (return_bank n n i hi)
    have scan' : meter (decode d) (12*(n-1-i)+2)
        ⟨port (bank1 left data between n) (scanEntry n),state left dataNew between right n (some i) (some i)⟩ =
        some ⟨⟨port (bank0 left data between) (clearEntry i),state left dataNew between right n (some i) none⟩,
          6*(n-1-i)+1,6*(n-1-i)+1⟩ := by
      simpa [shiftScan,hit,state,List.append_assoc] using scan
    have clear := slice_meter_explicit shape0 (right:=store n none++right) b0new
      (by simp [bank,bank_length]) (by simpa [state,List.append_assoc] using eqNew (some i) none)
      (clear_bank n n i hi)
    have clear' : meter (decode d) 10
        ⟨port (bank0 left data between) (clearEntry i),state left dataNew between right n (some i) none⟩ =
        some ⟨⟨out0 (3*i+3),state left dataNew between right n none none⟩,5,5⟩ := by
      simpa [shiftClear,state,List.append_assoc] using clear
    exact meter_append _ _ _ _ _ _ (meter_append _ _ _ _ _ _ through scan') clear'

#print axioms word_call_meter
end MarbleCore.CPUWordCall
