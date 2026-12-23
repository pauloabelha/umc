import CertificateImport
import CertificateExamples

namespace PriorArt.Certificate.External
open Common

def umc : Document := certificate_file% "certificates/umc.json"
def bickford : Document := certificate_file% "certificates/bickford.json"
def pitt : Document := certificate_file% "certificates/pitt.json"
def ani : Document := certificate_file% "certificates/ani.json"
def cut : Document := certificate_file% "certificates/cut.json"

theorem umc_accepted : checkDocument umc = true := by decide +kernel
theorem bickford_accepted : checkDocument bickford = true := by decide +kernel
theorem pitt_accepted : checkDocument pitt = true := by decide +kernel
theorem ani_accepted : checkDocument ani = true := by decide +kernel
theorem cut_rejected : checkDocument cut = false := by decide +kernel

/-- The imported file really contains the intended four-claim UMC
    description, not merely any circuit that the checker accepts. -/
theorem umc_matches : umc = Examples.umc := rfl
theorem bickford_matches : bickford = Examples.bickford := rfl
theorem pitt_matches : pitt = Examples.pitt := rfl
theorem ani_matches : ani = Examples.ani := rfl

theorem umc_certificate (cl : Claim) (h : cl ∈ umc.claims) :
    FirstExit (advance umc.circuit) (fun s => ready s = true)
      cl.initial cl.expected cl.steps := document_sound umc umc_accepted cl h

#print axioms umc_accepted
#print axioms bickford_accepted
#print axioms pitt_accepted
#print axioms ani_accepted
#print axioms cut_rejected
#print axioms umc_matches
#print axioms bickford_matches
#print axioms pitt_matches
#print axioms ani_matches
#print axioms umc_certificate
end PriorArt.Certificate.External
