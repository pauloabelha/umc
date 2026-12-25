import Marbly8Fetch
import Marbly8JMP
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8Fetch MarbleCore.Marbly8JMP
def readJson (path : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile path) >>= fromJson? (α:=α) with
  | .error e => throw (IO.userError e)
  | .ok d => return d
def main (args : List String) : IO UInt32 := do
  match args with
  | [p,q,r,s] =>
    let d ← readJson p Compact
    let l ← readJson q Layout
    let fs ← readJson r (Array FetchProof)
    let js ← readJson s (Array JumpProof)
    if !check d || !layoutCheck d l || fs.size != 256 || js.size != 256 then IO.eprintln "Rejected graph/layout"; return 1
    let mut i := 0
    for path in fs do
      if path.pc != i/16 || path.op != i%16 || !fetchCheck d l path then IO.eprintln s!"Rejected fetch {i}"; return 2
      i := i+1
    IO.println s!"Accepted {i} structural opcode fetch paths (all 16 PCs × all 16 opcodes)"
    i := 0
    for path in js do
      if path.pc != i/16 || path.target != i%16 || !jumpCheck d l path then IO.eprintln s!"Rejected JMP {i}"; return 3
      i := i+1
    IO.println s!"Accepted {i} structural JMP paths (all 16 PCs × all 16 target locations)"
    return 0
  | _ => return 4
