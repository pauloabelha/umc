import Lean.Elab.Command
import Lean.Util.CollectAxioms
import Full
import Direct

/-!
Post-build inspection of checked declarations, outside the proof chain.
Use the visitor behind Lean's dependency report, retaining the names it
visited. Traverse from constants in the statement separately, then from
the whole declaration (including its proof). Merely importing a module
does not make its declarations reachable. This syntactic check does not
test for independent copies of a graph or establish semantic necessity.
-/
namespace DependencyAudit
open Lean Lean.Elab.Command

private def reachable (env : Environment) (roots : Array Name) :
    CommandElabM NameSet := do
  let visited := (((roots.forM CollectAxioms.collect).run env).run {}).2.visited
  for c in visited do
    if (env.checked.get.find? c).isNone then
      throwError "Unresolved dependency {c}"
  return visited

private def fixed : List Name :=
  [``wires, ``inlets, ``initial, ``oracle, ``checkArc, ``allArcs, ``cellContract,
   ``FixedNeighbor.minsky_cell_frame, ``FixedNeighbor.SignedReplay.lineWire]

private def names (xs : List Name) := String.intercalate ", " (xs.map toString)

/-- Require positive witnesses and fail on any prohibited graph reference.
    Module checks include private declarations, chunks and individual arcs. -/
private def audit (root : Name) (direct : Bool) (required : List Name) :
    CommandElabM Unit := do
  let env ← getEnv
  let some (.thmInfo decl) := env.checked.get.find? root
    | throwError "Expected a checked theorem {root}"
  let stmt ← reachable env decl.type.getUsedConstants
  let full ← reachable env #[root]
  for name in required do
    unless full.contains name do
      throwError "{root} does not reach required dependency {name}"
  let mut modules := ([] : List Name)
  for c in full do
    let some idx := env.getModuleIdxFor? c
      | throwError "Missing source module for {c} in {root}"
    let mod := env.header.moduleNames[idx.toNat]!
    if direct && ([`Graph, `Fixture, `Arcs, `MinskyNeighbor].contains mod.getRoot ||
        fixed.contains c) then
      throwError "{root} reaches a prohibited fixed-graph dependency {c} from {mod}"
    if ![`Init, `Std, `Lean].contains mod.getRoot && !modules.contains mod.getRoot then
      modules := mod.getRoot :: modules
  if direct then
    unless stmt.contains ``Direct.flagGraph do
      throwError "The statement of {root} does not reach the direct flag circuit"
  else
    for c in [``wires, ``FixedNeighbor.SignedReplay.lineWire, ``FixedNeighbor.step] do
      unless stmt.contains c do
        throwError "The statement of {root} does not reach {c}"
    if stmt.contains ``oracle then
      throwError "The statement of {root} reaches oracle"
  let matched := (fixed ++ [``Direct.flagGraph, ``Direct.circuit, ``Direct.board,
    ``FixedNeighbor.step,
    ``execute]).filter stmt.contains
  logInfo s!"{root} | statement closure {stmt.toList.length} | selected names: {names matched}"
  logInfo s!"{root} | full closure {full.toList.length} | required names: {names required}"
  logInfo s!"{root} | project module roots: {names (modules.mergeSort (fun a b => a.toString < b.toString))}"
  if direct then
    logInfo s!"{root} | PASS: no Graph, Fixture, Arcs, MinskyNeighbor or named fixed dependencies"

run_cmd audit ``Seven.universal false fixed
run_cmd audit ``Direct.set_ok true [``Direct.flagGraph, ``execute]
run_cmd audit ``Direct.universal true [``Direct.board, ``Direct.circuit, ``Direct.flagGraph,
  ``Direct.set_ok, ``Direct.ask_ok, ``FixedNeighbor.step]

end DependencyAudit
