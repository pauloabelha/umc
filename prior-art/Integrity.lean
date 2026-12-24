import Lean
import Lean.Util.CollectAxioms
import CompareHalts
import BickfordExample
import BickfordMemoryFamily
import PittMemoryFamily
import ExternalCertificates
import InteropExamples
import UMCObservable
import DirectedTensor
import LanguageTensor
import DirectedQuotient
import ChungCompatibility
import ChungSeparation
import ChungTerminatingSeparation
import GoalTerminalization
import BoundaryWrapper
import SelectiveOperational
import SelectiveHardness
import SelectiveQuotientHardness
import LabelCutQuotient
import LabelCutGap
import ReachableResidual
import Progress
import FiniteResidual
import ExecutableHiding
import DirectObservable
import ResourceComparison
import ResourceBounds
import DirectedGizmos
import DirectedWiring
import Substitution
import Normalize
import ResetTable
import ResetCut
import ResetCompiler
import OneBitGap
import TwoLetterCover
import InjectiveCalls
import SharpBound
import SharpMachine
import SharpLinear
import SharpQuadratic
import LocalObservation
import LocalBinary
import LocalBinaryBridge
import LocalMatching
import LocalUniform
import LocalSource
import LocalRoute
import LocalThreeVisits
import LocalThreeStates
import BipartiteRealization
import BoundaryCuts
import BoundaryAlternator
import BoundaryUndecidable
import BoundaryFixedLine
import BoundaryCapacity
import BoundaryLocal
import BoundaryLocalBridge
import BoundarySwitch
import BoundaryInjective
import BoundaryMerge
import BoundaryPolicy
import BoundarySpectrum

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
run_cmd (checkDependencies ``PriorArt.DirectedGizmos.positions_iff
  [``PriorArt.Substitution.context_iff, ``PriorArt.IOLanguage.context_run,
   ``PriorArt.Substitution.advance, ``PriorArt.Network.advance])
run_cmd (checkDependencies ``PriorArt.DirectedWiring.hidden_equivalent
  [``PriorArt.IOLanguage.context_run, ``PriorArt.Network.advance])
run_cmd (checkDependencies ``PriorArt.DirectedTensor.tensor_language
  [``PriorArt.DirectedTensor.tensor, ``PriorArt.IOLanguage.trace])
run_cmd (checkDependencies ``PriorArt.LanguageTensor.public_language_iff
  [``PriorArt.LanguageTensor.hidden_trace_iff, ``PriorArt.LanguageTensor.project,
   ``PriorArt.Network.advance])
run_cmd (checkDependencies ``PriorArt.DirectObservable.original_universality
  [``PriorArt.DirectObservable.exact_observation, ``PriorArt.DirectObservable.native_observation,
   ``Direct.universal, ``PriorArt.Observable.observation_iff])
run_cmd (checkDependencies ``PriorArt.ResourceComparison.pair_context_iff
  [``PriorArt.Substitution.context_iff, ``PriorArt.Substitution.Example.pair_contract])
run_cmd (checkDependencies ``PriorArt.ResourceComparison.Flat.translatedBoard_contract
  [``PriorArt.ResourceComparison.Flat.translatedBoard_checked, ``PriorArt.Certificate.document_sound,
   ``PriorArt.Certificate.advance])
run_cmd (checkDependencies ``PriorArt.DirectedQuotient.class_execution_iff
  [``PriorArt.LanguageTensor.public_language_iff, ``PriorArt.DirectedQuotient.class_public_iff,
   ``PriorArt.Network.advance])
run_cmd (checkDependencies ``PriorArt.Progress.scan_classifies
  [``PriorArt.Progress.scan_valid, ``PriorArt.Progress.bounded_lasso,
   ``PriorArt.Progress.lasso_diverges])
run_cmd (checkDependencies ``PriorArt.FiniteResidual.finite_residual_iff
  [``PriorArt.FiniteResidual.finite_realizes, ``PriorArt.FiniteResidual.finite_component_bound])
