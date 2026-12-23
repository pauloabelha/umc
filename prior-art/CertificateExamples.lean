import Certificate

namespace PriorArt.Certificate.Examples
open Lean Common

def sl : Component :=
  ⟨2,3,2, [⟨0,0,0,1⟩, ⟨0,1,1,0⟩, ⟨1,0,2,1⟩, ⟨1,1,2,0⟩]⟩

/-- Both public entrances of the two-site switch-line construction.
    0/1 report old bit for caller A; 2/3 for caller B. -/
def umcPair : Circuit :=
  ⟨[⟨sl,[.exit 2,.exit 3,.inlet 1 0]⟩,
    ⟨sl,[.exit 0,.exit 1,.inlet 0 0]⟩],4⟩

def pairClaims : List Claim :=
  [⟨⟨.inlet 0 1,[0,0]⟩,⟨.exit 0,[1,1]⟩,2⟩,
   ⟨⟨.inlet 0 1,[1,1]⟩,⟨.exit 1,[0,0]⟩,2⟩,
   ⟨⟨.inlet 1 1,[0,0]⟩,⟨.exit 2,[1,1]⟩,2⟩,
   ⟨⟨.inlet 1 1,[1,1]⟩,⟨.exit 3,[0,0]⟩,2⟩]

def umc : Document := ⟨umcPair,pairClaims⟩

def double : Component :=
  ⟨2,4,2,[⟨0,0,0,1⟩,⟨0,1,1,0⟩,⟨1,0,2,1⟩,⟨1,1,3,0⟩]⟩

/-- Bickford double switch with merged outputs of second mouth. -/
def bickford : Document :=
  ⟨⟨[⟨double,[.exit 0,.exit 1,.exit 2,.exit 2]⟩],3⟩,
   [⟨⟨.inlet 0 0,[0]⟩,⟨.exit 0,[1]⟩,1⟩,
    ⟨⟨.inlet 0 0,[1]⟩,⟨.exit 1,[0]⟩,1⟩,
    ⟨⟨.inlet 0 1,[0]⟩,⟨.exit 2,[1]⟩,1⟩,
    ⟨⟨.inlet 0 1,[1]⟩,⟨.exit 2,[0]⟩,1⟩]⟩

/-- Three geared entrances in one chain, hence one shared state.
    The two restoration inputs have separate output routes. -/
def gear : Component :=
  ⟨3,6,2,[⟨0,0,0,1⟩,⟨0,1,1,0⟩,⟨1,0,2,1⟩,⟨1,1,3,0⟩,
          ⟨2,0,4,1⟩,⟨2,1,5,0⟩]⟩

def pitt : Document :=
  ⟨⟨[⟨gear,[.inlet 0 1,.inlet 0 2,.exit 0,.exit 0,.exit 1,.exit 1]⟩],2⟩,
   [⟨⟨.inlet 0 0,[0]⟩,⟨.exit 0,[0]⟩,2⟩,
    ⟨⟨.inlet 0 0,[1]⟩,⟨.exit 1,[1]⟩,2⟩]⟩

def ani : Document :=
  ⟨⟨[⟨sl,[.exit 0,.exit 1,.exit 2]⟩],3⟩,
   [⟨⟨.inlet 0 0,[0]⟩,⟨.exit 0,[1]⟩,1⟩,
    ⟨⟨.inlet 0 0,[1]⟩,⟨.exit 1,[0]⟩,1⟩,
    ⟨⟨.inlet 0 1,[0]⟩,⟨.exit 2,[1]⟩,1⟩,
    ⟨⟨.inlet 0 1,[1]⟩,⟨.exit 2,[0]⟩,1⟩]⟩

theorem umc_checked : checkDocument umc = true := by decide +kernel
theorem bickford_checked : checkDocument bickford = true := by decide +kernel
theorem pitt_checked : checkDocument pitt = true := by decide +kernel
theorem ani_checked : checkDocument ani = true := by decide +kernel

theorem umc_contract (cl : Claim) (h : cl ∈ umc.claims) :
    FirstExit (advance umc.circuit) (fun s => ready s = true)
      cl.initial cl.expected cl.steps := document_sound umc umc_checked cl h

/-- A cut in the feedback wire makes the claimed two-step trace false. -/
def cut : Document :=
  {umc with circuit := ⟨[⟨sl,[.exit 2,.exit 3,.exit 0]⟩,
                         ⟨sl,[.exit 0,.exit 1,.inlet 0 0]⟩],4⟩}

theorem cut_rejected : checkDocument cut = false := by decide +kernel
theorem wrong_result_rejected :
    check umcPair ⟨⟨.inlet 0 1,[0,0]⟩,⟨.exit 0,[1,0]⟩,2⟩ = false :=
  by decide +kernel

#print axioms umc_checked
#print axioms bickford_checked
#print axioms pitt_checked
#print axioms ani_checked
#print axioms umc_contract
#print axioms cut_rejected
#print axioms wrong_result_rejected
end PriorArt.Certificate.Examples
