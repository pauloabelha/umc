import CPUCallQuiet
import CallMarker

namespace MarbleCore.CPUWriteCallSegment
open PriorArt Certificate Common RippleSeries RippleMeter FullImportCheck
open MarbleCore.CPUFramedSlice MarbleCore.CPUCallQuiet MarbleCore.QuietSegment OneBarrelReceiptAdapter
open MarbleCore.CallMarker

def state (left data between right : List Nat) (n : Nat) (a : Option Nat) : List Nat :=
  left++data++between++store n a++right

def bankBase (left data between : List Nat) : Nat := left.length+data.length+between.length
def port (base : Nat) (p : Position) : Position := shiftPos base Position.exit p

/-- An actual write-group call, with one physical shared callee and
    one external marker bank. The arbitrary outside frame can contain
    pending marks belonging to other groups; none are reset. -/
theorem write_call_segment (d : Compact) (g : Circuit) (dataOut out : Nat → Position)
    (left old new between right : List Nat) (n i e : Nat) (p : Position)
    (writeCost writeHalf : Nat) (writePositive : 0<writeCost)
    (hi : i<n) (oldLen : old.length=g.sites.length) (newLen : new.length=old.length)
    (len : (state left old between right n none).length=(decode d).sites.length)
    (shapeData : shapeCheck d left.length g dataOut=true)
    (shapeBank : shapeCheck d (bankBase left old between) (bank n) out=true)
    (quietData : quietRegion d left.length g.sites.length=true)
    (quietBank : quietRegion d (bankBase left old between) (bank n).sites.length=true)
    (sharedData : Shared g) (sharedBank : Shared (bank n))
    (arm : out 1=port left.length p)
    (writeEnd : dataOut e=port (bankBase left old between) (scanEntry n))
    (writeProof : meter g writeCost ⟨p,old⟩=some ⟨⟨.exit e,new⟩,writeHalf,writeHalf⟩) :
    Segment d ⟨port (bankBase left old between) (callerEntry i),state left old between right n none⟩ (6+writeCost+(8*(n-1-i)+2))
      ⟨⟨out (i+2),state left new between right n none⟩,
        3+writeHalf+(4*(n-1-i)+1),3+writeHalf+(4*(n-1-i)+1)⟩ := by
  have lenOld (a : Option Nat) :
      (state left old between right n a).length=(decode d).sites.length := by simpa [state,store_length] using len
  have lenNew (a : Option Nat) :
      (state left new between right n a).length=(decode d).sites.length := by
    simpa [state,store_length,newLen] using len
  have bLen : (left++old++between).length=bankBase left old between := by simp [bankBase]; omega
  have bLen' : (left++new++between).length=bankBase left old between := by simp [bankBase,newLen]; omega
  have shiftEntry : shiftPos (bankBase left old between) out (callerEntry i) =
      port (bankBase left old between) (callerEntry i) := rfl
  have shiftScan : shiftPos (bankBase left old between) out (scanEntry n) =
      port (bankBase left old between) (scanEntry n) := by cases n with | zero => omega | succ n => rfl
  have pIn : ∃ j k, p=.inlet j k := by
    cases p with
    | inlet j k => exact ⟨j,k,rfl⟩
    | exit e => cases writeCost with | zero => omega | succ n => simp [meter] at writeProof
  obtain ⟨j,k,rfl⟩ := pIn
  have a := slice_segment shapeBank quietBank sharedBank (right:=right) bLen
    (by simp [bank,bank_length]) (by simpa [state,List.append_assoc] using lenOld none) (arm_bank n n i hi)
  have a' : Segment d ⟨port (bankBase left old between) (callerEntry i),state left old between right n none⟩ 6
      ⟨⟨port left.length (.inlet j k),state left old between right n (some i)⟩,3,3⟩ := by
    simpa [shiftEntry,arm,state,List.append_assoc] using a
  have w := slice_segment shapeData quietData sharedData (left:=left) (right:=between++store n (some i)++right) rfl
    oldLen (by simpa [state,List.append_assoc] using lenOld (some i)) writeProof
  have w' : Segment d ⟨port left.length (.inlet j k),state left old between right n (some i)⟩ writeCost
      ⟨⟨port (bankBase left old between) (scanEntry n),state left new between right n (some i)⟩,
        writeHalf,writeHalf⟩ := by
    simpa [port,shiftPos,writeEnd,state,List.append_assoc] using w
  have r := slice_segment shapeBank quietBank sharedBank (right:=right) bLen'
    (by simp [bank,bank_length]) (by simpa [state,List.append_assoc] using lenNew (some i)) (return_bank n n i hi)
  have r' : Segment d ⟨port (bankBase left old between) (scanEntry n),state left new between right n (some i)⟩ (8*(n-1-i)+2)
      ⟨⟨out (i+2),state left new between right n none⟩,4*(n-1-i)+1,4*(n-1-i)+1⟩ := by
    simpa [shiftScan,state,List.append_assoc] using r
  exact seg_append (seg_append a' w') r'

#print axioms write_call_segment
end MarbleCore.CPUWriteCallSegment
