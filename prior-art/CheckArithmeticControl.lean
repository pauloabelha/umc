import Marbly8ArithmeticControl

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
    let a ← readJson r ArithmeticControlArtifact
    if arithControlCheck d l a then
      IO.println "Accepted six-opcode static proof artifact."
      return 0
    else
      IO.eprintln "Rejected six-opcode static proof artifact."
      return 1
  | _ => return 2
