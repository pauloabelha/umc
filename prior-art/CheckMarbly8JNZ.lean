import Marbly8JNZ
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.ReadGroup MarbleCore.Marbly8JNZ

def readJson (path : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile path) >>= fromJson? (α:=α) with
  | .error e => throw (IO.userError e)
  | .ok d => return d
def main (args : List String) : IO UInt32 := do
  match args with
  | [p,q,r,s] =>
    let d ← readJson p Compact
    let l ← readJson q Layout
    let gs ← readJson r (List Group)
    let bs ← readJson s (List BranchProof)
    if !check d || !layoutCheck d l || gs.length != 8 || bs.length != 16 then IO.eprintln "Rejected graph/layout"; return 1
    if !gs.all (fun g=>groupCheck d g && groupQuiet d g) then IO.eprintln "Rejected D group"; return 2
    IO.println "Accepted 8 D read groups, each exact existing RegCell + 32-caller pair banks with quiet regions"
    let mut i := 0
    for b in bs do
      if b.pc != i || !branchCheck d l gs b then IO.eprintln s!"Rejected JNZ proof {i}"; return 3
      IO.println s!"Accepted JNZ structural PC{i}: eight actual shared D read contexts, both return rails, all 16 target argument paths"
      i := i+1
    return 0
  | _ => return 4
