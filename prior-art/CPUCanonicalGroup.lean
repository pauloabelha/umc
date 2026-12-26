import CPUStaticGroup
import ReadMux
import CallMux
import CPUStateFrame
import Marbly8Canonical

namespace MarbleCore.CPUCanonicalGroup
open PriorArt Certificate Common RippleSeries RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.CPUStaticGroup
open MarbleCore.QuietSegment MarbleCore.CPUStateFrame

abbrev Op := RegisterCell.Operation

def isFlag : Reg → Bool | .a | .b => true | _ => false

def flagOp : Reg → Op → RegisterFlagLogic.Op
  | .a,.read => .ar | .a,.write0 => .aw0 | .a,.write1 => .aw1
  | .b,.read => .br | .b,.write0 => .bw0 | .b,.write1 => .bw1
  | _,_ => .ar

def expectedGraph (r : Reg) : Circuit :=
  if isFlag r then RegisterFlagLogic.circuit else RegisterCell.circuit
def expectedEntry (r : Reg) (op : Op) : Position :=
  if isFlag r then RegisterFlagLogic.entry (flagOp r op) else RegisterCell.entry op
def readZero (r : Reg) : Nat := if r=.b then 4 else 0
def writeExit (r : Reg) (b : Bool) : Nat := readZero r+2+b.toNat
def regPlan (r : Reg) (k : Nat) : List Source :=
  if isFlag r then cellPlan (.reg .a k) ++ cellPlan (.reg .b k) ++
    RegisterFlagLogicData.markerReady.map Source.literal
  else cellPlan (.reg r k)
def bval (s : State) (r : Reg) (k : Nat) : Bool := (regValue s r).testBit k
def readyData (s : State) (r : Reg) (k : Nat) : List Nat :=
  if isFlag r then RegisterFlagLogic.pairReady (bval s .a k) (bval s .b k)
  else RegisterCell.readyState (bval s r k)

theorem eval_cell (rom : Array Word) (s : State) (r : Reg) (k : Nat) :
    (cellPlan (.reg r k)).map (evaluate rom s)=RegisterCell.readyState (bval s r k) := by
  have bv : evaluate rom s (.reg r k)=(bval s r k).toNat := by
    cases r <;> simp [bval,evaluate,regValue,bit_testBit]
  simp [cellPlan,RegisterCell.readyState,bv]
  cases bval s r k <;> simp [evaluate,RegisterCell.bit]

theorem eval_plan (rom : Array Word) (s : State) (r : Reg) (k : Nat) :
    (regPlan r k).map (evaluate rom s)=readyData s r k := by
  unfold regPlan readyData
  split
  · simp [eval_cell,RegisterFlagLogic.pairReady,List.map_map,Function.comp_def,evaluate]
  · exact eval_cell rom s r k

theorem ready_len (s : State) (r : Reg) (k : Nat) :
    (readyData s r k).length=(expectedGraph r).sites.length := by
  cases r <;> simp [readyData,expectedGraph,isFlag,RegisterFlagLogic.pairReady_size,
    RegisterFlagLogic.circuit_size,RegisterCell.circuit_size,RegisterCell.readyState]

def bindCheck (l : Layout) (g : Group) (r : Reg) (k : Nat) (op : Op) : Bool :=
  decide (localGraph g=expectedGraph r) && decide (localPos g=expectedEntry r op) &&
  sliceCheck (plan l) g.dataBase (regPlan r k)

def readReady (g : Group) : List Nat :=
  ReadMarker.store g.n none ++ ReadMarker.store g.n none
def writeReady (g : Group) : List Nat := CallMarker.store g.n none

def readCanonicalCheck (d : Compact) (l : Layout) (g : Group) (r : Reg) (k : Nat) : Bool :=
  readCheck d g (readZero r) && bindCheck l g r k .read &&
  sliceCheck (plan l) (baddr g false) ((readReady g).map Source.literal)

def writeCanonicalCheck (d : Compact) (l : Layout) (g : Group) (r : Reg) (k : Nat) (b : Bool) : Bool :=
  writeCheck d g (writeExit r b) && bindCheck l g r k (if b then .write1 else .write0) &&
  ownsCheck (plan l) g.dataBase (regPlan r k) (.reg r k) &&
  sliceCheck (plan l) (baddr g false) ((writeReady g).map Source.literal)

def readHalf (r : Reg) : Nat := if isFlag r then 18 else 6

