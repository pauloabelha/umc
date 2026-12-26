import FlatImport
import CertificateImport
import TypedElaborationExamples

/-! Concrete build fixture exported by the existing bit CPU generator.
The parser creates ordinary Lean data. Kernel reduction checks every
site and wire; the parametric importer theorem then gives exact equality
of the synthesized hierarchy's flattened table with that concrete data.
Rebuild this module whenever the JSON fixture changes. -/
namespace PriorArt.FlatImportFixture
open Certificate TypedElaboration FlatImport ScopedHierarchy

set_option maxRecDepth 10000
set_option maxHeartbeats 1000000
def smallCPU : Document := certificate_file% "certificates/gate0-cpu136.json"
theorem smallCPU_size : smallCPU.circuit.sites.length = 136 := by decide +kernel
theorem smallCPU_admissible : validSL smallCPU.circuit = true := by decide +kernel
def smallBlueprint := importValid smallCPU.circuit (by rw [smallCPU_size]; decide) smallCPU_admissible

theorem smallCPU_roundTrip : flatten smallBlueprint = smallCPU.circuit :=
  flatten_import smallCPU.circuit _ smallCPU_admissible

open TypedElaboration.Examples
example : validSL ripple = true := by decide
example : validSL ⟨[⟨sl,[.inlet 0 2,.exit 0,.exit 0]⟩],1⟩ = false := by decide
example : validSL ⟨[⟨sl,[.inlet 1 0,.exit 0,.exit 0]⟩],1⟩ = false := by decide
example : validSL ⟨[⟨sl,[.exit 1,.exit 0,.exit 0]⟩],1⟩ = false := by decide
example : validSL ⟨[⟨sl,[.exit 0,.exit 0]⟩],1⟩ = false := by decide
example : validSL ⟨[⟨{sl with stateCount := 3},[.exit 0,.exit 0,.exit 0]⟩],1⟩ = false := by decide

#print axioms smallCPU_size
#print axioms smallCPU_admissible
#print axioms smallCPU_roundTrip
end PriorArt.FlatImportFixture