run_cmd (checkDependencies ``PriorArt.ExecutableHiding.finite_hidden_eq
  [``PriorArt.ExecutableHiding.finite_cross_iff, ``PriorArt.Progress.scan_classifies,
   ``PriorArt.DirectedWiring.hidden_iff])
run_cmd (checkDependencies ``PriorArt.ChungCompatibility.quotient_projection
  [``PriorArt.ChungCompatibility.ordinary_restricted_execution_iff,
   ``PriorArt.ChungCompatibility.ordinary_quotient_tagged,
   ``PriorArt.ChungCompatibility.contraction_blocks,
   ``PriorArt.DirectedQuotient.class_execution_iff])
run_cmd (checkDependencies ``PriorArt.ResourceBounds.bick_local_exact
  [``PriorArt.BickfordRefinement.cell_correct, ``PriorArt.BickfordRefinement.execute])
run_cmd (checkDependencies ``PriorArt.ResourceBounds.umc_local_exact
  [``Direct.instruction_exact, ``PriorArt.ResourceBounds.umc_cost_exact])
run_cmd (checkDependencies ``PriorArt.ChungSeparation.total_separation
  [``PriorArt.ChungSeparation.hidden_total_equal, ``PriorArt.ChungSeparation.bTotal_ordinary_not,
   ``PriorArt.ChungCompatibility.ordinary_quotient_tagged])
run_cmd (checkDependencies ``PriorArt.ChungTerminatingSeparation.terminating_separation
  [``PriorArt.ChungTerminatingSeparation.hidden_cross_equal,
   ``PriorArt.ChungTerminatingSeparation.all_completed,
   ``PriorArt.ChungTerminatingSeparation.b_ordinary_not,
   ``PriorArt.ChungCompatibility.ordinary_quotient_tagged])
run_cmd (checkDependencies ``PriorArt.GoalTerminalization.bounded_reach_iff
  [``PriorArt.GoalTerminalization.advance_before, ``PriorArt.GoalTerminalization.terminal_trace_firstHit,
   ``PriorArt.Network.advance, ``PriorArt.Common.run])
run_cmd (checkDependencies ``PriorArt.GoalTerminalization.class_bounded_reach_iff
  [``PriorArt.GoalTerminalization.bounded_reach_iff, ``PriorArt.DirectedQuotient.fromClasses])
