import TreeRAM12Costs
import RegisterBank

/-! Serial dynamic-address 2-word RAM and 2-bit external register.
For each bit, LOAD reads the selected memory cell and wires the actual
read outlet to the register W0/W1 entry. STORE reads the register and
wires that bit through an address router to the selected RAM W0/W1 entry.
Each bit's completed write continues to the next bit. There is one final
LOAD exit and one final STORE exit; the return value lives in retained
register bits, never in a host variable or exponentially wide word exit.

All 12 blocks are RegisterCell's literal proved 16-site cells. Six
duplicated address cells support LOAD0,LOAD1 and STORE(bit,sourceValue).
Address SET0/SET1 is a real traversal through all six copies. -/
namespace MarbleCore.SerialRAM12
open PriorArt Certificate HierarchicalReceipt Common
open OneBarrelReceiptAdapter
open RegisterCell

/-- Offset one proved cell's input to an actual cell instance. -/
def call (r : Nat) (op : RegisterCell.Operation) : Position :=
  match RegisterCell.entry op with
  | .inlet s p => .inlet (16*r+s) p
  | .exit p => .exit p -- unreachable for the three declared operations

def memory (a i : Nat) : Nat := 6 + 2*a+i
def extReg (i : Nat) : Nat := 10+i
def writeValue (v : Nat) : RegisterCell.Operation := if v = 0 then .write0 else .write1

/-- Every continuation depends only on the fixed cell identity and the
observed exit port. No retained store is consulted by wiring. -/
def continuation (r o : Nat) : Position :=
  if r < 6 then
    if o < 2 then
      if r < 2 then call (memory o r) .read
      else call (memory o ((r-2)/2)) (writeValue ((r-2)%2))
    else
      if r < 5 then call (r+1) (writeValue (o-2))
      else .exit o -- 2/3 are SETADDR0/SETADDR1 completion
  else if r < 10 then
    let i := (r-6)%2
    if o < 2 then call (extReg i) (writeValue o)
    else if i = 0 then call (extReg 1) .read else .exit 1
  else
    let i := r-10
    if o < 2 then call (2+2*i+o) .read
    else if i = 0 then call 1 .read else .exit 0

def liftPos (r : Nat) (p : Position) : Position :=
  match p with
  | .inlet s j => .inlet (16*r+s) j
  | .exit o => continuation r o

set_option maxRecDepth 30000
set_option maxHeartbeats 2000000
def layout : Circuit :=
  ⟨(List.range 12).flatMap fun r =>
    RegisterCell.circuit.sites.map fun s => ⟨s.component,s.wires.map (liftPos r)⟩,4⟩

theorem layout_valid : FlatImport.validSL layout = true := by decide
theorem layout_count : layout.sites.length = 192 := by decide

def loadEntry : Position := call 0 .read
def storeEntry : Position := call (extReg 0) .read
def setAddressEntry (v : Nat) : Position := call 0 (writeValue v)

def word (x : Fin 4) : List Bool := [x.val % 2 == 1,x.val / 2 == 1]
def addressBit (a : Fin 2) : Bool := a.val == 1

/-- Six identical address bits, two actual memory words, actual exterior
register word, in physical cell order. Ready auxiliary bits are fixed. -/
def logical (a : Fin 2) (x y d : Fin 4) : List Bool :=
  List.replicate 6 (addressBit a) ++ word x ++ word y ++ word d
def retained (a : Fin 2) (x y d : Fin 4) : List Nat :=
  RegisterBank.readyStateBank (logical a x y d)

def config (p : Position) (a : Fin 2) (x y d : Fin 4) : Config :=
  ⟨p,retained a x y d⟩

def selected (a : Fin 2) (x y : Fin 4) : Fin 4 := if a.val = 0 then x else y

def loadExpected (a : Fin 2) (x y _d : Fin 4) : Config :=
  config (.exit 0) a x y (selected a x y)

def storeExpected (a : Fin 2) (x y d : Fin 4) : Config :=
  config (.exit 1) a (if a.val=0 then d else x) (if a.val=1 then d else y) d

def addressExpected (v : Fin 2) (x y d : Fin 4) : Config :=
  config (.exit (2+v.val)) v x y d

/-- Observe each literal entry to the exterior register or RAM from
another cell, recording which bit was written and which value was
carried. The operation itself never consults this observer. -/
structure CutWrite where
  target : Nat
  value : Nat
  deriving DecidableEq, Repr

def boundaryWrite (e : Event) : Option CutWrite :=
  match e.next with
  | .inlet site port =>
    let r := site/16
    let src := e.site/16
    if src = r then none else
      if r < 6 then none else
        if 2*(site%16)+port = 19 then some ⟨r,0⟩
        else if 2*(site%16)+port = 27 then some ⟨r,1⟩
        else none
  | .exit _ => none

def transcript (es : List Event) : List CutWrite := es.filterMap boundaryWrite

def loadCut (a : Fin 2) (x y : Fin 4) : List CutWrite :=
  let v := selected a x y
  [⟨extReg 0,v.val%2⟩,⟨extReg 1,v.val/2⟩]

def storeCut (a : Fin 2) (d : Fin 4) : List CutWrite :=
  [⟨memory a.val 0,d.val%2⟩,⟨memory a.val 1,d.val/2⟩]

def hamming2 (x y : Fin 4) : Nat :=
  (if x.val%2 = y.val%2 then 0 else 1) + (if x.val/2 = y.val/2 then 0 else 1)

def transferCalls (a : Fin 2) (x y d : Fin 4) : Nat :=
  64 + 10*hamming2 (selected a x y) d

def addressCalls (old new : Fin 2) : Nat :=
  if old = new then 48 else 108

/-- Trace generation and exact independent replay check the actual
machine with its whole retained state. Costs include both reads and
writes, not just the calls at the selected word. -/
def audit (s f : Config) (n : Nat) (cut : List CutWrite) : Bool :=
  match TreeRAM12.trace layout 200 s with
  | none => false
  | some (es,z) => decide (z = f) &&
    decide (nextBoundaryReplay layout ready es s = some f) &&
    decide (es.length = n) && decide (transcript es = cut) &&
    decide (TreeRAM12.contacts es = 7*n)

theorem audit_sound {s f : Config} {n : Nat} {cut : List CutWrite}
    (h : audit s f n cut = true) :
    ∃ es, replay layout es s = some f ∧
      FirstExit (advance layout) (fun z => ready z = true) s f n ∧
      es.length = n ∧ transcript es = cut ∧ TreeRAM12.contacts es = 7*n := by
  unfold audit at h
  cases ht : TreeRAM12.trace layout 200 s with
  | none => simp [ht] at h
  | some p =>
    rcases p with ⟨es,z⟩
    simp [ht] at h
    have q := nextBoundary_sound h.1.1.1.2
    refine ⟨es,q.1,?_,h.1.1.2,h.1.2,h.2⟩
    rw [← h.1.1.2]
    exact q.2

end MarbleCore.SerialRAM12
