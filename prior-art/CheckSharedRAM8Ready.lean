import SharedRAM8Ready
open Lean MarbleCore.SharedRAM8Check MarbleCore.SharedRAM8Ready

def main (args : List String) : IO UInt32 := do
  match args with
  | [graph,receipt] =>
    let gd ← IO.FS.readFile graph
    let rd ← IO.FS.readFile receipt
    match Json.parse gd >>= fromJson? (α := Data), Json.parse rd >>= fromJson? (α := Receipt) with
    | .ok d,.ok r =>
      unless structureCheck d do IO.eprintln "Rejected structure"; return 1
      unless spec d r do IO.eprintln "Rejected ready/frame spec"; return 1
      if checkReady d r then
        IO.println s!"Accepted shared RAM mode {r.mode}, logical {repr (logical d r.initial)}, events {r.events.size}"
        return 0
      IO.eprintln "Rejected traversal"; return 1
    | _,_ => return 1
  | _ => return 2
