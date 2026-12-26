import CPUArithSuccessor
import CPUArithInstruction
import CPUArithReady
import QuietSegment
open Lean PriorArt.FullImportCheck MarbleCore.CPUArith MarbleCore.QuietSegment

def read (α : Type) [FromJson α] (p : String) : IO (Except String α) := do
  let s ← IO.FS.readFile p
  pure (Json.parse s >>= fromJson? (α := α))

def main (args : List String) : IO UInt32 := do
  match args with
  | [c,l,q,f] =>
    match ← read Compact c, ← read MarbleCore.Marbly8Checked.Layout l, ← read Projection q, ← read (Array MarbleCore.Marbly8Fetch.FetchProof) f with
    | .ok d,.ok layout,.ok p,.ok fs =>
      unless checkArith d p do IO.eprintln "FAIL arithmetic shape/caller check"; return 1
      unless arithReadyCheck layout p do IO.eprintln "FAIL canonical arithmetic readiness"; return 1
      unless arithSuffixCheck layout do IO.eprintln "FAIL unchanged canonical suffix"; return 1
      unless quietRegion d 0 2912 && quietRegion d p.add.base 192 && quietRegion d p.sub.base 192 do
        IO.eprintln "FAIL arithmetic checkpoint disjointness"; return 1
      for sub in [false,true] do
        unless arithmeticQuietCheck d p sub do IO.eprintln "FAIL local quiet/shared"; return 1
        for pc in [:16] do
          let some f := fs[16*pc+arithOpcode sub]? | return 1
          unless f.pc==pc && arithInstructionCheck d layout p sub f do IO.eprintln s!"FAIL opcode {arithOpcode sub} at PC {pc}"; return 1
      IO.println "Accepted all 32 real opcode-tree paths and physical caller continuations; no intermediate architectural checkpoint." 
      IO.println "Accepted literal 2912-site ADD/SUB word and two distinct 192-site caller groups (32 callers)."
      return 0
    | _,_,_,_ => IO.eprintln "invalid data"; return 1
  | _ => return 2
