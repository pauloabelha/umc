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
    "MarbleCore.RAMControlPath.stages_segment",
    "MarbleCore.RAMControlPath.ram_honesty_progress",
    "MarbleCore.Marbly8Uniform.instruction_honesty_progress",
    "MarbleCore.Marbly8Uniform.instruction_initial_matches",
    "MarbleCore.Marbly8Uniform.instruction_legal_end",
    "MarbleCore.Marbly8Uniform.instruction_native",

    "MarbleCore.CanonicalRAMCommand.load_command",
    "MarbleCore.CanonicalRAMCommand.store_command",
    "MarbleCore.CanonicalRAMCommand.set_command",

    "MarbleCore.Marbly8Uniform.canonical_native_from_rest",

    "MarbleCore.CPUMoveBody.body_segment",
    "MarbleCore.Marbly8Uniform.fourteen_opcode_honesty_progress",
    "MarbleCore.Marbly8Uniform.move_honesty",
    "MarbleCore.Marbly8Uniform.move_honesty_progress",
    "MarbleCore.LoadWordBody.load_word",
    "MarbleCore.StoreWordBody.store_word",
    "MarbleCore.RAMQuiet.segment_of_visits",

    "MarbleCore.CPUArith.arith_honesty_progress",
    "MarbleCore.CPUArith.exact_arithmetic_instruction",
    "MarbleCore.DecdHonestyProgress.decd_honesty_progress",
    "MarbleCore.Marbly8Uniform.six_opcode_honesty_progress",

    "MarbleCore.Marbly8ISALegal.step_legal",
    "MarbleCore.Marbly8Canonical.canonical_halt",
    "MarbleCore.Marbly8Uniform.halt_honesty_progress",
    "MarbleCore.Marbly8Uniform.jump_honesty_progress",
    "MarbleCore.Marbly8Uniform.branch_honesty_progress",
    "MarbleCore.Dispatcher.dispatch_native",
    "MarbleCore.Marbly8Uniform.native_of_honesty_progress",

    "MarbleCore.Marbly8Halt.halt_checkpoint_uniform",
    "MarbleCore.Marbly8Halt.halt_native",

    "MarbleCore.RegisterFlagWord.access_native",
    "MarbleCore.SharedRAM8Ready.ready_native",
    "MarbleCore.Marbly8Checked.instruction_honesty",
    "MarbleCore.Marbly8Checked.fibonacci_native_from_rest",
    "MarbleCore.Marbly8RAMProjection.checked_ram_native",

    "MarbleCore.RegisterFlagWord.word_native",
    "MarbleCore.RegisterFlagWord.right_native",
    "MarbleCore.CallMux.call_native",
    "MarbleCore.ReadMux.call_first",
    "MarbleCore.SharedRAM8Check.accepted_native",

    "MarbleCore.BusCheck.witness_native",
    "MarbleCore.Bus.alu_embeds",
    "MarbleCore.Bus.ram_embeds",

    "MarbleCore.RegisterLogicFullWord.word_native",
    "MarbleCore.SharedAddress.audit_native",

    "MarbleCore.RegisterALUWord.word_native",
    "MarbleCore.RegisterLogicWord.arithmetic_native",
    "MarbleCore.SerialRAMGenerator.word_native",
    "MarbleCore.SerialRAMGenerator.set_address_native",

    "MarbleCore.SerialRAM12.command_native",
    "MarbleCore.SerialRAM12.command_honest",

    "PriorArt.RippleNative.native_word",
    "MarbleCore.RegisterALU.native_honesty",
    "MarbleCore.RegisterALU.preserves_register_wires",

    "MarbleCore.RegisterBank.bank_native_honesty",
    "PriorArt.RippleWord.word_first",
    "PriorArt.RippleTyped.typed_block_first",
    "PriorArt.RippleMeter.word_meter",
    "PriorArt.TreeRAMCapacity.transport_cube_bound",

    "MarbleCore.RegisterCell.native_honesty",
    "MarbleCore.RegisterBank.bank_honesty",
    "PriorArt.RippleBit.full_adder",
    "PriorArt.TreeRAM12.read_native",
    "PriorArt.TreeRAMCapacity.four_mebibyte_retained_lower_bound",

    "PriorArt.FullImportCheck.replayCheck_native_from_rest",
    "PriorArt.FullImportCheck.replayCheck_sound",
    "PriorArt.FullImportCheck.replayCheck_native",
    "PriorArt.FlatImportFixture.smallCPU_roundTrip",
    "PriorArt.FlatImport.importCircuit_exact",
    "PriorArt.OneBarrelReceiptAdapter.next_blueprint_metered",
    "PriorArt.TypedElaboration.flatten_sound",
    "PriorArt.OneBarrelReceiptAdapter.blueprint_metered",
    "PriorArt.ResetExecutableBridge.compiler_checker_commutes",
    "PriorArt.BipartiteRealization.quotient_realizes",
    "PriorArt.InjectiveCalls.quotient_least",
    "PriorArt.OneBitGap.one_bit_gap",
    "PriorArt.OneBitGap.reset",
    "PriorArt.ResetCompiler.compile_correct",
    "PriorArt.ResetCompiler.materialize_correct",
    "PriorArt.ResetCompiler.materialize_length",
    "PriorArt.ResetCompiler.materialize_unique",
    "PriorArt.ResetCut.quotient_budget_iff",
    "PriorArt.ResetCut.quotient_iff_cut",
    "PriorArt.ResetCut.reset_every_call",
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
    "PriorArt.TwoLetterCover.quotient_iff_cover",
    "PriorArt.TwoLetterCover.zero_or_one",

    "PriorArt.CompareSources.two_carriers_same_prefix",
    "PriorArt.CompareHalts.both_halt",
    "PriorArt.BickfordObservable.observation_iff",
    "PriorArt.PittObservable.observation_iff",
    "PriorArt.UMCObservable.UniversalLine.arbitrary_program",
    "PriorArt.InteropExamples.Bickford.exported",
    "PriorArt.InteropExamples.pitt",
    "PriorArt.DirectedGizmos.positions_iff",
    "PriorArt.DirectedWiring.hidden_equivalent",
    "PriorArt.DirectedTensor.tensor_language",
    "PriorArt.LanguageTensor.public_language_iff",
    "PriorArt.DirectedQuotient.class_execution_iff",
    "PriorArt.ChungCompatibility.quotient_projection",
    "PriorArt.ChungSeparation.total_separation",
    "PriorArt.ChungTerminatingSeparation.terminating_separation",
    "PriorArt.GoalTerminalization.bounded_reach_iff",
    "PriorArt.GoalTerminalization.class_bounded_reach_iff",
    "PriorArt.BoundaryInsulation.insulated_ordinary_iff",
    "PriorArt.BoundaryWrapper.wrapper_language",
    "PriorArt.BoundaryWrapper.Regression.separation_removed",
    "PriorArt.SelectiveOperational.actual_uniform_iff",
    "PriorArt.SelectiveOperational.actual_fixed_iff",
    "PriorArt.SelectiveHardness.sound_iff_cover",
    "PriorArt.OperationalQuotient.uniform_decorated_iff",
    "PriorArt.OperationalQuotient.fixed_decorated_iff",
    "PriorArt.SelectiveQuotientHardness.quotient_iff_cover",
    "PriorArt.WordEndpoint.quotient_endpoint_iff",
    "PriorArt.WordEndpoint.representative_iff",
    "PriorArt.LabelCutQuotient.quotient_iff_label_cut",
    "PriorArt.LabelCutNetwork.quotient_iff_cut",
    "PriorArt.LabelCutGap.quotient_gap_realized",
    "PriorArt.ExecutableLabelCut.safe_correct",
    "PriorArt.ExecutableLabelCut.quotient_correct",
    "PriorArt.LabelCutQuotient.bounded_quotient_counterexample",
    "PriorArt.ReachableResidual.safe_confined_iff",
    "PriorArt.Progress.scan_classifies",
    "PriorArt.FiniteResidual.finite_residual_iff",
    "PriorArt.ExecutableHiding.finite_hidden_eq",
    "PriorArt.DirectObservable.original_universality",
    "PriorArt.ResourceComparison.pair_context_iff",
    "PriorArt.ResourceComparison.Flat.translatedBoard_contract",
    "PriorArt.ResourceBounds.bick_local_exact",
    "PriorArt.ResourceBounds.umc_local_exact",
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
