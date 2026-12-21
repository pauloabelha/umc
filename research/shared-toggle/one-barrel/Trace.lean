import OneBarrel

/-!
Enumerate distinct room histories through the first control exit. Both
priorities may select the same event when only one marble can advance.
Keep a witnessing schedule for each history and replay it through follow.
-/
open MarbleRelay.OneBarrel

private def place (isHelper : Bool) : Place → String
  | .barrel => "B"
  | .sorter => "X"
  | .phase => if isHelper then "H" else "C"
  | .mouth => "D"
  | .arm false => "L"
  | .arm true => "R"
  | .out n => toString n

private def showRoom (s : Room) : String :=
  place false s.control ++ place true s.helper ++ toString s.bit.toNat ++
    toString s.cPhase.toNat ++ toString s.hPhase.toNat

private def resumeAt : ReturnStage → String
  | .waiting => "B"
  | .sorting => "X"
  | .resetting => "H"

private def checkExit (initial s : Room) (channel : Nat) (steps : List Bool)
    (row : String) : IO Unit := do
  let some receipt := collect s | throw (IO.userError s!"stranded helper {row}")
  unless receipt.channel == channel && receipt.bit == s.bit &&
      resumeAt receipt.stage == place true s.helper do
    throw (IO.userError s!"invalid receipt {row}")
  let order := fun i => steps[i]?.getD false
  for k in [:steps.length] do
    if (follow order k initial).isSome then
      throw (IO.userError s!"premature receipt at {k} events {row}")
  unless follow order steps.length initial == some receipt &&
      follow order 14 initial == some receipt do
    throw (IO.userError s!"failed replay {row}")
  IO.println row

private def paths (initial s : Room) (steps : List Bool)
    (trace : String) (fuel : Nat) : IO Unit := do
  let row := trace ++ " " ++ showRoom s
  match s.control with
  | .out n => checkExit initial s n steps row
  | _ =>
    match fuel with
    | 0 => throw (IO.userError s!"exceeded event bound {row}")
    | k+1 =>
      let some c := tick s false | throw (IO.userError s!"stuck {row}")
      let some h := tick s true | throw (IO.userError s!"stuck {row}")
      paths initial c (steps ++ [false]) row k
      if h != c then paths initial h (steps ++ [true]) row k

def main : IO Unit := do
  for line in [false,true] do
    for bit in [false,true] do
      for stage in [ReturnStage.waiting, .sorting, .resetting] do
        let s := start line bit stage
        paths s s [] (if line then "T" else "S") 14
