import CM2Dispatch
import TaggedTrace

namespace UMC.CM2Flat

open UMC.CM2Dispatch

/-- Passive observer. Regions 0,1 identify banks, regions 2 onward
    identify caller tags. Connectors are named by kind and region/caller. -/
inductive Event
  | leaf (region site : Nat) (switch old : Bool)
  | connector (kind place lane : Nat)
  deriving DecidableEq, Repr

def sideIndex : UMC.CounterDispatch.Side → Nat
  | .a => 0 | .b => 1

def leaf (region : Nat) (c : L.Config) : Event :=
  .leaf region (c.pos / 2) (c.pos % 2 == 1) (UMC.CallerTag.oldAt c)

def outIndex : UMC.CounterTagged.Output → Nat
  | .incremented => 0 | .zero => 1 | .decremented => 2 | .overflow => 3

def laneIndex : UMC.CallerTag.Lane → Nat
  | .zero => 0 | .positive => 1

def observe : State → Option Event
  | .ready pc .. => some (.connector 0 pc 0)
  | .arming pc _ _ _ active =>
    some (if active.pos == 68 then .connector 1 pc 0 else leaf (pc+2) active)
  | .banking side _ _ (.done out ..) => some (.connector 2 (sideIndex side) (outIndex out))
  | .banking side _ _ active =>
    (UMC.CounterTagged.observe active).map fun (site,switch,old) => .leaf (sideIndex side) site switch old
  | .selecting _ (.visiting past active _) => some (leaf (past.length+2) active)
  | .selecting _ (.done (.selected lane caller) _) => some (.connector 3 caller (laneIndex lane))
  | _ => none

def trace (p : Program) : Nat → State → List Event
  | 0, _ => []
  | n+1, s =>
    match observe s, tick p s with
    | some e, some next => e :: trace p n next
    | _, _ => []

end UMC.CM2Flat
