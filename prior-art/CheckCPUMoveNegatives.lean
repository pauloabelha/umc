import CPUMoveStaticCache
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked
open MarbleCore.Marbly8Canonical MarbleCore.CPUStaticGroup MarbleCore.CPUMoveBody
open MarbleCore.CPUMoveStaticCache

def readJson (p : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile p) >>= fromJson? (α:=α) with
  | .ok x => return x
  | .error e => throw (IO.userError e)

def main (args : List String) : IO UInt32 := do
  let [graph,layout,groups,plans] := args | return 2
  let d ← readJson graph Compact
  let l ← readJson layout Layout
  let gs ← readJson groups (Array Group)
  let ps ← readJson plans (Array BodyPlan)
  let p := ps[0]!
  let some (src,dst) := decodeBody p.pc p.op | return 3
  let b := p.bits[0]!
  let badCaller := {p with bits:=p.bits.set! 0 {b with caller0:=b.caller0+1}}
  let badContinuation := {p with bits:=p.bits.set! 0 {b with finish:= -2}}
  let badSource := {p with bits:=p.bits.set! 0 {b with readGroup:=b.write0}}
  for (name,q) in [("wrong caller",badCaller),("wrong continuation",badContinuation),("wrong source",badSource)] do
    if fastBody d l gs q src dst then IO.eprintln s!"Unexpected acceptance {name}"; return 1
    IO.println s!"Rejected {name}"
  let p := ps[5]!
  let some (src,dst) := decodeBody p.pc p.op | return 4
  let b := p.bits[0]!
  let badReader := {p with bits:=p.bits.set! 0 {b with readerBase:=b.readerBase+4}}
  if fastBody d l gs badReader src dst then return 1
  IO.println "Rejected wrong immediate ROM reader"
  let g := gs[0]!
  let badDataOut := {g with dataExits:=g.dataExits.set! 0 (-2)}
  if cacheOne d l badDataOut then return 1
  IO.println "Rejected severed physical data return"
  return 0
