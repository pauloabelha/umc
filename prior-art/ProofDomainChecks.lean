import TypedElaborationExamples
import FlatImportFixture
import OneBarrelReceiptExamples
import FullImportCheck

/-! Named small tests exercise the actual acceptance predicates on both
sides. They do not prove that every arbitrary physical configuration is
admissible. -/
namespace PriorArt.ProofDomainChecks
open Certificate HierarchicalReceipt TypedElaboration FullImportCheck ScopedHierarchy
open TypedElaboration.Examples

theorem actual_hierarchy_admitted : checkBlueprint nestedFeedback nestedReceipt nestedStart nestedFinish=true := by decide

theorem premature_boundary_rejected :
    checkBlueprint nestedFeedback nestedReceipt nestedStart ⟨.exit 2,[1,1,0]⟩=false := by decide

theorem severed_wire_rejected :
    checkBlueprint severedCarry (rippleReceipt 1 0)
      (rippleStart 1 0) ⟨.exit 0,[0,1]⟩=false := by decide

theorem actual_small_cpu_admitted :
    FlatImport.validSL FlatImportFixture.smallCPU.circuit = true :=
  FlatImportFixture.smallCPU_admissible

/-- Raw decoding is total but its behavior on malformed codes is not
part of the checked interface. The admission predicate rejects the
otherwise aliased fault code before decoding. -/
theorem malformed_negative_rejected :
    rawPosition (-4)=Position.exit 1 ∧ rawValid 2 (-4)=false := by decide

theorem terminals_distinct :
    rawValid 2 (-2)=true ∧ rawValid 2 (-3)=true ∧
    rawPosition (-2)≠rawPosition (-3) := by decide

#print axioms actual_hierarchy_admitted
#print axioms premature_boundary_rejected
#print axioms severed_wire_rejected
#print axioms actual_small_cpu_admitted
#print axioms malformed_negative_rejected
#print axioms terminals_distinct
end PriorArt.ProofDomainChecks
