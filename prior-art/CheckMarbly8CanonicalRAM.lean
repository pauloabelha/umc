import Marbly8CanonicalRAM
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.RAMRegions
def readJson (path : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile path) >>= fromJson? (α:=α) with
  | .error e => throw (IO.userError e)
  | .ok d => return d
def main (args : List String) : IO UInt32 := do
  match args with
  | [p,q] =>
    let l ← readJson p Layout
    let gs ← readJson q (Array Group)
    if !ramCellsCheck l then IO.eprintln "RAM readiness rejected"; return 1
    if !digitsCheck l then IO.eprintln "ALU readiness rejected"; return 2
    if !markerChecks l gs then IO.eprintln "B read/write markers rejected"; return 3
    if !ramOwnCheck l then IO.eprintln "RAM region ownership rejected"; return 4
    IO.println "Accepted all 488 exact RAM slices, 8 ALU digits, 16 write banks, 16 read banks, exact full RAM region ownership."
    return 0
  | _ => return 5
