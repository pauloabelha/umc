import TreeRAM12Costs
import RegisterCell

/-! One retained address data cell shared by several callers instead of
replicating the address data per decoder node. Two one-hot marker banks
restore the actual caller and the observed bit. This exchanges update
cost for caller scanning cost; it is not a logarithmic routing claim. -/
namespace MarbleCore.SharedAddress
open PriorArt Certificate HierarchicalReceipt Common OneBarrelReceiptAdapter
open RegisterCell

def markId (m side i : Nat) : Nat := side*m+i
def room (r j p : Nat) : Position := .inlet (6*r+j) p
def scan (r : Nat) : Position := room r 1 1
def setMark (r : Nat) : Position := room r 2 1
def restoreMark (r : Nat) : Position := room r 0 1
def clearMark (r : Nat) : Position := room r 4 1
def dataBase (m : Nat) : Nat := 12*m

def dataEntry (m : Nat) (op : Operation) : Position :=
  match entry op with
  | .inlet r p => .inlet (dataBase m+r) p
  | .exit e => .exit e

/-- Same two-pair entry duplications as Builder.reader with one write
entrance, retargeted to marker set, skipped-mark restore, and twin clear.
A true scan already cleared the active marker and goes directly to the
other bank's clear entry. -/
def markerRows (m side i : Nat) : List Site :=
  let r := markId m side i
  let twin := markId m (1-side) i
  let setOut := if side=0 then setMark twin else dataEntry m .read
  let restoreOut := if i+1<m then scan (r+1) else .exit (2*m+2)
  let clearOut := .exit (2*i+(1-side))
  [⟨ScopedHierarchy.sl,[restoreMark r,clearMark twin,room r 1 0]⟩,
   ⟨ScopedHierarchy.sl,[room r 3 1,room r 3 1,room r 0 0]⟩,
   ⟨ScopedHierarchy.sl,[setOut,room r 2 1,room r 3 0]⟩,
   ⟨ScopedHierarchy.sl,[room r 5 1,room r 0 1,room r 2 0]⟩,
   ⟨ScopedHierarchy.sl,[clearOut,room r 4 1,room r 5 0]⟩,
   ⟨ScopedHierarchy.sl,[restoreOut,room r 0 1,room r 4 0]⟩]

def dataWire (m : Nat) : Position → Position
  | .inlet r p => .inlet (dataBase m+r) p
  | .exit o => if o<2 then scan (markId m o 0) else .exit (2*m+o-2)

def circuit (m : Nat) : Circuit :=
  ⟨([0,1].flatMap fun side => (List.range m).flatMap fun i => markerRows m side i) ++
    (RegisterCell.circuit.sites.map fun s => ⟨s.component,s.wires.map (dataWire m)⟩),
    2*m+3⟩

def markerReady : List Nat := [0,0,1,1,1,1]
def retained (m : Nat) (b : Bool) : List Nat :=
  (List.replicate (2*m) markerReady).flatten ++ readyState b
def readStart (m i : Nat) (b : Bool) : Config :=
  ⟨setMark (markId m 0 i),retained m b⟩
def readFinish (m i : Nat) (b : Bool) : Config :=
  ⟨.exit (2*i+b.toNat),retained m b⟩
def writeStart (m : Nat) (old new : Bool) : Config :=
  ⟨dataEntry m (if new then .write1 else .write0),retained m old⟩
def writeFinish (m : Nat) (new : Bool) : Config :=
  ⟨.exit (2*m+new.toNat),retained m new⟩

def readCalls (i : Nat) : Nat := 36+12*i
def writeCalls (old new : Bool) : Nat := if old=new then 8 else 18

def audit (m : Nat) (s f : Config) (n : Nat) (out : Nat) : Bool :=
  TreeRAM12.certify (circuit m) s f &&
    TreeRAM12.meterCheck (circuit m) s f n [out]

set_option maxRecDepth 30000
set_option maxHeartbeats 4000000

theorem four_valid : FlatImport.validSL (circuit 4) = true := by decide
theorem four_size : (circuit 4).sites.length = 64 := by decide

theorem read_checked :
    ∀ (i : Fin 4) (b : Bool),
      audit 4 (readStart 4 i.val b) (readFinish 4 i.val b) (readCalls i.val)
        (2*i.val+b.toNat) = true := by decide +kernel

theorem write_checked :
    ∀ (old new : Bool),
      audit 4 (writeStart 4 old new) (writeFinish 4 new) (writeCalls old new)
        (8+new.toNat) = true := by decide +kernel

theorem audit_sound {m : Nat} {s f : Config} {n out : Nat}
    (h : audit m s f n out = true) :
    ∃ es, replay (circuit m) es s = some f ∧
      FirstExit (Certificate.advance (circuit m)) (fun z => ready z = true) s f n ∧
      es.length = n ∧ TreeRAM12.cut es = [out] ∧ TreeRAM12.contacts es = 7*n := by
  simp only [audit,Bool.and_eq_true] at h
  exact TreeRAM12.meter_sound h.1 h.2

theorem read_honest (i : Fin 4) (b : Bool) :
    ∃ es, replay (circuit 4) es (readStart 4 i.val b) = some (readFinish 4 i.val b) ∧
      FirstExit (Certificate.advance (circuit 4)) (fun z => ready z = true)
        (readStart 4 i.val b) (readFinish 4 i.val b) (readCalls i.val) ∧
      es.length = readCalls i.val ∧ TreeRAM12.cut es = [2*i.val+b.toNat] ∧
      TreeRAM12.contacts es = 7*readCalls i.val := audit_sound (read_checked i b)

theorem write_honest (old new : Bool) :
    ∃ es, replay (circuit 4) es (writeStart 4 old new) = some (writeFinish 4 new) ∧
      FirstExit (Certificate.advance (circuit 4)) (fun z => ready z = true)
        (writeStart 4 old new) (writeFinish 4 new) (writeCalls old new) ∧
      es.length = writeCalls old new ∧ TreeRAM12.cut es = [8+new.toNat] ∧
      TreeRAM12.contacts es = 7*writeCalls old new := audit_sound (write_checked old new)

#print axioms read_honest
#print axioms write_honest
end MarbleCore.SharedAddress