theorem local_read (s : State) (r : Reg) (k : Nat) :
    meter (expectedGraph r) (2*readHalf r) ⟨expectedEntry r .read,readyData s r k⟩ =
      some ⟨⟨.exit (readZero r+(bval s r k).toNat),readyData s r k⟩,readHalf r,readHalf r⟩ := by
  cases r with
  | a =>
    have h := RegisterFlagWord.local_meter (bval s .a k) (bval s .b k) .ar
    simpa [expectedGraph,readHalf,isFlag,expectedEntry,readyData,flagOp,readZero,
      RegisterFlagLogic.beginState,RegisterFlagLogic.finishState,RegisterFlagLogic.result,
      RegisterFlagLogic.visits,RegisterFlagLogic.perKind] using h
  | b =>
    have h := RegisterFlagWord.local_meter (bval s .a k) (bval s .b k) .br
    simpa [expectedGraph,readHalf,isFlag,expectedEntry,readyData,flagOp,readZero,
      RegisterFlagLogic.beginState,RegisterFlagLogic.finishState,RegisterFlagLogic.result,
      RegisterFlagLogic.visits,RegisterFlagLogic.perKind] using h
  | c =>
    have h := ReadMux.local_read (bval s .c k)
    simpa [expectedGraph,readHalf,isFlag,expectedEntry,readyData,readZero,
      RegisterCell.beginState,RegisterCell.finishState,RegisterCell.exitPort,RegisterCell.newBit] using h
  | d =>
    have h := ReadMux.local_read (bval s .d k)
    simpa [expectedGraph,readHalf,isFlag,expectedEntry,readyData,readZero,
      RegisterCell.beginState,RegisterCell.finishState,RegisterCell.exitPort,RegisterCell.newBit] using h

theorem canonical_read {d : Compact} {l : Layout} {g : Group} {r : Reg} {k : Nat}
    (checked : readCanonicalCheck d l g r k=true) (can : checkCanonical d l=true)
    (i : Nat) (hi : i<g.n) (rom : Array Word) (s : State) :
    Segment d ⟨readEntry g i,(canonical l rom s).toList⟩
      (6+6+2*readHalf r+(12*(g.n-1-i)+2)+10)
      ⟨⟨readResult g i (bval s r k),(canonical l rom s).toList⟩,
        3+3+readHalf r+(6*(g.n-1-i)+1)+5,3+3+readHalf r+(6*(g.n-1-i)+1)+5⟩ := by
  simp only [readCanonicalCheck,Bool.and_eq_true] at checked
  have static := checked.1.1
  have bind := checked.1.2
  have ready := checked.2
  simp only [bindCheck,Bool.and_eq_true,decide_eq_true_eq] at bind
  have localEq : localGraph g=expectedGraph r := bind.1.1
  have entryEq : localPos g=expectedEntry r .read := bind.1.2
  have planReady := slice_sound bind.2 rom s
  rw [eval_plan] at planReady
  have plen : (regPlan r k).length=(readyData s r k).length := by
    rw [←eval_plan rom s r k,List.length_map]
  rw [plen] at planReady
  have marks := slice_sound ready rom s
  simp [List.map_map,Function.comp_def,evaluate] at marks
  have ordered : g.dataBase+(readyData s r k).length≤baddr g false := by
    have h := static
    simp only [readCheck,coreCheck,Bool.and_eq_true,decide_eq_true_eq] at h
    rw [ready_len,←localEq]
    exact h.1.1.1.1.1.1.1.1.1.1.1.1.2
  have bound : baddr g false+(readReady g).length≤(canonical l rom s).toList.length := by
    have h := static
    simp only [readCheck,Bool.and_eq_true,decide_eq_true_eq] at h
    have shape := h.1.1.1.2
    simp only [CPUFramedSlice.shapeCheck,Bool.and_eq_true,decide_eq_true_eq] at shape
    -- second marker bank ends at other + 12*n.
    rw [canonical_length can rom s]
    have cs : (decode d).sites.length=d.siteCount := by simp [decode]
    rw [cs]
    simp [readReady,ReadMarker.store_length]
    have addr := h.1.1.1.1.1.1.1.2
    have sl := shape.1
    rw [ReadMarker.bank,ReadMarker.bank_length] at sl
    omega
  obtain ⟨left,gap,tail,leftLen,bankLen,frame⟩ := two_slice_frame
    (canonical l rom s).toList (readyData s r k) (readReady g)
    g.dataBase (baddr g false) ordered bound planReady marks
  have len : (CPUReadCallProjected.state left (readyData s r k) gap tail g.n none none).length=(decode d).sites.length := by
    rw [←canonical_length can rom s,frame]
    simp [CPUReadCallProjected.state,readReady,List.append_assoc]
  have m := local_read s r k
  rw [←localEq,←entryEq] at m
  have out := static_read static hi left (readyData s r k) gap tail (bval s r k) (2*readHalf r) (readHalf r)
    (by cases r <;> decide) leftLen (by rw [localEq]; exact ready_len s r k)
    bankLen len m
  have eq : CPUReadCallProjected.state left (readyData s r k) gap tail g.n none none=(canonical l rom s).toList := by
    rw [frame]; simp [CPUReadCallProjected.state,readReady,List.append_assoc]
  rw [eq] at out
  exact out


