import BickfordExtension
import MemoryFamily

/-!
# Native Bickford tape in the common finite-memory family

The literal widening instance uses the actual primitive/wire executor.
The finite-prefix family below preserves the same fixed finite control
and explicitly finite nonblank input support.
-/
namespace PriorArt.BickfordMemoryFamily
open PriorArt.BickfordRefinement PriorArt.BickfordSchema PriorArt.BickfordExtension

def widening (table : Fin n → Bool → Rule n) :
    PriorArt.MemoryFamily.Widening (BoardPhase n) (fun _ => boardAdvance table) where
  embed := widenPhase
  survives := fun _ => phaseOrdinary
  commute := by
    intro small large le b next step survives
    exact widen_advance table le b next step survives

theorem literal_extension (table : Fin n → Bool → Rule n)
    {small large k : Nat} (le : small ≤ large) {a f : BoardPhase n small}
    (path : PriorArt.MemoryFamily.SurvivingRun (widening table) small k a f) :
    Common.run (boardAdvance table) k (widenPhase le a) =
      some (widenPhase le f) :=
  PriorArt.MemoryFamily.literal_extension (widening table) le path

/-- A source has fixed finite control, a natural head address and
an explicit finite upper bound on nonblank support. The bound is an
ordinary invariant updated locally, not a precomputed future extent. -/
structure Source (n : Nat) where
  state : Fin n
  head : Nat
  tape : Nat → Bool
  supportWidth : Nat
  support : ∀ j, supportWidth ≤ j → tape j = false

def need (a : Source n) : Nat := max (a.head+1) a.supportWidth

def configuration (a : Source n) : Pitt.Configuration :=
  ⟨a.state.val,a.head,a.tape⟩

def moveWrite (a : Source n) (state : Fin n) (head : Nat) (b : Bool) : Source n where
  state := state
  head := head
  tape := Pitt.sourceTapeWrite a.tape a.head b
  supportWidth := max a.supportWidth (a.head+1)
  support := by
    intro j outside
    have ne : j ≠ a.head := by omega
    exact (by simpa [Pitt.sourceTapeWrite,ne] using a.support j (by omega))

/-- Ordinary one-sided source transitions. An absent movement (halt or
left boundary) yields no further ordinary prefix; their distinct
observations are handled by the native observable refinement. -/
def source (table : Fin n → Bool → Rule n) (a : Source n) : Option (Source n) :=
  let rule := table a.state (a.tape a.head)
  match rule.next with
  | .halt => none
  | .left q =>
    match a.head with
    | 0 => none
    | k+1 => some (moveWrite a q k rule.write)
  | .right q => some (moveWrite a q (a.head+1) rule.write)

theorem configuration_step (table : Fin n → Bool → Rule n) (a : Source n) :
    (source table a).map configuration =
      Pitt.sourceStep (CompareSources.toPittTable table) (configuration a) := by
  rcases h : table a.state (a.tape a.head) with ⟨written,out⟩
  cases out with
  | halt =>
    simp [source,configuration,Pitt.sourceStep,CompareSources.toPittTable,a.state.isLt,h]
  | left q =>
    cases head : a.head with
    | zero =>
      rw [head] at h
      simp [source,configuration,Pitt.sourceStep,CompareSources.toPittTable,
        a.state.isLt,h,head,Pitt.neighbor]
    | succ k =>
      rw [head] at h
      simp [source,configuration,Pitt.sourceStep,CompareSources.toPittTable,
        a.state.isLt,h,head,Pitt.neighbor,moveWrite]
  | right q =>
    simp [source,configuration,Pitt.sourceStep,CompareSources.toPittTable,
      a.state.isLt,h,Pitt.neighbor,moveWrite]

theorem head_fits (a : Source n) (fit : need a ≤ width) :
    a.head < width := by unfold need at fit; omega

def cropped (a : Source n) (fit : need a ≤ width) : Tape n width :=
  crop (configuration a) a.state.isLt (head_fits a fit)

