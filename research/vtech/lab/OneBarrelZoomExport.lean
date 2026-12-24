import OneBarrel

/- Export the actual local Lean semantics for exhaustive cross-language replay.
   This script is an executable correspondence check, not a new proof. -/
open MarbleRelay.OneBarrel

def placeCode : Place → String
  | .barrel => "barrel"
  | .sorter => "sorter"
  | .phase => "phase"
  | .mouth => "mouth"
  | .arm false => "arm0"
  | .arm true => "arm1"
  | .out n => "out" ++ toString n

def roomCode (s : Room) : String :=
  String.intercalate "," [placeCode s.control, placeCode s.helper,
    toString s.bit.toNat, toString s.cPhase.toNat, toString s.hPhase.toNat]

def stageCode : ReturnStage → Nat
  | .waiting => 0
  | .sorting => 2
  | .resetting => 1

def places : List Place := [.barrel, .sorter, .phase, .mouth, .arm false,
  .arm true, .out 0, .out 1, .out 2]

def bools : List Bool := [false, true]

def emit : IO Unit := do
  for p in places do
    for q in places do
      for b in bools do
        for c in bools do
          for h in bools do
            let s := Room.mk p q b c h
            let r := (collect s).map fun t =>
              String.intercalate "," [toString t.channel, toString t.bit.toNat, toString (stageCode t.stage)]
            IO.println ("collect|" ++ roomCode s ++ "|" ++ r.getD "-")
            for order in bools do
              IO.println ("tick|" ++ roomCode s ++ "|" ++ toString order.toNat ++ "|" ++
                ((tick s order).map roomCode).getD "-")
  for l in bools do
    for b in bools do
      for r in [ReturnStage.waiting, .sorting, .resetting] do
        IO.println ("start|" ++ toString l.toNat ++ "," ++ toString b.toNat ++ "," ++
          toString (stageCode r) ++ "|" ++ roomCode (start l b r))

#eval emit