run_cmd (checkDependencies ``PriorArt.BoundaryInsulation.insulated_ordinary_iff
  [``PriorArt.ChungCompatibility.ordinary_quotient_tagged,
   ``PriorArt.ChungCompatibility.contraction_blocks,
   ``PriorArt.DirectedQuotient.class_execution_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryWrapper.wrapper_language
  [``PriorArt.BoundaryInsulation.insulated_ordinary_iff,
   ``PriorArt.BoundaryWrapper.wrapped_run, ``PriorArt.Network.advance])
run_cmd (checkDependencies ``PriorArt.BoundaryWrapper.Regression.separation_removed
  [``PriorArt.BoundaryWrapper.wrapper_language,
   ``PriorArt.ChungTerminatingSeparation.hidden_cross_equal])
run_cmd (checkDependencies ``PriorArt.SelectiveOperational.actual_uniform_iff
  [``PriorArt.SelectiveOperational.selected_moved_iff, ``PriorArt.SelectiveResidual.uniform_mask_iff,
   ``PriorArt.SelectiveInsulation.selected_run])
run_cmd (checkDependencies ``PriorArt.SelectiveOperational.actual_fixed_iff
  [``PriorArt.SelectiveOperational.selected_moved_iff, ``PriorArt.SelectiveResidual.fixed_mask_iff,
   ``PriorArt.SelectiveResidual.tagged_iff])
run_cmd (checkDependencies ``PriorArt.SelectiveHardness.sound_iff_cover
  [``PriorArt.SelectiveHardness.cover_sound, ``PriorArt.SelectiveHardness.missed_edge_bad,
   ``PriorArt.SelectiveHardness.step])
run_cmd (checkDependencies ``PriorArt.OperationalQuotient.uniform_decorated_iff
  [``PriorArt.OperationalQuotient.ordinary_iff_observed, ``PriorArt.SelectiveResidual.uniform_mask_iff,
   ``PriorArt.OperationalQuotient.strict_legal_iff])
run_cmd (checkDependencies ``PriorArt.OperationalQuotient.fixed_decorated_iff
  [``PriorArt.ChungCompatibility.ordinary_quotient_tagged,
   ``PriorArt.SelectiveResidual.fixed_mask_iff, ``PriorArt.OperationalQuotient.wrapper_observed_store])
run_cmd (checkDependencies ``PriorArt.SelectiveQuotientHardness.quotient_iff_cover
  [``PriorArt.SelectiveHardness.sound_iff_cover, ``PriorArt.SelectiveHardnessNetwork.operational_run,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.WordEndpoint.quotient_endpoint_iff
  [``PriorArt.WordEndpoint.endpoint_iff, ``PriorArt.WordEndpoint.strip_survivor,
   ``PriorArt.WordEndpoint.insert_idles, ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.WordEndpoint.representative_iff
  [``PriorArt.WordEndpoint.endpoint_iff, ``PriorArt.SelectiveResidual.fixed_mask_iff,
   ``PriorArt.WordEndpoint.tag_is_endpoint])
run_cmd (checkDependencies ``PriorArt.LabelCutQuotient.quotient_iff_label_cut
  [``PriorArt.LabelCutForward.safe_iff_label_cut, ``PriorArt.LabelCutForward.compression_iff,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.LabelCutNetwork.quotient_iff_cut
  [``PriorArt.LabelCutNative.sound_iff_cut, ``PriorArt.LabelCutNetwork.operational_run,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.LabelCutGap.quotient_gap_realized
  [``PriorArt.LabelCutNetwork.quotient_iff_cut, ``PriorArt.LabelCutNetwork.uniform_quotient_iff_target_colors,
   ``PriorArt.LabelCutGap.masks_realize_gap])
run_cmd (checkDependencies ``PriorArt.LabelCutQuotient.bounded_quotient_counterexample
  [``PriorArt.LabelCutForward.bounded_bad_witness, ``PriorArt.LabelCutForward.compression_expands,
   ``PriorArt.LabelCutQuotient.quotient_iff_label_cut])
run_cmd (checkDependencies ``PriorArt.ReachableResidual.safe_confined_iff
  [``PriorArt.ReachableResidual.forced_necessary, ``PriorArt.ReachableResidual.confined_sufficient,
   ``PriorArt.ReachableResidual.confinement_iff])

run_cmd (checkDependencies ``PriorArt.OneBitGap.reset
  [``PriorArt.ResetTable.hidden_constant,
   ``PriorArt.ResetTable.network_reset_in_two])
run_cmd (checkDependencies ``PriorArt.OneBitGap.one_bit_gap
  [``PriorArt.OneBitGap.fixed_iff,
   ``PriorArt.OneBitGap.uniform_iff,
   ``PriorArt.OneBitGap.lower,
   ``PriorArt.ResetTable.safe_quotient_iff])
run_cmd (checkDependencies ``PriorArt.TwoLetterCover.quotient_iff_cover
  [``PriorArt.TwoLetterCover.native_cover,
   ``PriorArt.TwoLetterCover.missed,
   ``PriorArt.ResetTable.safe_quotient_iff])
run_cmd (checkDependencies ``PriorArt.TwoLetterCover.zero_or_one
  [``PriorArt.TwoLetterCover.ordinary_letter,
   ``PriorArt.ResetTable.Strict])
run_cmd (checkDependencies ``PriorArt.InjectiveCalls.quotient_least
  [``PriorArt.InjectiveCalls.self_return,
   ``PriorArt.ReachableResidual.confined_sufficient,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.ResetCut.reset_every_call
  [``PriorArt.ResetTable.hidden_constant,
   ``PriorArt.ResetTable.network_reset_in_two,
   ``PriorArt.ResetTable.operational_run])
run_cmd (checkDependencies ``PriorArt.ResetCut.quotient_iff_cut
  [``PriorArt.ResetCut.cut_safe,
   ``PriorArt.ResetCut.safe_cut,
   ``PriorArt.ResetCut.surviving_compresses,
   ``PriorArt.ResetTable.safe_quotient_iff])
run_cmd (checkDependencies ``PriorArt.ResetCut.quotient_budget_iff
  [``PriorArt.ResetCut.quotient_iff_cut,
   ``PriorArt.ResetCut.projection_cost,
   ``PriorArt.ResetCut.extension_cost])
run_cmd (checkDependencies ``PriorArt.ResetCompiler.compile_correct
  [``PriorArt.ResetCompiler.compileRow_correct,
   ``PriorArt.ResetCompiler.pairReach_correct,
   ``PriorArt.ResetCompiler.hasEdge_correct])
run_cmd (checkDependencies ``PriorArt.ResetCompiler.materialize_correct
  [``PriorArt.ResetCompiler.compileRow_correct,
   ``PriorArt.ResetCut.states_all,
   ``PriorArt.ResetCut.inputs_all])
run_cmd (checkDependencies ``PriorArt.ResetCompiler.materialize_unique
  [``PriorArt.ResetCut.states_unique,
   ``PriorArt.ResetCut.inputs_unique])
run_cmd (checkDependencies ``PriorArt.ResetCompiler.materialize_length
  [``PriorArt.ResetCut.states_length,
   ``PriorArt.ResetCut.inputs_length])
run_cmd (checkDependencies ``PriorArt.Sharp.small_quotient_cut
  [``PriorArt.Sharp.small_cut,
   ``PriorArt.Sharp.small_permitted,
   ``PriorArt.LabelCutForward.compression_iff,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.Sharp.sharp_quotient_bound
  [``PriorArt.Sharp.refinement_bound,
   ``PriorArt.Sharp.completed_balanced,
   ``PriorArt.LabelCutForward.bounded_reach,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.Sharp.one_terminal_bound
  [``PriorArt.Sharp.sharp_quotient_bound,
   ``PriorArt.Sharp.one_class])
run_cmd (checkDependencies ``PriorArt.Sharp.twice_bound
  [``PriorArt.Sharp.sharp_quotient_bound,
   ``PriorArt.Sharp.finite_cover])
run_cmd (checkDependencies ``PriorArt.Sharp.Linear.exact_linear
  [``PriorArt.Sharp.Linear.start_bad,
   ``PriorArt.Sharp.Linear.lower,
   ``PriorArt.Sharp.Machine.operational,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.Sharp.Linear.exact_literal_classes
  [``PriorArt.Sharp.Linear.exact_classes,
   ``PriorArt.Sharp.Linear.literal_classes,
   ``PriorArt.Sharp.refinement_bound])
run_cmd (checkDependencies ``PriorArt.Sharp.Linear.visits
  [``PriorArt.Sharp.Machine.two_visits,
   ``PriorArt.Sharp.Machine.operational,
   ``PriorArt.Network.advance])
run_cmd (checkDependencies ``PriorArt.Sharp.Quadratic.exact_quadratic
  [``PriorArt.Sharp.Quadratic.mismatch,
   ``PriorArt.Sharp.Quadratic.first_mismatch,
   ``PriorArt.Sharp.Quadratic.lower,
   ``PriorArt.Sharp.Machine.operational,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.Sharp.Quadratic.diverges
  [``PriorArt.Sharp.Machine.loop_walk,
   ``PriorArt.Sharp.Machine.operational])
run_cmd (checkDependencies ``PriorArt.ShortCalls.Binary.quotient_iff_cover
  [``PriorArt.ShortCalls.Binary.safe_iff_cover,
   ``PriorArt.ShortCalls.Binary.marker_iff,
   ``PriorArt.ShortCalls.Binary.moves,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.ShortCalls.Binary.bipartite
  [``PriorArt.ShortCalls.Binary.Edge,
   ``PriorArt.ShortCalls.Binary.Seed])
run_cmd (checkDependencies ``PriorArt.BipartiteRealization.quotient_realizes
  [``PriorArt.ShortCalls.Binary.quotient_iff_cover,
   ``PriorArt.BipartiteRealization.edges_open,
   ``PriorArt.BipartiteRealization.cover_safe])
run_cmd (checkDependencies ``PriorArt.ShortCalls.ThreeVisits.quotient_iff_not_wins
  [``PriorArt.ShortCalls.ThreeVisits.realizes,
   ``PriorArt.ShortCalls.ThreeVisits.simulation,
   ``PriorArt.ShortCalls.Table.quotient_safe_iff,
   ``PriorArt.ShortCalls.Pulse.simulation_safe_iff,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.ShortCalls.ThreeStates.quotient_iff_not_wins
  [``PriorArt.ShortCalls.ThreeStates.realizes,
   ``PriorArt.ShortCalls.ThreeStates.simulation,
   ``PriorArt.ShortCalls.Table.quotient_safe_iff,
   ``PriorArt.ShortCalls.Pulse.simulation_safe_iff,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.ShortCalls.Binary.matching_optimal
  [``PriorArt.ShortCalls.Binary.matching_lower_bound,
   ``PriorArt.ShortCalls.Binary.quotient_iff_cover])
run_cmd (checkDependencies ``PriorArt.ShortCalls.Uniform.quotient_iff_cross
  [``PriorArt.ShortCalls.Uniform.dangerous_iff_cross,
   ``PriorArt.OperationalQuotient.quotient_uniform_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryCuts.nested
  [``PriorArt.BoundaryCuts.forget,
   ``PriorArt.BoundaryCuts.join])
run_cmd (checkDependencies ``PriorArt.BoundaryCuts.common_section
  [``PriorArt.BoundaryCuts.nested])
run_cmd (checkDependencies ``PriorArt.BoundaryCuts.one_inlet
  [``PriorArt.BoundaryCuts.suffix,
   ``PriorArt.BoundaryCuts.resume,
   ``PriorArt.OperationalQuotient.quotient_uniform_iff,
   ``PriorArt.Common.run_append])
run_cmd (checkDependencies ``PriorArt.BoundaryAlternator.hidden_reset
  [``PriorArt.BoundaryAlternator.complete_reset,
   ``PriorArt.ResetTable.hidden_constant])
run_cmd (checkDependencies ``PriorArt.BoundaryAlternator.bounded_visits
  [``PriorArt.ResetTable.network_reset_in_two,
   ``PriorArt.Network.advance])
run_cmd (checkDependencies ``PriorArt.BoundaryAlternator.exact_length
  [``PriorArt.BoundaryAlternator.signal_obstruction,
   ``PriorArt.BoundaryAlternator.obstruction_lower,
   ``PriorArt.BoundaryAlternator.obstruction_iff,
   ``PriorArt.BoundaryAlternator.earlier])
run_cmd (checkDependencies ``PriorArt.BoundaryAlternator.quotient_iff_not_halts
  [``PriorArt.BoundaryAlternator.agreement_iff,
   ``PriorArt.BoundaryAlternator.exact_length,
   ``PriorArt.ResetTable.safe_quotient_iff,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryAlternator.mask_at_halt
  [``PriorArt.BoundaryAlternator.masked_iff,
   ``PriorArt.BoundaryAlternator.native_with_mask,
   ``PriorArt.ResetTable.safe_quotient_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryAlternator.one_entrance
  [``PriorArt.BoundaryAlternator.necessary_cross])
run_cmd (checkDependencies ``PriorArt.BoundaryAlternator.one_visit
  [``PriorArt.BoundaryAlternator.necessary_cross])
run_cmd (checkDependencies ``PriorArt.BoundaryUndecidable.no_safety_recognizer
  [``PriorArt.BoundaryUndecidable.no_recognizer,
   ``PriorArt.BoundaryUndecidable.safe_iff_nonhalting,
   ``PriorArt.BoundaryAlternator.quotient_iff_not_halts])
run_cmd (checkDependencies ``PriorArt.BoundaryUndecidable.no_safety_decider
  [``PriorArt.BoundaryUndecidable.no_decider,
   ``PriorArt.BoundaryUndecidable.no_recognizer,
   ``PriorArt.BoundaryUndecidable.recognizes_of_decides,
   ``PriorArt.BoundaryUndecidable.run_lift,
   ``PriorArt.BoundaryUndecidable.lifted_halt,
   ``PriorArt.BoundaryAlternator.quotient_iff_not_halts])
run_cmd (checkDependencies ``PriorArt.BoundaryFixedLine.halts_iff_stops
  [``PriorArt.BoundaryFixedLine.domain,
   ``PriorArt.BoundaryFixedLine.run_steps,
   ``PriorArt.BoundaryUndecidable.run_trace,
   ``Seven.table_domain,
   ``FixedNeighbor.SignedReplay.unbounded_exact,
   ``FixedNeighbor.SignedReplay.source_nonhalting_iff_arbitrarily_long_traces])
run_cmd (checkDependencies ``PriorArt.BoundaryFixedLine.exact_masks
  [``PriorArt.BoundaryFixedLine.halts_iff_stops,
   ``PriorArt.BoundaryFixedLine.live_two,
   ``PriorArt.BoundaryAlternator.masked_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryFixedLine.no_safety_recognizer
  [``PriorArt.BoundaryUndecidable.no_recognizer,
   ``PriorArt.BoundaryFixedLine.safe_iff_nonhalting,
   ``PriorArt.BoundaryFixedLine.halts_iff_stops])
run_cmd (checkDependencies ``PriorArt.BoundaryFixedLine.no_safety_decider
  [``PriorArt.BoundaryUndecidable.no_decider,
   ``PriorArt.BoundaryFixedLine.safe_iff_nonhalting,
   ``PriorArt.BoundaryFixedLine.halts_iff_stops,
   ``PriorArt.BoundaryAlternator.quotient_iff_not_halts])
run_cmd (checkDependencies ``PriorArt.BoundaryCapacity.interruption_bound
  [``PriorArt.BoundaryCapacity.interruption_cover,
   ``PriorArt.BoundaryCapacity.residual,
   ``PriorArt.BoundaryCapacity.ball_cover,
   ``PriorArt.BoundaryCapacity.exact_cover])
run_cmd (checkDependencies ``PriorArt.BoundaryCapacity.single_reset_bound
  [``PriorArt.BoundaryCapacity.interruption_bound])
run_cmd (checkDependencies ``PriorArt.BoundaryCapacity.injective_bound
  [``PriorArt.BoundaryCapacity.single_reset_bound])
run_cmd (checkDependencies ``PriorArt.BoundaryCapacity.wrapped_bound
  [``PriorArt.BoundaryCapacity.single_reset_bound,
   ``PriorArt.BoundaryCapacity.stop_of_positive,
   ``PriorArt.SelectiveOperational.selected_moved_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryCapacity.interruption_kraft
  [``PriorArt.BoundaryCapacity.kraft,
   ``PriorArt.BoundaryCapacity.residual])
run_cmd (checkDependencies ``PriorArt.BoundaryLocal.row_path
  [``PriorArt.BoundaryLocal.reset_path,
   ``PriorArt.BoundaryLocal.restore,
   ``PriorArt.BoundaryLocal.move_path,
   ``PriorArt.BoundaryLocal.push,
   ``PriorArt.BoundaryLocal.pop,
   ``PriorArt.BoundaryLocal.halt_path,
   ``PriorArt.Network.advance])
run_cmd (checkDependencies ``PriorArt.BoundaryLocal.hidden_reset
  [``PriorArt.BoundaryLocal.completion,
   ``PriorArt.BoundaryLocal.row_path,
   ``PriorArt.DirectedWiring.hidden_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryLocal.agreement_iff
  [``PriorArt.BoundaryLocal.public_words,
   ``PriorArt.BoundaryLocal.strict_words,
   ``PriorArt.BoundaryLocal.gate_move,
   ``PriorArt.BoundaryLocal.exit_move,
   ``PriorArt.BoundaryLocal.row_path,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryLocal.mask_correct
  [``PriorArt.BoundaryLocal.agreement_iff,
   ``PriorArt.BoundaryAlternator.native_with_mask,
   ``PriorArt.BoundaryLocal.haltAt_iff,
   ``PriorArt.BoundaryLocal.decode_step])
run_cmd (checkDependencies ``PriorArt.BoundaryLocal.exact_length
  [``PriorArt.BoundaryLocal.bad_iff,
   ``PriorArt.BoundaryAlternator.exact_length,
   ``PriorArt.BoundaryLocal.haltAt_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryLocal.source_iff
  [``PriorArt.BoundaryLocal.quotient_iff_not_halts,
   ``PriorArt.BoundaryLocal.decode_encode,
   ``PriorArt.BoundaryLocal.agreement_iff,
   ``PriorArt.BoundaryAlternator.quotient_iff_not_halts])
run_cmd (checkDependencies ``PriorArt.BoundaryLocal.no_recognizer
  [``PriorArt.BoundaryUndecidable.no_recognizer,
   ``PriorArt.BoundaryLocal.source_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryLocal.no_decider
  [``PriorArt.BoundaryUndecidable.no_decider,
   ``PriorArt.BoundaryLocal.source_iff,
   ``PriorArt.BoundaryLocal.push,
   ``PriorArt.BoundaryLocal.pop,
   ``PriorArt.BoundaryLocal.restore])
run_cmd (checkDependencies ``PriorArt.BoundarySwitch.table_steps
  [``PriorArt.BoundarySwitch.trace,
   ``PriorArt.BoundarySwitch.compile_correct,
   ``PriorArt.BoundarySwitch.inspect_eval,
   ``PriorArt.BoundarySwitch.repair_eval,
   ``Direct.call_exact])
run_cmd (checkDependencies ``PriorArt.BoundarySwitch.allocated_steps
  [``PriorArt.BoundarySwitch.table_steps,
   ``PriorArt.BoundarySwitch.allocated,
   ``PriorArt.BoundarySwitch.compile_slots,
   ``Direct.call_exact])
run_cmd (checkDependencies ``PriorArt.BoundaryInjective.chain
  [``PriorArt.BoundaryInjective.prefix_of_le,
   ``PriorArt.BoundaryCapacity.exact_cover,
   ``PriorArt.BoundaryCapacity.onRoute_run])
run_cmd (checkDependencies ``PriorArt.BoundaryInjective.forced_gate
  [``PriorArt.BoundaryInjective.chain,
   ``PriorArt.BoundaryInjective.bad_cross,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryInjective.unsafe_empty
  [``PriorArt.BoundaryInjective.forced_gate,
   ``PriorArt.BoundaryInjective.safe_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryInjective.singleton_iff
  [``PriorArt.BoundaryInjective.short_failure,
   ``PriorArt.BoundaryInjective.extend_context,
   ``PriorArt.BoundaryInjective.bad_iff,
   ``PriorArt.OperationalQuotient.strict_step_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryInjective.Both.one
  [``PriorArt.BoundaryInjective.Both.inverse])
run_cmd (checkDependencies ``PriorArt.BoundaryInjective.Both.restored
  [``PriorArt.BoundaryInjective.Both.board,
   ``PriorArt.Network.advance])
run_cmd (checkDependencies ``PriorArt.BoundaryInjective.Both.necessary
  [``PriorArt.BoundaryInjective.bad_cross,
   ``PriorArt.BoundaryInjective.safe_iff,
   ``PriorArt.BoundaryInjective.Both.board])
run_cmd (checkDependencies ``PriorArt.BoundaryMerge.binary
  [``PriorArt.BoundaryMerge.Codes,
   ``PriorArt.BoundaryCapacity.BoundedPred])
run_cmd (checkDependencies ``PriorArt.BoundaryMerge.first_iff
  [``PriorArt.BoundaryMerge.first,
   ``PriorArt.BoundaryMerge.countdown,
   ``PriorArt.Common.FirstExit.unique])
run_cmd (checkDependencies ``PriorArt.BoundaryMerge.runs_iff
  [``PriorArt.BoundaryMerge.lift,
   ``PriorArt.BoundaryMerge.first,
   ``PriorArt.BoundaryMerge.countdown,
   ``PriorArt.Common.run_append])
run_cmd (checkDependencies ``PriorArt.BoundaryMerge.positive_iff
  [``PriorArt.BoundaryMerge.runs_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryMerge.agrees_iff
  [``PriorArt.BoundaryMerge.observed_eq,
   ``PriorArt.BoundaryMerge.positive_iff,
   ``PriorArt.OperationalQuotient.wrapped_quotient_iff,
   ``PriorArt.OperationalQuotient.strict_legal_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryMerge.alternator
  [``PriorArt.BoundaryMerge.binary,
   ``PriorArt.BoundaryMerge.agrees_iff,
   ``PriorArt.BoundaryAlternator.quotient_iff_not_halts])
run_cmd (checkDependencies ``PriorArt.BoundaryPolicy.bounded_visits
  [``PriorArt.BoundaryPolicy.complete_reset,
   ``PriorArt.ResetTable.network_reset_in_two])
run_cmd (checkDependencies ``PriorArt.BoundaryPolicy.quotient_iff
  [``PriorArt.BoundaryPolicy.safety_iff,
   ``PriorArt.ResetTable.safe_of_invariant,
   ``PriorArt.ResetTable.safe_stop,
   ``PriorArt.ResetTable.safe_quotient_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryPolicy.unsafe_iff
  [``PriorArt.BoundaryPolicy.quotient_iff])
run_cmd (checkDependencies ``PriorArt.BoundaryPolicy.basis_iff
  [``PriorArt.BoundaryPolicy.trial,
   ``PriorArt.ResetTable.safe_of_invariant,
   ``PriorArt.ResetTable.safe_stop,
   ``PriorArt.ResetTable.safe_quotient_iff])
run_cmd (checkDependencies ``PriorArt.BoundarySpectrum.bounded_visits
  [``PriorArt.BoundarySpectrum.complete_reset,
   ``PriorArt.ResetTable.network_reset_in_two])
run_cmd (checkDependencies ``PriorArt.BoundarySpectrum.representation
  [``PriorArt.BoundarySpectrum.quotient_iff,
   ``PriorArt.BoundarySpectrum.obstruction_iff_target,
   ``PriorArt.BoundarySpectrum.pairEnum_outside,
   ``PriorArt.ResetTable.safe_quotient_iff])
run_cmd (checkDependencies ``PriorArt.BoundarySpectrum.exact_representation
  [``PriorArt.BoundarySpectrum.extract,
   ``PriorArt.BoundarySpectrum.construct_correct,
   ``PriorArt.BoundarySpectrum.singleton_test,
   ``PriorArt.BoundarySpectrum.enumerated_basis,
   ``PriorArt.BoundarySpectrum.safety_iff,
   ``PriorArt.BoundarySpectrum.obstruction_iff_target])
run_cmd (checkDependencies ``PriorArt.BoundarySpectrum.family
  [``PriorArt.BoundarySpectrum.construct_correct])
run_cmd (checkDependencies ``PriorArt.BoundarySpectrum.singleton_test
  [``PriorArt.BoundarySpectrum.hasCross_iff,
   ``PriorArt.ResetTable.safe_of_invariant,
   ``PriorArt.ResetTable.safe_stop])
run_cmd (checkDependencies ``PriorArt.BoundarySpectrum.enumerated_basis
  [``PriorArt.BoundarySpectrum.clear_iff,
   ``PriorArt.BoundarySpectrum.trial])
run_cmd (checkDependencies ``PriorArt.BoundarySpectrum.a_square
  [``PriorArt.BoundarySpectrum.a])
run_cmd (checkDependencies ``PriorArt.BoundarySpectrum.b_square
  [``PriorArt.BoundarySpectrum.b])
run_cmd (checkDependencies ``PriorArt.BoundarySpectrum.ab_iterate
  [``PriorArt.BoundarySpectrum.ab,
   ``PriorArt.BoundarySpectrum.a,
   ``PriorArt.BoundarySpectrum.b,
   ``PriorArt.Common.run])
run_cmd (checkDependencies ``PriorArt.BoundarySpectrum.selfReturn_square
  [``PriorArt.BoundarySpectrum.selfReturn])
end PriorArtIntegrity