theorem crop_step_of_pitt (table : Fin n → Bool → Rule n)
    (c f : Pitt.Configuration)
    (qfit : c.state < n) (hfit : c.head < width)
    (qfit' : f.state < n) (hfit' : f.head < width)
    (step : Pitt.sourceStep (CompareSources.toPittTable table) c = some f) :
    tapeStep table (crop c qfit hfit) = some (crop f qfit' hfit') := by
  cases he : CompareSources.toPittTable table c.state (c.tape c.head) with
  | none => simp [Pitt.sourceStep,he] at step
  | some act =>
    cases hm : Pitt.neighbor c.head act.direction with
    | none => simp [Pitt.sourceStep,he,hm] at step
    | some dest =>
      have same : (⟨act.next,dest,Pitt.sourceTapeWrite c.tape c.head act.symbol⟩ :
          Pitt.Configuration) = f := Option.some.inj (by simpa [Pitt.sourceStep,he,hm] using step)
      subst f
      exact crop_step table c act dest qfit hfit qfit' hfit' he hm

theorem cropped_step (table : Fin n → Bool → Rule n) (a a' : Source n)
    (fit : need a ≤ width) (fit' : need a' ≤ width)
    (h : source table a = some a') :
    tapeStep table (cropped a fit) = some (cropped a' fit') := by
  have path := configuration_step table a
  rw [h] at path
  exact crop_step_of_pitt table (configuration a) (configuration a')
    a.state.isLt (head_fits a fit) a'.state.isLt (head_fits a' fit') path.symm

/-- The explicit source extent suffices to zero-extend the cropped
initial or final tape without losing any information. -/
theorem crop_view_supported (a : Source n) (fit : need a ≤ width) :
    CompareSources.view (cropped a fit) = some (configuration a) := by
  apply crop_view
  intro j outside
  exact a.support j (by unfold need at fit; omega)

def familyRelated (width : Nat) (a : Source n) (b : BoardPhase n width) : Prop :=
  ∃ fits : need a ≤ width, boardRelated (cropped a fits) b

def load (width : Nat) (a : Source n) : Option (BoardPhase n width) :=
  if fits : need a ≤ width then some (.ready (compile (cropped a fits))) else none

/-- The family proof uses only native local first-exit proofs, not the
previous whole-run every_finite_shared theorem. The common family
theorem is responsible for composing those local proofs and choosing
a sufficient extent for each finite prefix. -/
def family (table : Fin n → Bool → Rule n) :
    PriorArt.MemoryFamily.Family (Source n) (BoardPhase n) where
  source := source table
  need := need
  target := fun _ => boardAdvance table
  ready := fun _ => boardReady
  related := familyRelated
  load := load
  bound := fun _ => 2*tau n+4
  init_correct := by
    intro width a fit
    refine ⟨.ready (compile (cropped a fit)),?_,?_,?_⟩
    · simp [load,fit]
    · exact fit
    · exact ⟨_,rfl,compile_related _⟩
  local_step := by
    intro width a a' b edge fit fit' rel
    obtain ⟨fit₀,rel₀⟩ := rel
    have step := cropped_step table a a' fit fit' edge
    obtain ⟨k,b',bound,first,related'⟩ :=
      (board_simulation (width := width) table).localStep
        (cropped a fit) (cropped a' fit') b step rel₀
    exact ⟨k,b',bound,first,⟨fit',related'⟩⟩

/-- Every sufficiently wide finite realization implements every given
ordinary source prefix. All finite source extents arise from the source
state's own head/support, not an externally supplied path oracle. -/
theorem every_finite_prefix (table : Fin n → Bool → Rule n)
    (k : Nat) (a f : Source n) (path : Common.run (source table) k a = some f) :
    ∃ minimum, ∀ width, minimum ≤ width →
      ∃ b b' visits, load width a = some b ∧
        k ≤ visits ∧ visits ≤ (2*tau n+4)*k ∧
        Common.run (boardAdvance (width := width) table) visits b = some b' ∧
        familyRelated width f b' :=
  PriorArt.MemoryFamily.every_finite_prefix (family table) k a f path

#print axioms widening
#print axioms literal_extension
#print axioms configuration_step
#print axioms cropped_step
#print axioms crop_view_supported
#print axioms family
#print axioms every_finite_prefix
end PriorArt.BickfordMemoryFamily
