import CPUReadCallProjected
import CPUWriteCallSegment
import RegisterFlagLogic
import RegisterFlagWord

namespace MarbleCore.CPUStaticGroup
open PriorArt Certificate Common ScopedHierarchy RippleSeries RippleMeter
open FullImportCheck OneBarrelReceiptAdapter MarbleCore.QuietSegment MarbleCore.CPUFramedSlice

structure Caller where
  i : Nat
  entry : Nat
  next : Array Int
  deriving Lean.FromJson, Inhabited
structure Group where
  name : String
  n : Nat
  bases : Array Nat
  entry : Nat
  outputs : Array Nat
  callers : Array Caller
  dataBase : Nat
  dataExits : Array Int
  localEntry : Nat
  localType : String
  register : String
  digit : Nat
  op : String
  deriving Lean.FromJson, Inhabited

def localGraph (g : Group) : Circuit :=
  if g.localType=="flag" then RegisterFlagLogic.circuit else RegisterCell.circuit
def localPos (g : Group) : Position := rawPosition (Int.ofNat g.localEntry)
def dataOut (g : Group) (e : Nat) : Position := rawPosition g.dataExits[e]!
def baddr (g : Group) (b : Bool) : Nat := g.bases[b.toNat]!
def readPos (g : Group) (b : Bool) (p : Position) :=
  shiftPos (baddr g b) Position.exit p
def readEntry (g : Group) (i : Nat) := readPos g false (ReadMarker.callerEntry i)
def readResult (g : Group) (i : Nat) (b : Bool) : Position :=
  rawPosition g.callers[i]!.next[b.toNat]!
def readOut (g : Group) (b : Bool) (e : Nat) : Position :=
  if e=0 then .exit 1 else
  let i := (e-1)/3
  match (e-1)%3 with
  | 0 => readPos g (!b) (ReadMarker.clearEntry i)
  | 1 => if b then rawPosition (Int.ofNat g.entry) else readPos g true (ReadMarker.callerEntry i)
  | _ => readResult g i (!b)

def writePos (g : Group) (p : Position) := shiftPos (baddr g false) Position.exit p
def writeEntry (g : Group) (i : Nat) := writePos g (CallMarker.callerEntry i)
def writeResult (g : Group) (i : Nat) : Position := rawPosition g.callers[i]!.next[0]!
def writeOut (g : Group) (e : Nat) : Position :=
  if e=0 then .exit 1 else if e=1 then rawPosition (Int.ofNat g.entry) else writeResult g (e-2)

theorem read_hit (g : Group) (i : Nat) (b : Bool) :
    readOut g b (3*i+1)=readPos g (!b) (ReadMarker.clearEntry i) := by simp [readOut]
theorem read_arm (g : Group) (i : Nat) (b : Bool) :
    readOut g b (3*i+2)=if b then rawPosition (Int.ofNat g.entry) else readPos g true (ReadMarker.callerEntry i) := by
  have e : (3*i+1)/3=i := by omega
  have m : (3*i+1)%3=1 := by omega
  simp [readOut,e,m]
theorem read_clear (g : Group) (i : Nat) (b : Bool) :
    readOut g b (3*i+3)=readResult g i (!b) := by
  have e : (3*i+2)/3=i := by omega
  have m : (3*i+2)%3=2 := by omega
  simp [readOut,e,m]

theorem write_arm (g : Group) : writeOut g 1=rawPosition (Int.ofNat g.entry) := rfl
theorem write_return (g : Group) (i : Nat) : writeOut g (i+2)=writeResult g i := by simp [writeOut]

/-- Static evidence is separate from retained state. All declared
    result routes and local graph slices are verified from actual wires. -/
def coreCheck (d : Compact) (g : Group) : Bool :=
  decide (g.n>0) && decide (g.dataBase+(localGraph g).sites.length≤baddr g false) &&
  decide (rawPosition (Int.ofNat g.entry)=shiftPos g.dataBase Position.exit (localPos g)) &&
  shapeCheck d g.dataBase (localGraph g) (dataOut g) &&
  quietRegion d g.dataBase (localGraph g).sites.length && sharedCheck (localGraph g)

