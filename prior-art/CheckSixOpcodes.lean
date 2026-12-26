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
    let artifacts ← readJson r ArithmeticControlArtifact
    if arithControlCheck d l artifacts then
      IO.println "Accepted exact combined static six-opcode artifact for arbitrary legal canonical states"
      return 0
    else IO.eprintln "Rejected combined six-opcode artifact"; return 1
  | [p,q,r,"body-only"] =>
    let d ← readJson p Compact
    let l ← readJson q Layout
    let a ← readJson r ArithmeticControlArtifact
    if arithTableCheck d l a && decdTableCheck d l a then
      IO.println "Accepted ADD/SUB and DECD static tables (control checks must have passed separately)"; return 0
    else IO.eprintln "Rejected ADD/SUB and DECD static tables"; return 1
  | _ => return 2
