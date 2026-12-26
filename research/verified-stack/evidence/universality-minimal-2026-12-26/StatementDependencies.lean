import Lean.Elab.Command
import Lean.Util.CollectAxioms
import OneBarrelDirect
import OneBarrelFixed

/-! Print the actual project-defined constants reached from each theorem's
    type, separately from the proof. This is a syntactic dependency closure,
    not a claim that every reachable administrative declaration is essential. -/
open Lean Lean.Elab.Command

private def auditStatement (root : Name) : CommandElabM Unit := do
  let env ← getEnv
  let some (.thmInfo decl) := env.checked.get.find? root
    | throwError "Not a theorem: {root}"
  let seen := (((decl.type.getUsedConstants.forM CollectAxioms.collect).run env).run {}).2.visited
  let mut defs : List String := []
  let mut inductives : List String := []
  let mut foreign := 0
  for n in seen do
    let some idx := env.getModuleIdxFor? n
      | throwError "Unresolved declaration: {n}"
    let mod := env.header.moduleNames[idx.toNat]!
    if [`Init, `Lean, `Std].contains mod.getRoot then
      foreign := foreign + 1
    else
      match env.checked.get.find? n with
      | some (.defnInfo _) => defs := s!"{mod}: {n}" :: defs
      | some (.inductInfo _) => inductives := s!"{mod}: {n}" :: inductives
      | some _ => pure ()
      | none => throwError "Missing declaration: {n}"
  logInfo s!"{root}: {defs.length} project definitions, {inductives.length} project inductives, {foreign} standard-library constants in statement closure"
  for item in (defs ++ inductives).mergeSort (· < ·) do
    logInfo item

run_cmd auditStatement ``Direct.terminal_exact
run_cmd auditStatement ``MarbleRelay.OneBarrel.pair_terminal_exact
run_cmd auditStatement ``MarbleRelay.OneBarrel.pair_progress
run_cmd auditStatement ``Seven.universal
run_cmd auditStatement ``MarbleRelay.OneBarrel.universal
