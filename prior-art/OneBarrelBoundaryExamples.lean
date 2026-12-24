import OneBarrelBoundaryAdapter
import OneBarrelReceiptExamples

namespace PriorArt.OneBarrelReceiptAdapter.Examples
open Certificate HierarchicalReceipt ScopedHierarchy TypedElaboration
open TypedElaboration.Examples

/-! The first three events return to another inlet of the original leaf.
This is an instruction boundary inside the root (and the initial position
was a valid boundary too). The fourth event is legal for the network but
must not be included in this instruction receipt. -/
def pcBoundary (s : Config) : Bool :=
  match s.pos with
  | .inlet i _ => i == 0
  | .exit _ => true

def pcReceipt : TreeReceipt :=
  .seq (.call [false] (.leaf ⟨0,0,1,1,0,.inlet 1 0⟩))
    (.call [true] (.seq
      (.call [true,false] (.leaf ⟨1,0,1,1,0,.inlet 2 0⟩))
      (.call [true,true] (.leaf ⟨2,0,1,1,0,.inlet 0 1⟩))))

def pcFinish : Config := ⟨.inlet 0 1,[0,0,0]⟩

example : pcBoundary nestedStart = true := by decide
example : checkNextBlueprint nestedFeedback pcBoundary pcReceipt nestedStart pcFinish = true := by decide
example : checkNextBlueprint nestedFeedback pcBoundary nestedReceipt nestedStart nestedFinish = false := by decide
example : nextBoundaryReplay (flatten nestedFeedback) pcBoundary [] nestedStart = none := by decide
example : nextBoundaryReplay (flatten nestedFeedback) pcBoundary
    [⟨0,0,1,1,0,.inlet 1 0⟩,⟨2,0,1,1,0,.inlet 0 1⟩]
    nestedStart = none := by decide

example (d : Nat → Schedule) :
    ∃ y count, Metered (flatten nestedFeedback) (expand (eraseCalls pcReceipt))
      d nonWaiting y count ∧ FullMatches (flatten nestedFeedback) pcFinish y ∧
      ((List.range 3).map count).sum + ((List.range 3).map (fun i => debt (y.stages i 0))).sum = 10 := by
  obtain ⟨_,_,_,y,count,h,matchy,_,total⟩ :=
    next_blueprint_metered (b := nestedFeedback) (boundary := pcBoundary) (r := pcReceipt)
      (s := nestedStart) (f := pcFinish) (by decide) nonWaiting_match d
  exact ⟨y,count,h,matchy,total⟩
end PriorArt.OneBarrelReceiptAdapter.Examples
