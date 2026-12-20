import Std
import Wiring

namespace UMC.ConditionalMemory
set_option maxRecDepth 1500
set_option maxHeartbeats 3000000

inductive Request where
  | c0a0 | c0a1 | c1a0 | c1a1
  deriving DecidableEq, Repr

def Request.index : Request → Nat
  | .c0a0 => 0 | .c0a1 => 1 | .c1a0 => 2 | .c1a1 => 3

def Request.caller : Request → Nat
  | .c0a0 | .c0a1 => 0
  | .c1a0 | .c1a1 => 1

def Request.address : Request → Nat
  | .c0a0 | .c1a0 => 0
  | .c0a1 | .c1a1 => 1

structure Word where
  left : Bool
  right : Bool
  deriving DecidableEq, Repr

def Word.at (word : Word) (r : Request) : Bool :=
  if r.address == 0 then word.left else word.right

def Word.set (word : Word) (r : Request) : Word :=
  if r.address == 0 then {word with left := true} else {word with right := true}

/-- Packing is just representation: each position is one original leaf bit. -/
def marker (i : Nat) := 2 ^ i

def pairMask (i : Nat) : Nat := marker i + marker (i + 1)

def cloneMask (i stride : Nat) : Nat := pairMask i + pairMask (i + stride)

def bitNat (b : Bool) : Nat := if b then 1 else 0

/-- All pairs except payload replicas and retained tags start solid. -/
def payloadMask : Nat := cloneMask 0 14 + cloneMask 28 14

def tagMask : Nat :=
  cloneMask 56 16 + cloneMask 88 16 + cloneMask 120 16 + cloneMask 152 16

def initBits (word : Word) : Nat :=
  marker Table.size - 1 - (payloadMask + tagMask + pairMask 184)
  + bitNat word.left * cloneMask 0 14 + bitNat word.right * cloneMask 28 14

def atMerge (word : Word) (r : Request) : Nat :=
  initBits word + cloneMask (56 + 32 * r.index) 16 + bitNat (word.at r) * pairMask 184

/-- A position below 376 is the line/switch inlet of one leaf. Larger
    positions denote public outputs. The observed first two payload
    addresses visited are tracked as a two-bit mask, not used for routing. -/
structure State where
  pos : Nat
  bits : Nat
  touched : Nat := 0
  deriving DecidableEq, Repr

def visit (site : Nat) (mask : Nat) : Nat :=
  if site < 28 && mask % 2 == 0 then mask + 1
  else if 28 ≤ site && site < 56 && mask < 2 then mask + 2 else mask

def entry (word : Word) (r : Request) : State :=
  ⟨Table.entries[r.index]!, initBits word, 0⟩

def completion (word : Word) (r : Request) : Nat :=
  2 * Table.size + 2 * r.caller + bitNat (word.at r)

def step (cut : Option Nat) (s : State) : Option State :=
  if s.pos < 2 * Table.size then
    let site := s.pos / 2
    let toggle := marker site
    let old := (s.bits / toggle) % 2 == 1
    let out := 3 * site + if s.pos % 2 == 0 then 0 else 1 + bitNat old
    if cut == some out then none else
      some ⟨Table.destination out, (if old then s.bits - toggle else s.bits + toggle), visit site s.touched⟩
  else none

def run (cut : Option Nat) : Nat → State → Option State
  | 0, state => some state
  | n + 1, state => (step cut state).bind (run cut n)

def toMerge (old : Bool) : Nat := if old then 74 else 68

def toOutput (old : Bool) (r : Request) : Nat :=
  (if old then 74 else 108) + 44 * r.index

/-- Transit counts compose by following the deterministic wires; an
    absent transition cannot be skipped by the later segment. -/
theorem run_add (cut : Option Nat) (n m : Nat) (s : State) :
    run cut (n + m) s = (run cut n s).bind (run cut m) := by
  induction n generalizing s with
  | zero => simp [run]
  | succ n ih =>
    rw [Nat.succ_add]
    cases h : step cut s with
    | none => simp [run, h]
    | some next => simpa [run, h] using ih next

theorem chain {cut : Option Nat} {n m : Nat} {entry mid fin : State}
    (first : run cut n entry = some mid) (second : run cut m mid = some fin) :
    run cut (n + m) entry = some fin := by
  rw [run_add, first]
  exact second

end UMC.ConditionalMemory
