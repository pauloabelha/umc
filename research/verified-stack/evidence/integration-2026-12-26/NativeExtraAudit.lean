import Balance
import Bands
import BatchRelay
import BatchSize
import Deps
import Distribution
import Examples
import Fault
import Lanes
import Load
import OneArm
import OneArmNetwork
import OneBarrelBatch
import OneBarrelCapacity
import RelayNetwork
import Selector
import SelectorFlow
import Terminal
import Witness
import Writers
import Lean
import Lean.Util.CollectAxioms
open Lean Elab Command
namespace UMCAudit
private def allowed : List Name := [`propext, `Quot.sound, `Classical.choice]
/-- Audit every theorem and opaque definition originating in a specified
project module. Also reject project-introduced nonstandard axioms, even
if no theorem depends on them. This checks the compiled proof environment,
not a lexical declaration count or the semantics of a physical model. -/
private def auditModules (modules : List Name) : CommandElabM Unit := do
  let env ← getEnv
  for moduleName in modules do
    unless (env.getModuleIdx? moduleName).isSome do
      throwError "Expected project module is missing: {moduleName}"
  let mut theorems := 0
  let mut opaqueCount := 0
  for (name, info) in env.constants do
    if let some idx := env.getModuleIdxFor? name then
      let moduleName := env.header.moduleNames[idx]!
      if modules.contains moduleName then
        match info with
        | .axiomInfo _ =>
          unless allowed.contains name do
            throwError "Project-defined axiom: {name} in {moduleName}"
        | .thmInfo _ =>
          for ax in (← Lean.collectAxioms name) do
            unless allowed.contains ax do
              throwError "Nonstandard axiom {ax} in {name}"
          theorems := theorems + 1
        | .opaqueInfo _ =>
          for ax in (← Lean.collectAxioms name) do
            unless allowed.contains ax do
              throwError "Nonstandard axiom {ax} in opaque {name}"
          opaqueCount := opaqueCount + 1
        | _ => pure ()
  logInfo s!"MODULE AUDIT PASS: {modules.length} modules, {theorems} theorems, {opaqueCount} opaque definitions"
run_cmd auditModules [`Balance, `Bands, `BatchRelay, `BatchSize, `Deps, `Distribution, `Examples, `Fault, `Lanes, `Load, `OneArm, `OneArmNetwork, `OneBarrelBatch, `OneBarrelCapacity, `RelayNetwork, `Selector, `SelectorFlow, `Terminal, `Witness, `Writers]
end UMCAudit
