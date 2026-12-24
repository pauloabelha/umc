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
    "PriorArt.OneBitGap.reset",
    "PriorArt.OneBitGap.one_bit_gap",
    "PriorArt.TwoLetterCover.quotient_iff_cover",
    "PriorArt.TwoLetterCover.zero_or_one",
    "PriorArt.InjectiveCalls.quotient_least",
    "PriorArt.ResetCut.reset_every_call",
    "PriorArt.ResetCut.quotient_iff_cut",
    "PriorArt.ResetCut.quotient_budget_iff",
    "PriorArt.ResetCompiler.compile_correct",
    "PriorArt.ResetCompiler.materialize_correct",
    "PriorArt.ResetCompiler.materialize_unique",
    "PriorArt.ResetCompiler.materialize_length",
    "PriorArt.Sharp.small_quotient_cut",
    "PriorArt.Sharp.sharp_quotient_bound",
    "PriorArt.Sharp.one_terminal_bound",
    "PriorArt.Sharp.twice_bound",
    "PriorArt.Sharp.Linear.exact_linear",
    "PriorArt.Sharp.Linear.exact_literal_classes",
    "PriorArt.Sharp.Linear.visits",
    "PriorArt.Sharp.Quadratic.exact_quadratic",
    "PriorArt.Sharp.Quadratic.diverges",
    "PriorArt.ShortCalls.Binary.quotient_iff_cover",
    "PriorArt.ShortCalls.Binary.bipartite",
    "PriorArt.ShortCalls.Binary.matching_optimal",
    "PriorArt.ShortCalls.Uniform.quotient_iff_cross",
    "PriorArt.BipartiteRealization.quotient_realizes",
    "PriorArt.ShortCalls.ThreeVisits.quotient_iff_not_wins",
    "PriorArt.ShortCalls.ThreeStates.quotient_iff_not_wins",
    "PriorArt.BoundaryCuts.nested",
    "PriorArt.BoundaryCuts.common_section",
    "PriorArt.BoundaryCuts.one_inlet",
    "PriorArt.BoundaryAlternator.hidden_reset",
    "PriorArt.BoundaryAlternator.bounded_visits",
    "PriorArt.BoundaryAlternator.exact_length",
    "PriorArt.BoundaryAlternator.quotient_iff_not_halts",
    "PriorArt.BoundaryAlternator.mask_at_halt",
    "PriorArt.BoundaryAlternator.one_entrance",
    "PriorArt.BoundaryAlternator.one_visit",
    "PriorArt.BoundaryUndecidable.no_safety_recognizer",
    "PriorArt.BoundaryUndecidable.no_safety_decider",
    "PriorArt.BoundaryFixedLine.halts_iff_stops",
    "PriorArt.BoundaryFixedLine.exact_masks",
    "PriorArt.BoundaryFixedLine.no_safety_recognizer",
    "PriorArt.BoundaryFixedLine.no_safety_decider",
    "PriorArt.BoundaryCapacity.interruption_bound",
    "PriorArt.BoundaryCapacity.single_reset_bound",
    "PriorArt.BoundaryCapacity.injective_bound",
    "PriorArt.BoundaryCapacity.wrapped_bound",
    "PriorArt.BoundaryCapacity.interruption_kraft",
    "PriorArt.BoundaryLocal.row_path",
    "PriorArt.BoundaryLocal.hidden_reset",
    "PriorArt.BoundaryLocal.agreement_iff",
    "PriorArt.BoundaryLocal.mask_correct",
    "PriorArt.BoundaryLocal.exact_length",
    "PriorArt.BoundaryLocal.source_iff",
    "PriorArt.BoundaryLocal.no_recognizer",
    "PriorArt.BoundaryLocal.no_decider",
    "PriorArt.BoundarySwitch.table_steps",
    "PriorArt.BoundarySwitch.allocated_steps",
    "PriorArt.BoundaryInjective.chain",
    "PriorArt.BoundaryInjective.forced_gate",
    "PriorArt.BoundaryInjective.unsafe_empty",
    "PriorArt.BoundaryInjective.singleton_iff",
    "PriorArt.BoundaryInjective.Both.one",
    "PriorArt.BoundaryInjective.Both.restored",
    "PriorArt.BoundaryInjective.Both.necessary",
    "PriorArt.BoundaryMerge.binary",
    "PriorArt.BoundaryMerge.first_iff",
    "PriorArt.BoundaryMerge.runs_iff",
    "PriorArt.BoundaryMerge.positive_iff",
    "PriorArt.BoundaryMerge.agrees_iff",
    "PriorArt.BoundaryMerge.alternator",
    "PriorArt.BoundaryPolicy.bounded_visits",
    "PriorArt.BoundaryPolicy.quotient_iff",
    "PriorArt.BoundaryPolicy.unsafe_iff",
    "PriorArt.BoundaryPolicy.basis_iff",
    "PriorArt.BoundarySpectrum.bounded_visits",
    "PriorArt.BoundarySpectrum.representation",
    "PriorArt.BoundarySpectrum.exact_representation",
    "PriorArt.BoundarySpectrum.family",
    "PriorArt.BoundarySpectrum.singleton_test",
    "PriorArt.BoundarySpectrum.enumerated_basis",
    "PriorArt.BoundarySpectrum.a_square",
    "PriorArt.BoundarySpectrum.b_square",
    "PriorArt.BoundarySpectrum.ab_iterate",
    "PriorArt.BoundarySpectrum.selfReturn_square",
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
    audited = re.search(r"INTEGRITY PASS: (\d+) public PriorArt theorems audited", text)
    if not audited or int(audited[1]) < 200:
        raise SystemExit("Namespace-wide audit missing or incomplete")
    found = set(re.findall(r"DEPENDENCY PASS: ([\w.]+)", text))
    if not EXPECTED.issubset(found):
        raise SystemExit(f"Missing dependency checks: {sorted(EXPECTED-found)}")
    print(f"VERIFIED: {len(lock['sha256'])} locked files, "
          f"{audited[1]} theorem declarations, {len(found)} dependency checks.")

if __name__ == "__main__":
    main()
