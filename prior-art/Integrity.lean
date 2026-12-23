import Lean
import Lean.Util.CollectAxioms
import CompareHalts
import BickfordExample
import BickfordMemoryFamily
import PittMemoryFamily
import ExternalCertificates
import InteropExamples
import UMCObservable

/-!
# Independent axiom and dependency gate

Audit every public theorem in the PriorArt namespace, not only the selected
examples printed during a normal build. This is a static proof audit, not
a substitute for validating the mathematical model or a collision test.

The explicit dependency checks ensure the central comparison theorems
actually reach both native execution semantics.
-/
namespace PriorArtIntegrity
open Lean Elab Command

private def allowed : List Name := [`propext, `Quot.sound, `Classical.choice]

private def checkAxioms (name : Name) : CommandElabM Unit := do
  let axs ← Lean.collectAxioms name
  for ax in axs do
    unless allowed.contains ax do
      throwError "Nonstandard axiom {ax} in {name}"

private def auditNamespace : CommandElabM Unit := do
  let env ← getEnv
  let mut count := 0
  for (name, _) in env.constants do
    if (`PriorArt).isPrefixOf name then
      match getOriginalConstKind? env name with
      | some .thm =>
        checkAxioms name
        count := count + 1
      | _ => pure ()
  unless count > 200 do
    throwError "Unexpectedly few prior-art theorems: {count}"
  logInfo s!"INTEGRITY PASS: {count} public PriorArt theorems audited"

private def checkDependencies (root : Name) (required : List Name) : CommandElabM Unit := do
  let env ← getEnv
  let visited := (((CollectAxioms.collect root).run env).run {}).2.visited
  for name in required do
    unless visited.contains name do
      throwError "Missing native dependency {name} in {root}"
  checkAxioms root
  logInfo s!"DEPENDENCY PASS: {root}"

run_cmd auditNamespace
run_cmd (checkDependencies ``PriorArt.CompareSources.two_carriers_same_prefix
  [``PriorArt.BickfordSchema.boardAdvance, ``PriorArt.Bickford.step,
   ``PriorArt.PittRefinement.advance, ``PriorArt.PittRefinement.pair_first_exit,
   ``PriorArt.Common.run])
run_cmd (checkDependencies ``PriorArt.CompareHalts.both_halt
  [``PriorArt.BickfordObservable.readout, ``PriorArt.PittObservable.readout,
   ``PriorArt.BickfordSchema.boardAdvance, ``PriorArt.PittRefinement.advance])
run_cmd (checkDependencies ``PriorArt.BickfordObservable.observation_iff
  [``PriorArt.Observable.observation_iff, ``PriorArt.BickfordSchema.boardAdvance,
   ``PriorArt.Bickford.step])
run_cmd (checkDependencies ``PriorArt.PittObservable.observation_iff
  [``PriorArt.Observable.observation_iff, ``PriorArt.PittRefinement.advance])
run_cmd (checkDependencies ``PriorArt.UMCObservable.UniversalLine.arbitrary_program
  [``Seven.universal, ``FixedNeighbor.step, ``FixedNeighbor.SignedReplay.lineWire])
run_cmd (checkDependencies ``PriorArt.InteropExamples.Bickford.exported
  [``PriorArt.Interop.toSimulationEncoding, ``PriorArt.BickfordObservable.refinement])
run_cmd (checkDependencies ``PriorArt.InteropExamples.pitt
  [``PriorArt.Interop.toSimulation, ``PriorArt.PittObservable.refinement])
end PriorArtIntegrity
