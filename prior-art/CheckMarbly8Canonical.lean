import Marbly8Canonical
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical
def readJson (path : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile path) >>= fromJson? (α:=α) with
  | .error e => throw (IO.userError e)
  | .ok d => return d
def main (args : List String) : IO UInt32 := do
  match args with
  | [p,q] =>
    let d ← readJson p Compact
    let l ← readJson q Layout
    if !layoutCheck d l then IO.eprintln "Layout rejected"; return 1
    if !checkCanonical d l then IO.eprintln "Symbolic plan rejected"; return 2
    if !registerOwnCheck l then IO.eprintln "Register ownership rejected"; return 3
    if !memOwnCheck l then IO.eprintln "RAM ownership rejected"; return 4
    IO.println s!"Accepted symbolic loader for {d.siteCount} literal physical sites; all 1232 ROM copies, 32 register cells, 128 RAM payload cells, 360 address replicas, ALU flags and caller markers; distinct PC entries."
    return 0
  | _ => return 3