def readCheck (d : Compact) (g : Group) (zout : Nat) : Bool :=
  coreCheck d g && decide (baddr g true=baddr g false+6*g.n) &&
  decide (dataOut g zout=readPos g false (ReadMarker.scanEntry g.n)) &&
  decide (dataOut g (zout+1)=readPos g true (ReadMarker.scanEntry g.n)) &&
  shapeCheck d (baddr g false) (ReadMarker.bank g.n) (readOut g false) &&
  shapeCheck d (baddr g true) (ReadMarker.bank g.n) (readOut g true) &&
  quietRegion d (baddr g false) (ReadMarker.bank g.n).sites.length &&
  quietRegion d (baddr g true) (ReadMarker.bank g.n).sites.length &&
  sharedCheck (ReadMarker.bank g.n)

def writeCheck (d : Compact) (g : Group) (e : Nat) : Bool :=
  coreCheck d g && decide (dataOut g e=writePos g (CallMarker.scanEntry g.n)) &&
  shapeCheck d (baddr g false) (CallMarker.bank g.n) (writeOut g) &&
  quietRegion d (baddr g false) (CallMarker.bank g.n).sites.length &&
  sharedCheck (CallMarker.bank g.n)

theorem static_read {d : Compact} {g : Group} {zout : Nat}
    (checked : readCheck d g zout=true) {i : Nat} (hi : i<g.n)
    (left data gap tail : List Nat) (b : Bool) (cost half : Nat) (positive : 0<cost)
    (dataBase : left.length=g.dataBase)
    (dataLen : data.length=(localGraph g).sites.length)
    (bankBase : CPUReadCallProjected.bank0 left data gap=baddr g false)
    (len : (CPUReadCallProjected.state left data gap tail g.n none none).length=(decode d).sites.length)
    (h : meter (localGraph g) cost ⟨localPos g,data⟩ =
      some ⟨⟨.exit (zout+b.toNat),data⟩,half,half⟩) :
    Segment d ⟨readEntry g i,CPUReadCallProjected.state left data gap tail g.n none none⟩
      (6+6+cost+(12*(g.n-1-i)+2)+10)
      ⟨⟨readResult g i b,CPUReadCallProjected.state left data gap tail g.n none none⟩,
        3+3+half+(6*(g.n-1-i)+1)+5,3+3+half+(6*(g.n-1-i)+1)+5⟩ := by
  simp only [readCheck,Bool.and_eq_true,decide_eq_true_eq] at checked
  rcases checked with ⟨⟨⟨⟨⟨⟨⟨⟨core,bankAddr⟩,ret0⟩,ret1⟩,shape0⟩,shape1⟩,quiet0⟩,quiet1⟩,shared⟩
  simp only [coreCheck,Bool.and_eq_true,decide_eq_true_eq] at core
  rcases core with ⟨⟨⟨⟨⟨_,_⟩,entryEq⟩,shapeData⟩,quietData⟩,sharedData⟩
  have base1 : CPUReadCallProjected.bank1 left data gap g.n=baddr g true := by
    simp [CPUReadCallProjected.bank1,bankBase,bankAddr]
  have arm0 : readOut g false (3*i+2)=CPUReadCallProjected.port
      (CPUReadCallProjected.bank1 left data gap g.n) (ReadMarker.callerEntry i) := by
    rw [read_arm]; simp [base1,readPos,CPUReadCallProjected.port]
  have arm1 : readOut g true (3*i+2)=CPUReadCallProjected.port left.length (localPos g) := by
    rw [read_arm]; simpa [dataBase,CPUReadCallProjected.port] using entryEq
  have readEnd : dataOut g (zout+b.toNat)=CPUReadCallProjected.port
      (if b then CPUReadCallProjected.bank1 left data gap g.n else CPUReadCallProjected.bank0 left data gap)
      (ReadMarker.scanEntry g.n) := by
    cases b <;> simp [ret0,ret1,readPos,CPUReadCallProjected.port,base1,bankBase]
  have hit : (if b then readOut g true else readOut g false) (3*i+1)=
      CPUReadCallProjected.port (if b then CPUReadCallProjected.bank0 left data gap else CPUReadCallProjected.bank1 left data gap g.n)
      (ReadMarker.clearEntry i) := by
    cases b <;> simp [read_hit,readPos,CPUReadCallProjected.port,base1,bankBase]
  have r := CPUReadCallProjected.read_call_segment d (localGraph g) (dataOut g)
      (readOut g false) (readOut g true) left data gap tail g.n i (zout+b.toNat) b
      (localPos g) cost half positive hi dataLen len
      (dataBase ▸ shapeData) (bankBase ▸ shape0) (base1 ▸ shape1)
      (dataBase ▸ quietData) (bankBase ▸ quiet0) (base1 ▸ quiet1)
      (sharedCheck_sound sharedData) (sharedCheck_sound shared)
      arm0 arm1 readEnd hit h
  cases b <;> simpa [readEntry,readPos,CPUReadCallProjected.port,bankBase,read_clear] using r


