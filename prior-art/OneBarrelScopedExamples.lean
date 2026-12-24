import OneBarrelScopedAdapter
import OneBarrelReceiptExamples

namespace PriorArt.OneBarrelReceiptAdapter.Examples
open Certificate ScopedHierarchy HierarchicalReceipt TypedElaboration
open TypedElaboration.Examples

def firstLeaf : TreeReceipt := .leaf ⟨0,0,1,1,0,.inlet 1 0⟩
def nextInstruction : Config := ⟨.inlet 1 0,[0,1,1]⟩

example : checkTree (flatten nestedFeedback) (hierarchy nestedFeedback)
    (.call [false] firstLeaf) nestedStart = some nextInstruction := by decide

example (d : Nat → Schedule) :
    ∃ y count, Metered (flatten nestedFeedback) (expand (eraseCalls firstLeaf))
      d nonWaiting y count ∧ FullMatches (flatten nestedFeedback) nextInstruction y ∧
      ((List.range 3).map count).sum + ((List.range 3).map (fun i => debt (y.stages i 0))).sum = 6 := by
  obtain ⟨_,_,y,count,h,matchy,_,total⟩ :=
    blueprint_scoped_metered (b := nestedFeedback) (p := [false]) (r := firstLeaf)
      (s := nestedStart) (f := nextInstruction) (by decide) nonWaiting_match d
  exact ⟨y,count,h,matchy,total⟩
end PriorArt.OneBarrelReceiptAdapter.Examples
