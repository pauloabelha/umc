import Marbly8RAMProjection

open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection

def parseFile (α : Type) [FromJson α] (p : String) : IO (Except String α) := do
  let text ← IO.FS.readFile p
  pure (Json.parse text >>= fromJson? (α := α))

def main (args : List String) : IO UInt32 := do
  match args with
  | [graph,layout,proj,receipt] =>
    match ← parseFile Compact graph, ← parseFile Layout layout,
          ← parseFile RawProjection proj, ← parseFile GameReceipt receipt with
    | .ok d,.ok l,.ok raw,.ok r =>
      unless formatCheck raw do IO.eprintln "Rejected projection format"; return 1
      let q := normalize raw
      unless regionCheck d l q do IO.eprintln "Rejected RAM wire region/entries"; return 1
      if checkRAMInstruction d l q r then
        IO.println s!"Accepted 23424 projected RAM wires, ten raw entries and {r.events.size} actual CPU instruction events"
        return 0
      IO.eprintln "Rejected CPU instruction"; return 1
    | _,_,_,_ => IO.eprintln "Malformed JSON"; return 1
  | _ => return 2
