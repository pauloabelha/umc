import Lean.Elab.Command
import Lean.Util.CollectAxioms
import Full
import Direct
import OneBarrelCapacity
import OneBarrelBatch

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
private def audit (root : Name) (direct : Bool) (required : List Name)
    (parts : List Name := []) :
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
  for part in parts do
    unless stmt.contains part do
      throwError "The statement of {root} does not reach the component {part}"
  if !parts.isEmpty then
    for c in [``MarbleRelay.answer, ``FixedNeighbor.step, ``oracle] do
      if stmt.contains c then
        throwError "The statement of {root} reaches the reference result {c}"
  if direct then
    unless stmt.contains ``Direct.flagGraph do
      throwError "The statement of {root} does not reach the direct flag circuit"
  else
    let graph := [``wires, ``FixedNeighbor.SignedReplay.lineWire]
    for c in (if parts.isEmpty then ``FixedNeighbor.step :: graph else graph) do
      unless stmt.contains c do
        throwError "The statement of {root} does not reach {c}"
    if stmt.contains ``oracle then
      throwError "The statement of {root} reaches oracle"
  let matched := (fixed ++ [``Direct.flagGraph, ``Direct.circuit, ``Direct.board,
    ``FixedNeighbor.step,
    ``execute]).filter stmt.contains
  logInfo s!"{root} | statement closure {stmt.toList.length} | selected names: {names matched}"
  if !parts.isEmpty then
    logInfo s!"{root} | checked component definitions in statement: {names parts}"
  logInfo s!"{root} | full closure {full.toList.length} | required names: {names required}"
  logInfo s!"{root} | project module roots: {names (modules.mergeSort (fun a b => a.toString < b.toString))}"
  if direct then
    logInfo s!"{root} | PASS: no Graph, Fixture, Arcs, MinskyNeighbor or named fixed dependencies"

run_cmd audit ``Seven.universal false fixed
run_cmd audit ``Direct.set_ok true [``Direct.flagGraph, ``execute]
run_cmd audit ``Direct.universal true [``Direct.board, ``Direct.circuit, ``Direct.flagGraph,
  ``Direct.set_ok, ``Direct.ask_ok, ``FixedNeighbor.step]

run_cmd audit ``Direct.terminal_exact true [``Direct.reflect, ``Direct.stop, ``Direct.flagGraph]

open MarbleRelay MarbleRelay.OneBarrel

private def room : List Name :=
  [``OneBarrel.run, ``OneBarrel.pass, ``OneBarrel.collect, ``moveC, ``moveH, ``route, ``lever, ``MarbleRelay.flip]

private def pairParts := [``OneBarrel.follow, ``OneBarrel.tick] ++ room

run_cmd
  audit ``OneBarrel.universal false
    ([``Seven.universal, ``OneBarrel.meetings, ``OneBarrel.check, ``OneBarrel.sound] ++ fixed) pairParts
run_cmd
  audit ``OneBarrel.pair_direct true
    [``Direct.universal, ``OneBarrel.meetings, ``OneBarrel.check, ``OneBarrel.sound, ``Direct.set_ok, ``Direct.ask_ok]
    pairParts

run_cmd
  audit ``OneBarrel.pair_terminal_exact true
    [``Direct.terminal_exact, ``OneBarrel.meetings, ``OneBarrel.check, ``OneBarrel.sound]
    pairParts

private def batchLemmas := [``OneBarrel.meetings, ``OneBarrel.check, ``OneBarrel.sound, ``Batch.release,
  ``Selector.Flow.all_orders, ``Selector.Flow.selection_last, ``Selector.cycle]

private def batchParts := [``OneBarrel.Group.walk, ``OneBarrel.Group.event, ``Batch.fill,
  ``Selector.make, ``Selector.Flow.fire] ++ room

run_cmd
  audit ``OneBarrel.Group.universal false
    ([``Seven.universal] ++ batchLemmas ++ fixed) batchParts
run_cmd
  audit ``OneBarrel.Group.direct true
    ([``Direct.universal, ``Direct.set_ok, ``Direct.ask_ok] ++ batchLemmas) batchParts

end DependencyAudit
