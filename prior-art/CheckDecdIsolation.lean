import DecdCanonical
open Lean MarbleCore.Marbly8Checked MarbleCore.DecdCanonical
def main (args : List String) : IO UInt32 := do
  match args with
  | [l] =>
    match Json.parse (← IO.FS.readFile l) >>= fromJson? (α:=Layout) with
    | .error e => throw (IO.userError e)
    | .ok layout =>
      if !dIsolationCheck layout then IO.eprintln "Rejected D isolation"; return 1
      IO.println "Accepted D isolation: all 128 D data sites contiguous; no D datum outside the cut (static ownership)"
      return 0
  | _ => return 2
