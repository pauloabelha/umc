import SharedRAM8Check
open Lean MarbleCore.SharedRAM8Check

def main (args : List String) : IO UInt32 := do
  match args with
  | [graph,receipt] =>
    let gd ← IO.FS.readFile graph
    let rd ← IO.FS.readFile receipt
    match Json.parse gd >>= fromJson? (α := Data), Json.parse rd >>= fromJson? (α := Receipt) with
    | .ok d,.ok r =>
      unless structureCheck d do IO.eprintln "Rejected structure"; return 1
      unless specCheck d r do IO.eprintln "Rejected spec"; return 1
      if check d r then
        IO.println s!"Accepted actual shared B RAM operation {r.mode}: {r.events.size} literal events, full spec frame and exact RAM embedding checked"
        return 0
      IO.eprintln "Rejected traversal"
      return 1
    | _,_ => IO.eprintln "Invalid JSON"; return 1
  | _ => return 2
