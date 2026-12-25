import CPUStaticGroup
open Lean PriorArt.FullImportCheck MarbleCore.CPUStaticGroup

def readJson (p : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile p) >>= fromJson? (α:=α) with
  | .ok x => return x
  | .error e => throw (IO.userError e)

def main (args : List String) : IO UInt32 := do
  let [graph,groups] := args | return 2
  let d ← readJson graph Compact
  let gs ← readJson groups (Array Json)
  let mut n := 0
  for j in gs do
    if let .ok g := fromJson? (α:=Group) j then
      let z := if g.register=="B" then 4 else 0
      let ok := if g.op=="R" then readCheck d g z else
        writeCheck d g (z+2+(if g.op=="W1" then 1 else 0))
      if !ok then
        IO.eprintln s!"Rejected {g.name}"
        return 1
      n := n+1
      IO.println s!"Accepted {g.name}"
  if n != 96 then return 3
  IO.println "All 96 actual register groups passed static graph, result rail, and quiet-region validation."
  return 0
