import Relay

/-!
Export distinct first-exit histories of the actual relay. Two priorities
that yield the same next room define just one edge. At the first exit,
replay a witnessing priority sequence through the theorem's evaluator.
-/
open MarbleRelay

private def symbol : Place → String
  | .barrelA => "A"
  | .barrelB => "B"
  | .afterA => "a"
  | .afterB => "b"
  | .mouth => "Q"
  | .arm false => "L"
  | .arm true => "R"
  | .out n => toString n

private def snapshot (s : Room) : String :=
  symbol s.control ++ symbol s.helper ++ toString s.bit.toNat

private def paths (initial : Room) (s : Room) (steps : List Bool)
    (trace : String) (fuel : Nat) : IO Unit := do
  let row := trace ++ " " ++ snapshot s
  match s.control with
  | .out n =>
    let some receipt := collect n s | throw (IO.userError s!"stranded helper {row}")
    let expected := Receipt.mk n s.bit (s.helper == .afterB)
    unless receipt == expected do
      throw (IO.userError s!"inconsistent receipt {row}")
    let order := fun i => steps[i]?.getD false
    unless follow order 9 initial == some receipt do
      throw (IO.userError s!"inconsistent replay {row}")
    IO.println row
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
      for pending in [false,true] do
        let s := start line bit pending
        paths s s [] (if line then "T" else "S") 9
