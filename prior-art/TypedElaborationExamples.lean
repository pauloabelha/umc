import TypedElaboration

namespace PriorArt.TypedElaboration.Examples
open Certificate HierarchicalReceipt ScopedHierarchy TypedElaboration

/-! Build the prior two-bit ripple from actual hierarchical port mappings,
rather than supply the flat circuit. All visits are checked against this
computed circuit, including the carry and overflow. -/
def rippleBlueprint : Blueprint 1 3 :=
  .join .leaf .leaf
    (fun _ => .inl 0)
    (fun p => if p.val = 1 then .inl (.inr 0)
      else .inr p)
    (fun p => .inr p)

example : flatten rippleBlueprint = ripple := by decide
example : leaves (hierarchy rippleBlueprint) = [0,1] := by decide
example : checkBlueprint rippleBlueprint (rippleReceipt 0 0)
    (rippleStart 0 0) ⟨.exit 0,[1,0]⟩ = true := by decide
example : checkBlueprint rippleBlueprint (rippleReceipt 1 0)
    (rippleStart 1 0) ⟨.exit 0,[0,1]⟩ = true := by decide
example : checkBlueprint rippleBlueprint (rippleReceipt 0 1)
    (rippleStart 0 1) ⟨.exit 0,[1,1]⟩ = true := by decide
example : checkBlueprint rippleBlueprint (rippleReceipt 1 1)
    (rippleStart 1 1) ⟨.exit 1,[0,0]⟩ = true := by decide

/-- Altering the declared wire must break the old traversal receipt. -/
def severedCarry : Blueprint 1 3 :=
  .join .leaf .leaf (fun _ => .inl 0)
    (fun p => .inr p) (fun p => .inr p)

example : flatten severedCarry = brokenRipple := by decide
example : checkBlueprint severedCarry (rippleReceipt 1 0)
    (rippleStart 1 0) ⟨.exit 0,[0,1]⟩ = false := by decide

/-! A nested right-hand pair exposes its input and returns its overflow
to the outer left-hand leaf on the blind line. The right pair's public
ports are genuinely resolved one hierarchical boundary at a time. -/
def nestedFeedback : Blueprint 1 3 :=
  .join .leaf rippleBlueprint
    (fun _ => .inl 0)
    (fun p => if p.val = 1 then .inl (.inr 0) else .inr p)
    (fun p => if p.val = 1 then .inl (.inl 1) else .inr p)

example : leaves (hierarchy nestedFeedback) = [0,1,2] := by decide
example : (flatten nestedFeedback).sites =
  [⟨sl,[.exit 0,.inlet 1 0,.exit 2]⟩,
   ⟨sl,[.exit 0,.inlet 2 0,.exit 2]⟩,
   ⟨sl,[.exit 0,.inlet 0 1,.exit 2]⟩] := by decide

def nestedReceipt : TreeReceipt := .call []
  (.seq (.call [false] (.leaf ⟨0,0,1,1,0,.inlet 1 0⟩))
    (.seq (.call [true] (.seq
      (.call [true,false] (.leaf ⟨1,0,1,1,0,.inlet 2 0⟩))
      (.call [true,true] (.leaf ⟨2,0,1,1,0,.inlet 0 1⟩))))
      (.call [false] (.leaf ⟨0,1,0,2,1,.exit 2⟩))))

def nestedStart : Config := ⟨.inlet 0 0,[1,1,1]⟩
def nestedFinish : Config := ⟨.exit 2,[1,0,0]⟩
example : checkBlueprint nestedFeedback nestedReceipt nestedStart nestedFinish = true := by decide
example : hierarchyReplay nestedFeedback (expand (eraseCalls nestedReceipt)) nestedStart =
  some nestedFinish := by decide

/-- The same leaf may be called twice; it is not duplicated in ownership. -/
example : checkBlueprint nestedFeedback
    (.call [] (.seq (.leaf ⟨0,0,1,1,0,.inlet 1 0⟩)
      (.leaf ⟨0,1,0,2,1,.exit 2⟩))) nestedStart nestedFinish = false := by decide

end PriorArt.TypedElaboration.Examples
