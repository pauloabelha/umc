import CounterDispatch
import TaggedTrace

namespace UMC.CounterDispatch

/-- A passive identity-and-leaf observer. False labels bank A, true
    labels bank B. The three remaining fields follow TaggedTrace. -/
abbrev Visit := Bool × UMC.CounterTagged.Visit

def observe : State → Option Visit
  | .stopped _ _ => none
  | .inFlight side active _ =>
    (UMC.CounterTagged.observe active).map fun leaf => (side == .b, leaf)

def trace (w : Wiring) : Nat → State → List Visit
  | 0, _ => []
  | n + 1, s =>
    match observe s, tick w s with
    | some visit, some next => visit :: trace w n next
    | _, _ => []

end UMC.CounterDispatch
