import CPUMoveStaticCache
open MarbleCore.CPUMoveStaticCache
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked
open MarbleCore.Marbly8Canonical MarbleCore.CPUStaticGroup MarbleCore.CPUMoveBody

def readJson (p : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile p) >>= fromJson? (α:=α) with
  | .ok x => return x
  | .error e => throw (IO.userError e)

def main (args : List String) : IO UInt32 := do
  let [graph,layout,groups,plans,s,e] := args | return 2
  let d ← readJson graph Compact
  let l ← readJson layout Layout
  let gs ← readJson groups (Array Group)
  let ps ← readJson plans (Array BodyPlan)
  if gs.size != 96 || ps.size != 128 then return 3
  if !cacheCheck d l gs then IO.eprintln "Rejected canonical register cache"; return 5
  IO.println "Accepted all 96 canonical register group contracts"
  let start := s.toNat!
  let finish := e.toNat!
  for i in [start:finish] do
    let p := ps[i]!
    let some (src,dst) := decodeBody p.pc p.op | return 4
    if !fastBody d l gs p src dst then
      IO.eprintln s!"Rejected plan {i}, PC {p.pc}, op {p.op}"
      return 1
    IO.println s!"Accepted plan {i}, PC {p.pc}, op {p.op}"
  return 0
