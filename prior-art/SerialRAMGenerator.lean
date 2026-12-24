import SerialRAMRouting

/-! A constructive *candidate* generalization of the bounded serial RAM.
Each context has a complete static binary address decoder tree. No
macro result is used by the fixed wire table. The number of routing
contexts is 3*w: LOAD for each bit, STORE for each bit and observed
source bit. Local cell contracts transport the bit by real outlet.
The decoder and full layout contracts remain to be proved parametrically. -/
namespace MarbleCore.SerialRAMGenerator
open PriorArt Certificate HierarchicalReceipt Common
open RegisterCell RegisterBank

structure Shape where
  k : Nat
  w : Nat

def words (s : Shape) : Nat := 2^s.k
def nodes (s : Shape) : Nat := words s-1
def contexts (s : Shape) : Nat := 3*s.w
def addrCells (s : Shape) : Nat := contexts s * nodes s
def memoryCells (s : Shape) : Nat := words s * s.w
def allCells (s : Shape) : Nat := addrCells s + memoryCells s + s.w

def mem (s : Shape) (a i : Nat) : Nat := addrCells s + s.w*a+i
def ext (s : Shape) (i : Nat) : Nat := addrCells s + memoryCells s + i
def node (s : Shape) (ctx h : Nat) : Nat := ctx*nodes s+h

def call (r : Nat) (op : Operation) : Position := SerialRAM12.call r op
def writeValue (v : Nat) : Operation := SerialRAM12.writeValue v
def depth (h : Nat) : Nat := Nat.log2 (h+1)
def firstAtDepth (d : Nat) : Nat := 2^d-1

def contextDestination (s : Shape) (ctx addr : Nat) : Position :=
  if ctx < s.w then call (mem s addr ctx) .read
  else call (mem s addr ((ctx-s.w)/2)) (writeValue ((ctx-s.w)%2))

def decoderEntry (s : Shape) (ctx : Nat) : Position :=
  if nodes s = 0 then contextDestination s ctx 0 else call (node s ctx 0) .read

/-- The write continuation moves to the next physical address replica
of the SAME depth: first advance within that level of the current tree,
then start the same level in the next context. All decisions here are
made from static addresses and exit number, not runtime storage. -/
def nextAddressWrite (s : Shape) (ctx h v : Nat) : Position :=
  let d := depth h
  if h+1 < firstAtDepth (d+1) then call (node s ctx (h+1)) (writeValue v)
  else if ctx+1 < contexts s then call (node s (ctx+1) (firstAtDepth d)) (writeValue v)
  else .exit (2+2*d+v)

def continuation (s : Shape) (r o : Nat) : Position :=
  if r < addrCells s then
    let ctx := r/nodes s
    let h := r%nodes s
    if o < 2 then
      let child := 2*h+1+o
      if child < nodes s then call (node s ctx child) .read
      else contextDestination s ctx (child-nodes s)
    else nextAddressWrite s ctx h (o-2)
  else if r < addrCells s + memoryCells s then
    let i := (r-addrCells s)%s.w
    if o < 2 then call (ext s i) (writeValue o)
    else if i+1 < s.w then call (ext s (i+1)) .read else .exit 1
  else
    let i := r-(addrCells s + memoryCells s)
    if o < 2 then decoderEntry s (s.w+2*i+o)
    else if i+1 < s.w then decoderEntry s (i+1) else .exit 0

def liftPos (s : Shape) (r : Nat) : Position → Position
  | .inlet id p => .inlet (16*r+id) p
  | .exit o => continuation s r o

def exitWire (s : Shape) (p : Nat) : Position :=
  continuation s (p/4) (p%4)

/-- Use the proved disjoint bank, then redirect only its external wires.
No new primitive state or transition is introduced by composition. -/
def layout (s : Shape) : Circuit :=
  { SerialRAM12.redirect (bankCircuit (allCells s)) (exitWire s) with exitCount := 2+2*s.k }

def loadEntry (s : Shape) : Position := decoderEntry s 0
def storeEntry (s : Shape) : Position := call (ext s 0) .read
def setAddressBitEntry (s : Shape) (bit v : Nat) : Position :=
  call (node s 0 (firstAtDepth bit)) (writeValue v)

def bitAt (a i : Nat) : Bool := (a / 2^i) % 2 == 1

def logical (s : Shape) (a : Nat) (memWords : List Nat) (extWord : Nat) : List Bool :=
  (List.range (addrCells s)).map (fun r => bitAt a (s.k-1-depth (r%nodes s))) ++
  (List.range (words s)).flatMap (fun r =>
    (List.range s.w).map (fun i => bitAt (memWords[r]?.getD 0) i)) ++
  (List.range s.w).map (bitAt extWord)

def retained (s : Shape) (a : Nat) (memWords : List Nat) (extWord : Nat) : List Nat :=
  readyStateBank (logical s a memWords extWord)

/-- Static site count is exact, even for unqualified shapes. Validation
of every generated wire, storage and operation remains separate. -/
theorem sites_count (s : Shape) : (layout s).sites.length = 16*allCells s := by
  simp [layout,SerialRAM12.redirect]

/-- A decoder hop's literal child number, as used by the static
continuation. The full repeated-halving proof is the next contract. -/
def child (h b : Nat) : Nat := 2*h+1+b

theorem leaf_address (k a : Nat) :
    (2^k-1+a)-(2^k-1) = a := by omega

#print axioms sites_count
#print axioms leaf_address
end MarbleCore.SerialRAMGenerator
