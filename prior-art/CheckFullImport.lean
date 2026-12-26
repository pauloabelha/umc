import FullImportCheck

open Lean PriorArt.FullImportCheck
def main (args : List String) : IO UInt32 := do
  match args with
  | [path] | [path,_] =>
    let raw ← IO.FS.readFile path
    match Json.parse raw >>= fromJson? (α := Compact) with
    | .error e => IO.eprintln e; return 1
    | .ok d =>
      if check d then
        IO.println s!"Accepted {d.siteCount} sites, {d.wire.size} wires, {d.entries.size} entry cursors"
        match args with
        | [_,receiptPath] =>
          let rawReceipt ← IO.FS.readFile receiptPath
          match Json.parse rawReceipt >>= fromJson? (α := GameReceipt) with
          | .error e => IO.eprintln e; return 1
          | .ok r =>
            if replayCheck d r then
              IO.println s!"Accepted first positive checkpoint at {r.finish} from {r.start}: {r.events.size} actual leaf crossings, exact entire final retained state"
              return 0
            else IO.eprintln "Rejected instruction receipt"; return 1
        | _ => return 0
      else
        IO.eprintln "Rejected malformed circuit"
        return 1
  | _ => IO.eprintln "Usage: lean --run CheckFullImport.lean gate0-full-compact.json [gate0-game-receipt.json]"; return 2
