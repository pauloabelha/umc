import TapeCell
namespace UMCFormal.TwoCell

open UMCFormal.NondestructiveRead
open UMCFormal.TapeCell

inductive Cell where | zero | one deriving DecidableEq, Repr

/-- Twelve individual primitive bits across the two physical copies. -/
structure Memory where
  zero : Bits
  one : Bits
  deriving DecidableEq, Repr

inductive Track where
  | inside (cell : Cell) (position : Position)
  | leftTrap
  | rightOverflow
  deriving DecidableEq, Repr

abbrev Configuration := Track × Memory

def bits (m : Memory) : Cell → Bits
  | .zero => m.zero
  | .one => m.one

def set (m : Memory) (cell : Cell) (b : Bits) : Memory :=
  match cell with
  | .zero => {m with zero := b}
  | .one => {m with one := b}

def inlet (cell : Cell) (q : Control) : Track :=
  .inside cell (enter (entry q))

/-- An explicit finite wiring table, with two distinct boundary terminals. -/
def connector : Cell → Output → Track
  | .zero, .read false => .leftTrap
  | .zero, .read true => inlet .one .q0
  | .zero, .toggled => inlet .one .q1
  | .one, .read false => inlet .zero .q1
  | .one, .read true => .rightOverflow
  | .one, .toggled => .rightOverflow

/-- A physical tick runs one primitive, follows its designated wire and
    updates only its containing cell. Junctions supply no additional state. -/
def tick : Configuration → Option Configuration
  | (.inside cell p, m) => do
      let (p', b') ← advance (p, bits m cell)
      let next := match p' with
        | .exit output => connector cell output
        | _ => .inside cell p'
      return (next, set m cell b')
  | (.leftTrap, _) | (.rightOverflow, _) => none

def run : Nat → Configuration → Option Configuration
  | 0, cfg => some cfg
  | n+1, cfg => (tick cfg).bind (run n)

def start : Configuration := (inlet .zero .q0, ⟨init true, init false⟩)

theorem trace8 : run 8 start = some (inlet .one .q0, ⟨init true, init false⟩) := rfl

theorem trace20 : run 20 start = some (inlet .zero .q1, ⟨init true, init false⟩) := rfl

theorem trace30 : run 30 start = some (inlet .one .q1, ⟨init false, init false⟩) := rfl

theorem trace40 : run 40 start = some (.rightOverflow, ⟨init false, init true⟩) := rfl

theorem overflowHeld : run 41 start = none := rfl

theorem distinctLeftTrap :
    run 12 (inlet .zero .q0, ⟨init false, init true⟩) =
      some (.leftTrap, ⟨init false, init true⟩) := rfl

/-- An independently executable oracle applying the test table, not wires.
    Write commits before the end connector is encountered. -/
def oracle (cell : Cell) (q : Control) (m : Bool × Bool) : Track × (Bool × Bool) :=
  let old := match cell with | .zero => m.1 | .one => m.2
  let (move, nextBit) := target q old
  let next := match cell, move.direction with
    | .zero, .left => .leftTrap
    | .zero, .right => inlet .one move.control
    | .one, .left => inlet .zero move.control
    | .one, .right => .rightOverflow
  (next, match cell with | .zero => (nextBit, m.2) | .one => (m.1, nextBit))

def observe (c : Configuration) : Track × (Bool × Bool) :=
  (c.1, (c.2.zero.p0, c.2.one.p0))

/-- All 16 local cases (both locations, controls and two cell bits)
    coincide with the independent table, including terminal commits. -/
theorem agrees (i : Cell) (q : Control) (l r : Bool) :
  (run (transitCount q (match i with | .zero => l | .one => r))
      (inlet i q, ⟨init l,init r⟩)).map observe =
    some (oracle i q (l,r)) := by
  cases i <;> cases q <;> cases l <;> cases r <;> rfl

#print axioms agrees
#print axioms trace8
#print axioms trace20
#print axioms trace30
#print axioms trace40
#print axioms overflowHeld
#print axioms distinctLeftTrap

/-- A separately named experiment: the output of q1 on the left
    connects to right q0 instead of right q1. Its old design is unchanged. -/
def feedbackConnector (cell : Cell) (output : Output) : Track :=
  match cell, output with
  | .zero, .toggled => inlet .one .q0
  | _, _ => connector cell output

def feedbackTick : Configuration → Option Configuration
  | (.inside cell p, m) => do
      let (p', b') ← advance (p, bits m cell)
      let next := match p' with
        | .exit output => feedbackConnector cell output
        | _ => .inside cell p'
      return (next, set m cell b')
  | (.leftTrap, _) | (.rightOverflow, _) => none

def feedbackRun : Nat → Configuration → Option Configuration
  | 0, cfg => some cfg
  | n+1, cfg => (feedbackTick cfg).bind (feedbackRun n)

def feedbackStart : Configuration := (inlet .zero .q1, ⟨init false, init false⟩)

theorem feedback_first_write :
    feedbackRun 10 feedbackStart =
      some (inlet .one .q0, ⟨init true, init false⟩) := rfl

theorem feedback_back_to_written_cell :
    feedbackRun 22 feedbackStart =
      some (inlet .zero .q1, ⟨init true, init false⟩) := rfl

theorem feedback_second_write :
    feedbackRun 32 feedbackStart =
      some (inlet .one .q0, ⟨init false, init false⟩) := rfl

#print axioms feedback_first_write
#print axioms feedback_back_to_written_cell
#print axioms feedback_second_write

end UMCFormal.TwoCell