def writeBit (s : State) (r : Reg) (k : Nat) (b : Bool) : State :=
  setReg s r (setBitValue (regValue s r) k b)
theorem bval_written (s : State) (r : Reg) (k : Nat) (b : Bool) :
    bval (writeBit s r k b) r k=b := by
  have h : (bval (writeBit s r k b) r k).toNat=b.toNat := by
    cases r <;> simp [bval,writeBit,regValue,setReg,bit_testBit,setBitValue_at]
  generalize hb : bval (writeBit s r k b) r k = x at h ⊢
  cases x <;> cases b <;> simp_all
theorem bval_other (s : State) (r rr : Reg) (k j : Nat) (b : Bool) (hne : rr≠r) :
    bval (writeBit s r k b) rr j=bval s rr j := by
  cases r <;> cases rr <;> simp_all [bval,writeBit,regValue,setReg]

def writeOp (b : Bool) : Op := if b then .write1 else .write0
def writeHalf (s : State) (r : Reg) (k : Nat) (b : Bool) : Nat :=
  if isFlag r then RegisterFlagLogic.perKind (bval s .a k) (bval s .b k) (flagOp r (writeOp b))
  else RegisterCell.perKind (bval s r k) (writeOp b)

theorem write_positive (s : State) (r : Reg) (k : Nat) (b : Bool) :
    0<2*writeHalf s r k b := by
  cases r <;> cases b <;> cases hA : bval s .a k <;> cases hB : bval s .b k <;>
    cases hC : bval s .c k <;> cases hD : bval s .d k <;>
    simp [writeHalf,isFlag,writeOp,flagOp,RegisterFlagLogic.perKind,RegisterCell.perKind,hA,hB,hC,hD]

theorem local_write (s : State) (r : Reg) (k : Nat) (b : Bool) :
    meter (expectedGraph r) (2*writeHalf s r k b) ⟨expectedEntry r (writeOp b),readyData s r k⟩ =
      some ⟨⟨.exit (writeExit r b),readyData (writeBit s r k b) r k⟩,writeHalf s r k b,writeHalf s r k b⟩ := by
  cases r with
  | a =>
    have other := bval_other s .a .b k k b (by decide)
    have self := bval_written s .a k b
    have h := RegisterFlagWord.local_meter (bval s .a k) (bval s .b k) (flagOp .a (writeOp b))
    cases b <;> simpa [expectedGraph,writeHalf,isFlag,expectedEntry,readyData,flagOp,writeOp,writeExit,readZero,
      RegisterFlagLogic.beginState,RegisterFlagLogic.finishState,RegisterFlagLogic.result,
      RegisterFlagLogic.visits,other,self] using h
  | b =>
    have other := bval_other s .b .a k k b (by decide)
    have self := bval_written s .b k b
    have h := RegisterFlagWord.local_meter (bval s .a k) (bval s .b k) (flagOp .b (writeOp b))
    cases b <;> simpa [expectedGraph,writeHalf,isFlag,expectedEntry,readyData,flagOp,writeOp,writeExit,readZero,
      RegisterFlagLogic.beginState,RegisterFlagLogic.finishState,RegisterFlagLogic.result,
      RegisterFlagLogic.visits,other,self] using h
  | c =>
    have self := bval_written s .c k b
    have h := CallMux.local_write (bval s .c k) b
    cases b <;> simpa [expectedGraph,writeHalf,isFlag,expectedEntry,readyData,writeOp,writeExit,readZero,
      RegisterCell.beginState,RegisterCell.finishState,RegisterCell.exitPort,RegisterCell.newBit,
      RegisterCell.visits,CallMux.writeOp,self] using h
  | d =>
    have self := bval_written s .d k b
    have h := CallMux.local_write (bval s .d k) b
    cases b <;> simpa [expectedGraph,writeHalf,isFlag,expectedEntry,readyData,writeOp,writeExit,readZero,
      RegisterCell.beginState,RegisterCell.finishState,RegisterCell.exitPort,RegisterCell.newBit,
      RegisterCell.visits,CallMux.writeOp,self] using h

