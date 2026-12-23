import Interop
import BickfordObservable
import PittObservable

namespace PriorArt.InteropExamples

/-- The Pitt instance uses existing canonical checkpoint state and
    native first exits, so it exports the exact encoder interface. -/
def pitt (m : Pitt.Machine) (rows cells : Nat) :
    ComputationalMachine.Simulation
      (Interop.machine (PittRefinement.advance (Pitt.compileTable m rows) rows cells))
      (Interop.machine (PittObservable.source m rows cells)) :=
  Interop.toSimulation (PittObservable.refinement m rows cells)
    PittObservable.checkpoint (by intro a; rfl) (by intro _ _ rel; exact rel)

namespace Bickford
open BickfordRefinement BickfordSchema

/-- Decode the present board, not the source's configuration. Reject
    missing rings before using the extracted bits. -/
def decode : BoardPhase n width → Option (Tape n width)
  | .active _ _ _ => none
  | .ready b =>
    if (List.finRange width).all (fun i => (readCell b i).isSome) then
      some ⟨b.control, fun i => (readCell b i).getD false⟩
    else none

theorem decode_related (positive : 0 < n) (a : Tape n width) (s : BoardPhase n width)
    (r : boardRelated a s) : decode s = some a := by
  obtain ⟨b,rfl,rel⟩ := r
  have all : (List.finRange width).all (fun i => (readCell b i).isSome) = true := by
    apply List.all_eq_true.mpr
    intro i _
    simp [readCell_correct positive a b rel i]
  simp only [decode,all,if_true]
  congr 1
  cases a with
  | mk ctl tape =>
    cases b with
    | mk ctrl rings =>
      have same : ctl = ctrl := rel.1
      subst ctrl
      congr 1
      funext i
      rw [show readCell ⟨ctl,rings⟩ i = some (tape i) from readCell_correct positive ⟨ctl,tape⟩ ⟨ctl,rings⟩ rel i]
      rfl

def exported (table : Fin n → Bool → Rule n) (positive : 0 < n) :
    ComputationalMachine.SimulationEncoding
      (Interop.machine (boardAdvance (width := width) table))
      (Interop.machine (tapeStep (width := width) table)) :=
  Interop.toSimulationEncoding (BickfordObservable.refinement table positive)
    (fun a => .ready (compile a)) decode
    (fun a => ⟨_,rfl,compile_related a⟩) (decode_related positive)

#print axioms decode_related
#print axioms exported
end Bickford

#print axioms pitt
end PriorArt.InteropExamples
