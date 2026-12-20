import Std
import TagWiring

namespace UMC.CallerTag

inductive Lane where | zero | positive
  deriving DecidableEq, Repr

inductive Entry where
  | read (lane : Lane)
  | arm
  | clear (lane : Lane)
  deriving DecidableEq, Repr

def Entry.index : Entry → Nat
  | .read .zero => 0 | .read .positive => 1 | .arm => 2
  | .clear .zero => 3 | .clear .positive => 4

def bitNat (b : Bool) : Nat := if b then 1 else 0

/-- Retained tag appears in four physical leaves: A/B in the first
    reader pair and A/B in the second. The other 28 start solid. -/
def initial (marked : Bool) : Nat :=
  2^32 - 1 - (1 + 2 + 2^16 + 2^17) + bitNat marked * (1 + 2 + 2^16 + 2^17)

structure Config where
  pos : Nat
  bits : Nat
  deriving DecidableEq, Repr

def inlet (e : Entry) (bits : Nat) : Config := ⟨Table.entry[e.index]!, bits⟩
def begin (e : Entry) (marked : Bool) : Config := inlet e (initial marked)

/-- All output positions 64–70 are distinct. In particular a clear on
    one lane cannot return through the other lane's fixed continuation. -/
def result (e : Entry) (marked : Bool) : Nat :=
  match e with
  | .read .zero => 64 + bitNat marked
  | .read .positive => 66 + bitNat marked
  | .arm => 68
  | .clear .zero => 69
  | .clear .positive => 70

def retained (e : Entry) (marked : Bool) : Bool :=
  match e with
  | .read _ => marked
  | _ => !marked

def time : Entry → Nat
  | .read _ => 44
  | _ => 28

def oldAt (cfg : Config) : Bool := (cfg.bits / 2 ^ (cfg.pos / 2)) % 2 == 1

/-- The line always follows its own wire; the switch follows the old
    value. Both flip exactly the traversed leaf. -/
def tick (s : Config) : Option Config :=
  if s.pos < 64 then
    let site := s.pos / 2
    let old := oldAt s
    let index := 3 * site + if s.pos % 2 == 0 then 0 else 1 + bitNat old
    some ⟨Table.destination index, (if old then s.bits - 2 ^ site else s.bits + 2 ^ site)⟩
  else none

def run : Nat → Config → Option Config
  | 0, s => some s
  | n+1, s => (tick s).bind (run n)

set_option maxRecDepth 3500 in
theorem transition (e : Entry) (marked : Bool) :
    run (time e) (begin e marked) = some ⟨result e marked, initial (retained e marked)⟩ := by
  cases e with
  | read lane => cases lane <;> cases marked <;> rfl
  | arm => cases marked <;> rfl
  | clear lane => cases lane <;> cases marked <;> rfl

theorem probeUnarmed (lane : Lane) :
    run 44 (begin (.read lane) false) =
      some ⟨result (.read lane) false, initial false⟩ :=
  transition (.read lane) false

theorem probeArmed (lane : Lane) :
    run 44 (begin (.read lane) true) =
      some ⟨result (.read lane) true, initial true⟩ :=
  transition (.read lane) true

theorem armUnmarked :
    run 28 (begin .arm false) = some ⟨68,initial true⟩ :=
  transition .arm false

theorem clearArmed (lane : Lane) :
    run 28 (begin (.clear lane) true) =
      some ⟨result (.clear lane) true, initial false⟩ :=
  transition (.clear lane) true

abbrev Visit := Nat × Bool × Bool

def observeTrace : Nat → Config → List Visit
  | 0, _ => []
  | n+1, s => match tick s with
    | none => []
    | some next => (s.pos / 2, s.pos % 2 == 1, oldAt s) :: observeTrace n next

#print axioms transition
#print axioms armUnmarked
#print axioms probeUnarmed
#print axioms clearArmed
end UMC.CallerTag
