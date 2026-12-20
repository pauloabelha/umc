import CounterTagged

namespace UMC.CounterTagged

/-- One passive probe of the state before a transit: leaf index, switch
    inlet flag, and old physical bit. Tag leaves have indices 0–5;
    bank A/B pairs follow in ascending order, starting at index 6. -/
abbrev Visit := Nat × Bool × Bool

def observe : State → Option Visit
  | .done _ _ _ => none
  | .bank dir q _ =>
    (CounterLimbs.observe dir q).map fun (i,isA,isSwitch,old) =>
      (6 + 2 * i + (if isA then 0 else 1), isSwitch, old)
  | .latch (.exit _) _ _ => none
  | .latch (.atPort site port) _ tag =>
    let i := match site with
      | .p0 => 0 | .p1 => 1 | .x0 => 2 | .x1 => 3 | .y0 => 4 | .y1 => 5
    some (i, port == .switch, Latch.bit tag site)

def trace : Nat → State → List Visit
  | 0, _ => []
  | n + 1, s =>
    match observe s, tick s with
    | some visit, some next => visit :: trace n next
    | _, _ => []

end UMC.CounterTagged