theorem patch_whole_data {l : Layout} {base : Nat} {r : Reg} {k : Nat}
    (owned : ownsCheck (plan l) base (regPlan r k) (.reg r k)=true)
    (rom : Array Word) (s : State) (b : Bool) :
    (canonical l rom (writeBit s r k b)).toList =
      (canonical l rom s).toList.take base ++ readyData (writeBit s r k b) r k ++
        (canonical l rom s).toList.drop (base+(readyData s r k).length) := by
  have patch := canonical_patch owned (rom:=rom) (s:=s) (s':=writeBit s r k b) (by
    intro x hx
    cases x with
    | literal _ => rfl
    | rom _ _ _ => rfl
    | reg rr j =>
      by_cases same : rr=r
      · subst rr
        have ne : j≠k := by intro e; subst j; exact hx rfl
        have h := setBitValue_other (regValue s r) k j b ne
        cases r <;> simpa [evaluate,writeBit,setReg,regValue] using h
      · cases r <;> cases rr <;> simp_all [evaluate,writeBit,setReg]
    | mem _ _ => cases r <;> rfl
    | address _ => cases r <;> rfl)
  rw [eval_plan] at patch
  have plen : (regPlan r k).length=(readyData s r k).length := by
    rw [←eval_plan rom s r k,List.length_map]
  rwa [plen] at patch

theorem canonical_write {d : Compact} {l : Layout} {g : Group} {r : Reg} {k : Nat} {b : Bool}
    (checked : writeCanonicalCheck d l g r k b=true) (can : checkCanonical d l=true)
    (i : Nat) (hi : i<g.n) (rom : Array Word) (s : State) :
    Segment d ⟨writeEntry g i,(canonical l rom s).toList⟩
      (6+2*writeHalf s r k b+(8*(g.n-1-i)+2))
      ⟨⟨writeResult g i,(canonical l rom (writeBit s r k b)).toList⟩,
        3+writeHalf s r k b+(4*(g.n-1-i)+1),3+writeHalf s r k b+(4*(g.n-1-i)+1)⟩ := by
  simp only [writeCanonicalCheck,Bool.and_eq_true] at checked
  have static := checked.1.1.1
  have bind := checked.1.1.2
  have owned := checked.1.2
  have ready := checked.2
  simp only [bindCheck,Bool.and_eq_true,decide_eq_true_eq] at bind
  have localEq : localGraph g=expectedGraph r := bind.1.1
  have entryEq : localPos g=expectedEntry r (writeOp b) := bind.1.2
  have planReady := slice_sound bind.2 rom s
  rw [eval_plan] at planReady
  have plen : (regPlan r k).length=(readyData s r k).length := by
    rw [←eval_plan rom s r k,List.length_map]
  rw [plen] at planReady
  have marks := slice_sound ready rom s
  simp [List.map_map,Function.comp_def,evaluate] at marks
  have ordered : g.dataBase+(readyData s r k).length≤baddr g false := by
    have h := static
    simp only [writeCheck,coreCheck,Bool.and_eq_true,decide_eq_true_eq] at h
    rw [ready_len,←localEq]
    exact h.1.1.1.1.1.1.1.1.2
  have bound : baddr g false+(writeReady g).length≤(canonical l rom s).toList.length := by
    have h := static
    simp only [writeCheck,Bool.and_eq_true,decide_eq_true_eq] at h
    have shape := h.1.1.2
    simp only [CPUFramedSlice.shapeCheck,Bool.and_eq_true,decide_eq_true_eq] at shape
    rw [canonical_length can rom s]
    have cs : (decode d).sites.length=d.siteCount := by simp [decode]
    rw [cs]
    simp [writeReady,CallMarker.store_length]
    have sl := shape.1
    rw [CallMarker.bank,CallMarker.bank_length] at sl
    omega
  obtain ⟨left,gap,tail,leftLen,bankLen,frame⟩ := two_slice_frame
    (canonical l rom s).toList (readyData s r k) (writeReady g)
    g.dataBase (baddr g false) ordered bound planReady marks
  have len : (CPUWriteCallSegment.state left (readyData s r k) gap tail g.n none).length=(decode d).sites.length := by
    rw [←canonical_length can rom s,frame]
    simp [CPUWriteCallSegment.state,writeReady,List.append_assoc]
  have m := local_write s r k b
  rw [←localEq,←entryEq] at m
  have out := static_write static hi left (readyData s r k) (readyData (writeBit s r k b) r k) gap tail
    (2*writeHalf s r k b) (writeHalf s r k b) (write_positive s r k b)
    leftLen (by rw [localEq]; exact ready_len s r k)
    (by rw [ready_len,ready_len]) bankLen len m
  have eq : CPUWriteCallSegment.state left (readyData s r k) gap tail g.n none=(canonical l rom s).toList := by
    rw [frame]; simp [CPUWriteCallSegment.state,writeReady,List.append_assoc]
  have patch := patch_whole_data owned rom s b
  have eqNew : CPUWriteCallSegment.state left (readyData (writeBit s r k b) r k) gap tail g.n none =
      (canonical l rom (writeBit s r k b)).toList := by
    rw [patch,frame,←leftLen]
    simp [CPUWriteCallSegment.state,writeReady,List.append_assoc]
  rw [eq,eqNew] at out
  exact out

#print axioms canonical_write
#print axioms canonical_read
end MarbleCore.CPUCanonicalGroup
