import Marbly8Fourteen
import Marbly8RepresentationReady
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8Uniform

def readJson (path : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile path) >>= fromJson? (α:=α) with
  | .error e => throw (IO.userError e)
  | .ok d => return d

def requireCheck (name : String) (ok : Bool) : IO Unit := do
  unless ok do throw (IO.userError ("Rejected " ++ name))
  IO.println ("Accepted " ++ name)

def main (args : List String) : IO UInt32 := do
  match args with
  | [p,q,r] =>
    let d ← readJson p Compact
    let l ← readJson q Layout
    let a ← readJson r FourteenArtifact
    requireCheck "control artifact" (controlCheck d l a.arithmeticControl.control)
    requireCheck "ADD/SUB table" (arithTableCheck d l a.arithmeticControl)
    requireCheck "DECD table" (decdTableCheck d l a.arithmeticControl)
    requireCheck "MOV/LDI table with validated group cache" (moveCheck d l a.arithmeticControl.control a.move)
    requireCheck "Boolean canonical plan" (planBitSafe l)
    IO.println "All five factors accepted on the same decoded graph/layout/artifact"
    return 0
  | _ => return 2