theorem static_write {d : Compact} {g : Group} {e : Nat}
    (checked : writeCheck d g e=true) {i : Nat} (hi : i<g.n)
    (left old new gap tail : List Nat) (cost half : Nat) (positive : 0<cost)
    (dataBase : left.length=g.dataBase)
    (dataLen : old.length=(localGraph g).sites.length) (newLen : new.length=old.length)
    (bankBase : CPUWriteCallSegment.bankBase left old gap=baddr g false)
    (len : (CPUWriteCallSegment.state left old gap tail g.n none).length=(decode d).sites.length)
    (h : meter (localGraph g) cost ⟨localPos g,old⟩ =
      some ⟨⟨.exit e,new⟩,half,half⟩) :
    Segment d ⟨writeEntry g i,CPUWriteCallSegment.state left old gap tail g.n none⟩
      (6+cost+(8*(g.n-1-i)+2))
      ⟨⟨writeResult g i,CPUWriteCallSegment.state left new gap tail g.n none⟩,
        3+half+(4*(g.n-1-i)+1),3+half+(4*(g.n-1-i)+1)⟩ := by
  simp only [writeCheck,Bool.and_eq_true,decide_eq_true_eq] at checked
  rcases checked with ⟨⟨⟨⟨core,ret⟩,shapeBank⟩,quietBank⟩,shared⟩
  simp only [coreCheck,Bool.and_eq_true,decide_eq_true_eq] at core
  rcases core with ⟨⟨⟨⟨⟨_,_⟩,entryEq⟩,shapeData⟩,quietData⟩,sharedData⟩
  have arm : writeOut g 1=CPUWriteCallSegment.port left.length (localPos g) := by
    rw [write_arm]; simpa [dataBase,CPUWriteCallSegment.port] using entryEq
  have endEq : dataOut g e=CPUWriteCallSegment.port (CPUWriteCallSegment.bankBase left old gap) (CallMarker.scanEntry g.n) := by
    simpa [writePos,CPUWriteCallSegment.port,bankBase] using ret
  have r := CPUWriteCallSegment.write_call_segment d (localGraph g) (dataOut g) (writeOut g)
    left old new gap tail g.n i e (localPos g) cost half positive hi dataLen newLen len
    (dataBase ▸ shapeData) (bankBase ▸ shapeBank)
    (dataBase ▸ quietData) (bankBase ▸ quietBank)
    (sharedCheck_sound sharedData) (sharedCheck_sound shared)
    arm endEq h
  simpa [writeEntry,writePos,CPUWriteCallSegment.port,bankBase,write_return] using r

#print axioms static_write
#print axioms static_read
end MarbleCore.CPUStaticGroup
