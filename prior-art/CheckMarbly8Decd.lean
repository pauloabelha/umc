import DecdCanonical
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8Decd MarbleCore.DecdCanonical
def readJson (path : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile path) >>= fromJson? (α:=α) with
  | .error e => throw (IO.userError e)
  | .ok d => return d
def main (args : List String) : IO UInt32 := do
  match args with
  | [c,l,p] =>
    let d ← readJson c Compact
    let layout ← readJson l Layout
    let paths ← readJson p (Array Path)
    if !check d || !layoutCheck d layout || !dIsolationCheck layout || paths.size != 16 then IO.eprintln "Rejected graph/layout"; return 1
    let mut i := 0
    for q in paths do
      if q.fetch.pc != i || !canonicalPathCheck d layout q then IO.eprintln s!"Rejected DECD path {i}"; return 2
      i := i+1
    IO.println "Accepted 16 actual DECD paths, all 128 digit-stage static wire and quiet region checks; symbolic loader initialized all visited marker banks"
    return 0
  | _ => return 3
