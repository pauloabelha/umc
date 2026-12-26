import Marbly8CanonicalPaths
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.ReadGroup
def readJson (path : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile path) >>= fromJson? (α:=α) with
  | .error e => throw (IO.userError e)
  | .ok d => return d
def main (args : List String) : IO UInt32 := do
  match args with
  | [p,q] =>
    let l ← readJson p Layout
    let gs ← readJson q (List Group)
    if !groupsCanonicalCheck l gs then IO.eprintln "Group check rejected"; return 1
    IO.println s!"Accepted {gs.length} D-register bit groups, arbitrary D, both caller banks per group."
    return 0
  | _ => return 3
