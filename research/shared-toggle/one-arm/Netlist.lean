import OneArm

/-! Export the fixed three-gate wiring, with no logical state table. -/
open OneArm OneArm.Height

def gateName : Gate → String
  | .x => "X"
  | .y => "Y"
  | .z => "Z"

def inletName : Inlet Gate → String
  | (v,.a) => gateName v ++ "A"
  | (v,.b) => gateName v ++ "B"

def destination : Target Gate → String
  | .out e => toString e
  | .next v f => inletName (v,f)

def main : IO Unit := do
  for (name, line) in [("S", false), ("T", true)] do
    IO.println s!"{name} {inletName (circuit.enter line)}"
  for v in [Gate.x, Gate.y, Gate.z] do
    for (name, track) in [("common", Track.left), ("short", .rightA), ("long", .rightB)] do
      IO.println s!"{gateName v}.{name} {destination (circuit.wire v track)}"
