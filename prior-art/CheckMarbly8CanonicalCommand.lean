import Marbly8CanonicalCommand
import Marbly8CanonicalObserve
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.RAMRegions
def readJson (path : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile path) >>= fromJson? (α:=α) with
  | .error e => throw (IO.userError e)
  | .ok d => return d
def main (args : List String) : IO UInt32 := do
  match args with
  | [p,q,r] =>
    let d ← readJson p Compact
    let l ← readJson q Layout
    let gs ← readJson r (Array Group)
    if !commandMarkerCheck l gs then IO.eprintln "Outer command markers rejected"; return 1
    if !observerCheck d then IO.eprintln "PC observer rejected"; return 2
    if !romCoverageCheck l then IO.eprintln "ROM coverage rejected"; return 3
    IO.println "Accepted all 10 outer command banks; separate 16 PC observations; every 16x12 ROM field bit observable."
    return 0
  | _ => return 4
