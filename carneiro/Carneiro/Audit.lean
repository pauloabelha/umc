import Carneiro.Witnesses
import Lean.Elab.Command
import Lean.Util.CollectAxioms

/-! Audit actual compiled declarations and their transitive proof terms. -/
namespace Carneiro.Audit
open Lean Lean.Elab.Command

private def standard : List Name := [`propext, `Classical.choice, `Quot.sound]

private def axiomCheck (name : Name) : CommandElabM Unit := do
  for a in ← Lean.collectAxioms name do
    unless standard.contains a do
      throwError "Nonstandard dependency {a} in {name}"

run_cmd do
  let env ← getEnv
  let mut declarations := 0
  let mut theorems := 0
  for (name, _) in env.constants do
    if let some idx := env.getModuleIdxFor? name then
      let mod := env.header.moduleNames[idx.toNat]!
      if mod.getRoot == `Carneiro then
        match env.checked.get.find? name with
        | some (.axiomInfo _) => throwError "Declared axiom: {name}"
        | some (.opaqueInfo _) => throwError "Opaque declaration: {name}"
        | some (.thmInfo _) =>
          axiomCheck name
          declarations := declarations + 1
          theorems := theorems + 1
        | some (.defnInfo _) =>
          axiomCheck name
          declarations := declarations + 1
        | some _ => pure ()
        | none => throwError "Unresolved declaration: {name}"
  unless theorems ≥ 30 do
    throwError "Unexpected theorem count: {theorems}"
  logInfo s!"CARNEIRO AUDIT PASS: {declarations} checked definitions/theorems, {theorems} theorems; standard axioms only"

private def checkDeps (root : Name) (required : List Name) : CommandElabM Unit := do
  let env ← getEnv
  let seen := (((CollectAxioms.collect root).run env).run {}).2.visited
  for name in required do
    unless seen.contains name do
      throwError "Proof {root} missing required dependency {name}"
  axiomCheck root
  logInfo s!"DEPENDENCY PASS: {root} ({required.length} required constants)"

run_cmd
  checkDeps ``Carneiro.partrec_universal
    [``Nat.Partrec'.of_part, ``Turing.ToPartrec.Code.exists_code,
   ``Turing.PartrecToTM2.tr_eval, ``Turing.PartrecToTM2.tr_supports,
   ``Turing.TM2to1.tr_respects, ``Turing.TM2to1.tr_supports,
   ``Turing.TM1to1.exists_enc_dec, ``Turing.TM1to1.tr_respects,
   ``Turing.TM1to1.tr_supports, ``Turing.TM1to0.tr_respects,
   ``Turing.TM1to0.tr_supports, ``Carneiro.finite_respects,
   ``Carneiro.respects, ``Turing.tr_eval, ``Turing.tr_eval_rev,
   ``MarbleRelay.OneBarrel.pair_terminal_exact,
   ``MarbleRelay.OneBarrel.pair_progress, ``MarbleRelay.OneBarrel.meetings,
   ``Direct.reflect]

run_cmd
  checkDeps ``Carneiro.PartrecBridge.sound
    [``Turing.PartrecToTM2.tr_eval, ``Turing.tr_eval_rev,
   ``MarbleRelay.OneBarrel.pair_terminal_exact, ``Direct.reflect]
run_cmd
  checkDeps ``Carneiro.PartrecBridge.complete
    [``Turing.PartrecToTM2.tr_eval, ``Turing.tr_eval,
   ``MarbleRelay.OneBarrel.pair_terminal_exact, ``Direct.stop]
run_cmd
  checkDeps ``Carneiro.Witnesses.succ_native
    [``Carneiro.partrec_bridge_exists, ``Carneiro.PartrecBridge.complete,
   ``Turing.ToPartrec.Code.exists_code, ``Turing.PartrecToTM2.tr_eval]

run_cmd
  checkDeps ``Carneiro.partrec_fixed_universal
    [``Turing.ToPartrec.Code.exists_code, ``Turing.PartrecToTM2.tr_eval,
     ``Turing.PartrecToTM2.tr_supports, ``Turing.TM2to1.tr_respects,
     ``Carneiro.place_bounded, ``Carneiro.respects, ``Seven.universal,
     ``MarbleRelay.OneBarrel.universal, ``MarbleRelay.OneBarrel.meetings]

run_cmd
  checkDeps ``Carneiro.fixed_decode_iff
    [``Carneiro.respects, ``Turing.tr_eval, ``Turing.tr_eval_rev,
     ``Seven.universal, ``MarbleRelay.OneBarrel.universal]

end Carneiro.Audit
