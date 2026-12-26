import Marbly8Halt
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8Halt
def readJson (path : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile path) >>= fromJson? (α:=α) with
  | .error e => throw (IO.userError e)
  | .ok d => return d
def main (args : List String) : IO UInt32 := do
  match args with
  | [p,q,r] =>
    let d ← readJson p Compact
    let l ← readJson q Layout
    let paths ← readJson r (Array HaltPath)
    if !check d || !layoutCheck d l || paths.size != 16 then IO.eprintln "Rejected graph/layout"; return 1
    let mut i := 0
    for path in paths do
      if path.pc != i || !protectedHaltCheck d l path then IO.eprintln s!"Rejected HALT path {i}"; return 2
      IO.println s!"Accepted structural HALT path PC{i}: four original ROM readers; exact first CPU checkpoint in arbitrary frame"
      i := i+1
    return 0
  | _ => return 3
