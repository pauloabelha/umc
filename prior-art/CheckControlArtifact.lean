import Marbly8ControlArtifact
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8Uniform
def readJson (path : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile path) >>= fromJson? (α:=α) with
  | .error e => throw (IO.userError e)
  | .ok d => return d
def main (args : List String) : IO UInt32 := do
  match args with
  | [p,q,r] =>
    let d ← readJson p Compact
    let l ← readJson q Layout
    let artifacts ← readJson r ControlArtifact
    if controlCheck d l artifacts then
      IO.println "Accepted exact combined static control artifact (HALT 16, JMP 256, fetch 256, JNZ 16×16 and ready D-group bindings)"
      return 0
    else IO.eprintln "Rejected combined control artifact"; return 1
  | _ => return 2
