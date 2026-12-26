#!/usr/bin/env python3
"""Fresh Lean build, locked-source validation, and proof audit.

No network, solver, or compiled proof-by-native-evaluation is required.
Run with Lean 4.24.0 and Lake on PATH from any directory. The native source
tree must be present. Review changes to the lock and obligations explicitly
rather than regenerating the lock to make a failing proof pass.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parent
ALLOWED = {"propext", "Quot.sound", "Classical.choice"}
EXPECTED = {
    "MarbleRelay.OneBarrel.pair_terminal_exact",
    "MarbleRelay.OneBarrel.pair_progress",
    "nativeAllArcs",
    "MarbleCore.Marbly8DomainWitness.every_opcode_argument_pc",
    "MarbleCore.Marbly8Observation.checked_roundtrip",
    "MarbleCore.Marbly8Observation.observed_progress",
    "UMC.UniversalityWitness.native_writes",
    "UMC.UniversalityWitness.native_never_stuck",
    "MarbleCore.Bus.alu_embeds",
    "MarbleCore.Bus.ram_embeds",
    "MarbleCore.BusCheck.witness_native",
    "MarbleCore.CPUArith.arith_honesty_progress",
    "MarbleCore.CPUArith.exact_arithmetic_instruction",
    "MarbleCore.CPUMoveBody.body_segment",
    "MarbleCore.CallMux.call_native",
    "MarbleCore.CanonicalRAMCommand.load_command",
    "MarbleCore.CanonicalRAMCommand.set_command",
    "MarbleCore.CanonicalRAMCommand.store_command",
    "MarbleCore.DecdHonestyProgress.decd_honesty_progress",
    "MarbleCore.Dispatcher.dispatch_native",
    "MarbleCore.LoadWordBody.load_word",
    "MarbleCore.Marbly8Canonical.canonical_halt",
    "MarbleCore.Marbly8Checked.fibonacci_native_from_rest",
    "MarbleCore.Marbly8Checked.instruction_honesty",
    "MarbleCore.Marbly8Halt.halt_checkpoint_uniform",
    "MarbleCore.Marbly8Halt.halt_native",
    "MarbleCore.Marbly8ISALegal.step_legal",
    "MarbleCore.Marbly8RAMProjection.checked_ram_native",
    "MarbleCore.Marbly8Uniform.branch_honesty_progress",
    "MarbleCore.Marbly8Uniform.canonical_native_from_rest",
    "MarbleCore.Marbly8Uniform.fourteen_opcode_honesty_progress",
    "MarbleCore.Marbly8Uniform.halt_honesty_progress",
    "MarbleCore.Marbly8Uniform.instruction_honesty_progress",
    "MarbleCore.Marbly8Uniform.instruction_initial_matches",
    "MarbleCore.Marbly8Uniform.instruction_legal_end",
    "MarbleCore.Marbly8Uniform.instruction_native",
    "MarbleCore.Marbly8Uniform.jump_honesty_progress",
    "MarbleCore.Marbly8Uniform.move_honesty",
    "MarbleCore.Marbly8Uniform.move_honesty_progress",
    "MarbleCore.Marbly8Uniform.native_of_honesty_progress",
    "MarbleCore.Marbly8Uniform.six_opcode_honesty_progress",
    "MarbleCore.RAMControlPath.ram_honesty_progress",
    "MarbleCore.RAMControlPath.stages_segment",
    "MarbleCore.RAMQuiet.segment_of_visits",
    "MarbleCore.ReadMux.call_first",
    "MarbleCore.RegisterALU.native_honesty",
    "MarbleCore.RegisterALU.preserves_register_wires",
    "MarbleCore.RegisterALUWord.word_native",
    "MarbleCore.RegisterBank.bank_honesty",
    "MarbleCore.RegisterBank.bank_native_honesty",
    "MarbleCore.RegisterCell.native_honesty",
    "MarbleCore.RegisterFlagWord.access_native",
    "MarbleCore.RegisterFlagWord.right_native",
    "MarbleCore.RegisterFlagWord.word_native",
    "MarbleCore.RegisterLogicFullWord.word_native",
    "MarbleCore.RegisterLogicWord.arithmetic_native",
    "MarbleCore.SerialRAM12.command_honest",
    "MarbleCore.SerialRAM12.command_native",
    "MarbleCore.SerialRAMGenerator.set_address_native",
    "MarbleCore.SerialRAMGenerator.word_native",
    "MarbleCore.SharedAddress.audit_native",
    "MarbleCore.SharedRAM8Check.accepted_native",
    "MarbleCore.SharedRAM8Ready.ready_native",
    "MarbleCore.StoreWordBody.store_word",
    "PriorArt.BickfordObservable.observation_iff",
    "PriorArt.BipartiteRealization.quotient_realizes",
    "PriorArt.BoundaryAlternator.bounded_visits",
    "PriorArt.BoundaryAlternator.exact_length",
    "PriorArt.BoundaryAlternator.hidden_reset",
    "PriorArt.BoundaryAlternator.mask_at_halt",
    "PriorArt.BoundaryAlternator.one_entrance",
    "PriorArt.BoundaryAlternator.one_visit",
    "PriorArt.BoundaryAlternator.quotient_iff_not_halts",
    "PriorArt.BoundaryCapacity.injective_bound",
    "PriorArt.BoundaryCapacity.interruption_bound",
    "PriorArt.BoundaryCapacity.interruption_kraft",
    "PriorArt.BoundaryCapacity.single_reset_bound",
    "PriorArt.BoundaryCapacity.wrapped_bound",
    "PriorArt.BoundaryCuts.common_section",
    "PriorArt.BoundaryCuts.nested",
    "PriorArt.BoundaryCuts.one_inlet",
    "PriorArt.BoundaryFixedLine.exact_masks",
    "PriorArt.BoundaryFixedLine.halts_iff_stops",
    "PriorArt.BoundaryFixedLine.no_safety_decider",
    "PriorArt.BoundaryFixedLine.no_safety_recognizer",
    "PriorArt.BoundaryInjective.Both.necessary",
    "PriorArt.BoundaryInjective.Both.one",
    "PriorArt.BoundaryInjective.Both.restored",
    "PriorArt.BoundaryInjective.chain",
    "PriorArt.BoundaryInjective.forced_gate",
    "PriorArt.BoundaryInjective.singleton_iff",
    "PriorArt.BoundaryInjective.unsafe_empty",
    "PriorArt.BoundaryInsulation.insulated_ordinary_iff",
    "PriorArt.BoundaryLocal.agreement_iff",
    "PriorArt.BoundaryLocal.exact_length",
    "PriorArt.BoundaryLocal.hidden_reset",
    "PriorArt.BoundaryLocal.mask_correct",
    "PriorArt.BoundaryLocal.no_decider",
    "PriorArt.BoundaryLocal.no_recognizer",
    "PriorArt.BoundaryLocal.row_path",
    "PriorArt.BoundaryLocal.source_iff",
    "PriorArt.BoundaryMerge.agrees_iff",
    "PriorArt.BoundaryMerge.alternator",
    "PriorArt.BoundaryMerge.binary",
    "PriorArt.BoundaryMerge.first_iff",
    "PriorArt.BoundaryMerge.positive_iff",
    "PriorArt.BoundaryMerge.runs_iff",
    "PriorArt.BoundaryPolicy.basis_iff",
    "PriorArt.BoundaryPolicy.bounded_visits",
    "PriorArt.BoundaryPolicy.quotient_iff",
    "PriorArt.BoundaryPolicy.unsafe_iff",
    "PriorArt.BoundarySpectrum.a_square",
    "PriorArt.BoundarySpectrum.ab_iterate",
    "PriorArt.BoundarySpectrum.b_square",
    "PriorArt.BoundarySpectrum.bounded_visits",
    "PriorArt.BoundarySpectrum.enumerated_basis",
    "PriorArt.BoundarySpectrum.exact_representation",
    "PriorArt.BoundarySpectrum.family",
    "PriorArt.BoundarySpectrum.representation",
    "PriorArt.BoundarySpectrum.selfReturn_square",
    "PriorArt.BoundarySpectrum.singleton_test",
    "PriorArt.BoundarySwitch.allocated_steps",
    "PriorArt.BoundarySwitch.table_steps",
    "PriorArt.BoundaryUndecidable.no_safety_decider",
    "PriorArt.BoundaryUndecidable.no_safety_recognizer",
    "PriorArt.BoundaryWrapper.Regression.separation_removed",
    "PriorArt.BoundaryWrapper.wrapper_language",
    "PriorArt.ChungCompatibility.quotient_projection",
    "PriorArt.ChungSeparation.total_separation",
    "PriorArt.ChungTerminatingSeparation.terminating_separation",
    "PriorArt.CompareHalts.both_halt",
    "PriorArt.CompareSources.two_carriers_same_prefix",
    "PriorArt.DirectObservable.original_universality",
    "PriorArt.DirectedGizmos.positions_iff",
    "PriorArt.DirectedQuotient.class_execution_iff",
    "PriorArt.DirectedTensor.tensor_language",
    "PriorArt.DirectedWiring.hidden_equivalent",
    "PriorArt.ExecutableHiding.finite_hidden_eq",
    "PriorArt.ExecutableLabelCut.quotient_correct",
    "PriorArt.ExecutableLabelCut.safe_correct",
    "PriorArt.FiniteResidual.finite_residual_iff",
    "PriorArt.FlatImport.importCircuit_exact",
    "PriorArt.FlatImportFixture.smallCPU_roundTrip",
    "PriorArt.FullImportCheck.replayCheck_native",
    "PriorArt.FullImportCheck.replayCheck_native_from_rest",
    "PriorArt.FullImportCheck.replayCheck_sound",
    "PriorArt.GoalTerminalization.bounded_reach_iff",
    "PriorArt.GoalTerminalization.class_bounded_reach_iff",
    "PriorArt.InjectiveCalls.quotient_least",
    "PriorArt.InteropExamples.Bickford.exported",
    "PriorArt.InteropExamples.pitt",
    "PriorArt.LabelCutGap.quotient_gap_realized",
    "PriorArt.LabelCutNetwork.quotient_iff_cut",
    "PriorArt.LabelCutQuotient.bounded_quotient_counterexample",
    "PriorArt.LabelCutQuotient.quotient_iff_label_cut",
    "PriorArt.LanguageTensor.public_language_iff",
    "PriorArt.OneBarrelReceiptAdapter.blueprint_metered",
    "PriorArt.OneBarrelReceiptAdapter.next_blueprint_metered",
    "PriorArt.OneBitGap.one_bit_gap",
    "PriorArt.OneBitGap.reset",
    "PriorArt.OperationalQuotient.fixed_decorated_iff",
    "PriorArt.OperationalQuotient.uniform_decorated_iff",
    "PriorArt.PittObservable.observation_iff",
    "PriorArt.Progress.scan_classifies",
    "PriorArt.ReachableResidual.safe_confined_iff",
    "PriorArt.ResetCompiler.compile_correct",
    "PriorArt.ResetCompiler.materialize_correct",
    "PriorArt.ResetCompiler.materialize_length",
    "PriorArt.ResetCompiler.materialize_unique",
    "PriorArt.ResetCut.quotient_budget_iff",
    "PriorArt.ResetCut.quotient_iff_cut",
    "PriorArt.ResetCut.reset_every_call",
    "PriorArt.ResetExecutableBridge.compiler_checker_commutes",
    "PriorArt.ResourceBounds.bick_local_exact",
    "PriorArt.ResourceBounds.umc_local_exact",
    "PriorArt.ResourceComparison.Flat.translatedBoard_contract",
    "PriorArt.ResourceComparison.pair_context_iff",
    "PriorArt.RippleBit.full_adder",
    "PriorArt.RippleMeter.word_meter",
    "PriorArt.RippleNative.native_word",
    "PriorArt.RippleTyped.typed_block_first",
    "PriorArt.RippleWord.word_first",
    "PriorArt.SelectiveHardness.sound_iff_cover",
    "PriorArt.SelectiveOperational.actual_fixed_iff",
    "PriorArt.SelectiveOperational.actual_uniform_iff",
    "PriorArt.SelectiveQuotientHardness.quotient_iff_cover",
    "PriorArt.Sharp.Linear.exact_linear",
    "PriorArt.Sharp.Linear.exact_literal_classes",
    "PriorArt.Sharp.Linear.visits",
    "PriorArt.Sharp.Quadratic.diverges",
    "PriorArt.Sharp.Quadratic.exact_quadratic",
    "PriorArt.Sharp.one_terminal_bound",
    "PriorArt.Sharp.sharp_quotient_bound",
    "PriorArt.Sharp.small_quotient_cut",
    "PriorArt.Sharp.twice_bound",
    "PriorArt.ShortCalls.Binary.bipartite",
    "PriorArt.ShortCalls.Binary.matching_optimal",
    "PriorArt.ShortCalls.Binary.quotient_iff_cover",
    "PriorArt.ShortCalls.ThreeStates.quotient_iff_not_wins",
    "PriorArt.ShortCalls.ThreeVisits.quotient_iff_not_wins",
    "PriorArt.ShortCalls.Uniform.quotient_iff_cross",
    "PriorArt.TreeRAM12.read_native",
    "PriorArt.TreeRAMCapacity.four_mebibyte_retained_lower_bound",
    "PriorArt.TreeRAMCapacity.transport_cube_bound",
    "PriorArt.TwoLetterCover.quotient_iff_cover",
    "PriorArt.TwoLetterCover.zero_or_one",
    "PriorArt.TypedElaboration.flatten_sound",
    "PriorArt.UMCObservable.UniversalLine.arbitrary_program",
    "PriorArt.WordEndpoint.quotient_endpoint_iff",
    "PriorArt.WordEndpoint.representative_iff",
}

def main() -> None:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--incremental", action="store_true",
                   help="Skip lake clean (fresh build preferred)")
    args = p.parse_args()
    lock = json.loads((ROOT / "integrity-lock.json").read_text())
    for path, digest in lock["sha256"].items():
        actual = hashlib.sha256((ROOT / path).read_bytes()).hexdigest()
        if actual != digest:
            raise SystemExit(f"LOCK MISMATCH: {path}")
    version = subprocess.check_output(["lean", "--version"], text=True)
    if "version 4.24.0" not in version:
        raise SystemExit(f"Unexpected Lean version: {version}")
    if not args.incremental:
        subprocess.run(["lake", "clean"], cwd=ROOT, check=True)
    result = subprocess.run(["lake", "build"], cwd=ROOT,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            text=True)
    text = result.stdout
    print(text, end="")
    if result.returncode:
        raise SystemExit(result.returncode)
    if re.search(r"(\bwarning:|\berror:|sorryAx)", text):
        raise SystemExit("Compiler or axiom audit veto")
    for axes in re.findall(r"depends on axioms: \[([^\]]*)\]", text):
        unexpected = {a.strip() for a in axes.split(",") if a.strip()} - ALLOWED
        if unexpected:
            raise SystemExit(f"Nonstandard axioms: {sorted(unexpected)}")
    audited = re.search(r"INTEGRITY PASS: (\d+) public PriorArt/MarbleCore theorems audited", text)
    if not audited or int(audited[1]) < 200:
        raise SystemExit("Namespace-wide audit missing or incomplete")
    found = set(re.findall(r"DEPENDENCY PASS: ([\w.]+)", text))
    if not EXPECTED.issubset(found):
        raise SystemExit(f"Missing dependency checks: {sorted(EXPECTED-found)}")
    print(f"VERIFIED: {len(lock['sha256'])} locked files, "
          f"{audited[1]} theorem declarations, {len(found)} dependency checks.")

if __name__ == "__main__":
    main()
