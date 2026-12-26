import CommandStatic
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection MarbleCore.RAMRegions

def read (α : Type) [FromJson α] (p : String) : IO (Except String α) := do
  let text ← IO.FS.readFile p
  pure (Json.parse text >>= fromJson? (α := α))

def main (args : List String) : IO UInt32 := do
  match args with
  | [c,l,q,g] =>
    match ← read Compact c, ← read Layout l, ← read RawProjection q, ← read (Array Group) g with
    | .ok d,.ok layout,.ok raw,.ok groups =>
      let proj := normalize raw
      let graph := decode d
      unless regionCheck d layout proj do IO.eprintln "Failed RAM projection"; return 1
      for i in [:8] do
        unless flagCheck d graph groups i do IO.eprintln s!"Failed flag digit {i}"; return 1
        unless callerCheck graph groups i do IO.eprintln s!"Failed B caller group {i}"; return 1
      for name in ["LOAD","STORE"] do
        unless oneCheck graph (getGroup groups name) do IO.eprintln s!"Failed {name} caller bank"; return 1
      IO.println "Accepted eight flag digits, all B caller banks, LOAD/STORE caller banks"
      for r in [:488] do
        unless ramCellCheck graph layout proj r do IO.eprintln s!"Failed RAM cell {r}"; return 1
      IO.println "Accepted 488 actual RAM RegisterCells"
      unless MarbleCore.BWriteCall.linkCheck d groups do IO.eprintln "Failed B write links"; return 1
      unless MarbleCore.BReadCall.linkCheck d groups do IO.eprintln "Failed B read links"; return 1
      IO.println "Accepted all shared B write/read links and exact caller routing"
      unless MarbleCore.LoadBitBody.linkCheck d layout proj groups do IO.eprintln "Failed LOAD bit links"; return 1
      unless MarbleCore.StoreBitBody.linkCheck layout proj groups do IO.eprintln "Failed STORE bit links"; return 1
      IO.println "Accepted all literal LOAD/STORE bit callback links"
      unless MarbleCore.WordReady.separateCheck layout groups do IO.eprintln "Failed word disjoint regions"; return 1
      IO.println "Accepted all word region disjointness checks"
      unless areaCheck layout groups do IO.eprintln "Failed quiet area check"; return 1
      unless MarbleCore.RAMQuiet.pcAreaCheck d do IO.eprintln "Failed PC area check"; return 1
      unless MarbleCore.CommandStatic.check d layout proj groups do IO.eprintln "Failed command static check"; return 1
      IO.println "Accepted all 10 command caller banks, entry/return links, disjoint frames and quiet areas"
      IO.println "Accepted all structural RAM regions"; return 0
    | _,_,_,_ => IO.eprintln "Invalid JSON"; return 1
  | _ => return 2
