import UMCFormal
open UMCFormal

def flag : Bool → String
  | false => "0"
  | true => "1"

def callers : Nat → List (List Caller)
  | 0 => [[]]
  | n + 1 => (callers n).flatMap fun tail => [.a :: tail, .b :: tail]

def callerChar : Caller → String
  | .a => "A"
  | .b => "B"

def exitChar : Exit → String
  | .line => "L"
  | .zero => "0"
  | .one => "1"

def main : IO Unit := do
  for n in List.range 7 do
    for cs in callers n do
      for bit in [false, true] do
        match calls cs (coherent bit) with
        | none => throw (IO.userError "unexpected incomplete call")
        | some (trace, s) =>
          let word := String.join (cs.map callerChar)
          let outputs := String.intercalate ";" (trace.map fun (c, e) => callerChar c ++ exitChar e)
          IO.println s!"{flag bit},{word},{outputs},{flag s.a}{flag s.b}"
