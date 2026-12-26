import RAMControlPath
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection
open MarbleCore.RAMRegions MarbleCore.Marbly8Uniform MarbleCore.RAMControlPath

def readJson (path : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile path) >>= fromJson? (α:=α) with
  | .error e => throw (IO.userError e)
  | .ok d => return d

def main (args : List String) : IO UInt32 := do
  match args with
  | [p,q,r,g,a,b] =>
    let d ← readJson p Compact
    let l ← readJson q Layout
    let proj := normalize (← readJson r RawProjection)
    let gs ← readJson g (Array Group)
    let a ← readJson a ArithmeticControlArtifact
    let paths ← readJson b (List Path)
    unless staticReadyCheck d l proj gs do throw (IO.userError "RAM static ready rejected")
    IO.println "Accepted static RAM regions, caller/command links, marker ownership and canonical readiness"
    unless pathTableCheck d l gs a.control paths do throw (IO.userError "RAM path table rejected")
    IO.println "Accepted all 512 actual RAM control paths (four physical setters and final LOAD/STORE continuation)"
    return 0
  | _ => return 2
