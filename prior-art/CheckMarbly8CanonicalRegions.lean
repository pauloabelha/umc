import Marbly8CanonicalAddress
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical
def main (args : List String) : IO UInt32 := do
  match args with
  | [p] =>
    let l ← match Json.parse (← IO.FS.readFile p) >>= fromJson? (α:=Layout) with
      | .error e => throw (IO.userError e)
      | .ok d => pure d
    if !addressOwnCheck l then IO.eprintln "Address region rejected"; return 1
    if !aluOwnCheck l then IO.eprintln "ALU region rejected"; return 2
    IO.println s!"Accepted exact address region ({(addressRegionPlan l).length} sites), all address replicas; A/B ALU region ({aluRegionPlan.length} sites), all A/B bits and flags."
    return 0
  | _ => return 3
