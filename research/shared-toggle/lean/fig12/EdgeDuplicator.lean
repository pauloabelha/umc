import Std
namespace UMCFormal.EdgeDuplicator

inductive Entry where | a | b
  deriving DecidableEq, Repr
inductive Node where | payload | upper | lower | exit (i : Entry)
  deriving DecidableEq, Repr
inductive Cut where | intact | upperToLower | lowerToPayload
  deriving DecidableEq

structure State (X : Type) where
  payload : X
  solid : Bool

def start : Entry → Node
  | .a => .payload
  | .b => .lower

/-- Branchless Fig. 12 wiring. Upper and lower share the auxiliary bit.
Payload is a placeholder one-output tunnel; its local transition is supplied. -/
def tick (f : X → X) (cut : Cut) : Node × State X → Option (Node × State X)
  | (.payload, s) => some (.upper, { s with payload := f s.payload })
  | (.upper, s) =>
    if s.solid then
      if cut = .upperToLower then none else some (.lower, { s with solid := false })
    else some (.exit .b, { s with solid := true })
  | (.lower, s) =>
    if s.solid then
      if cut = .lowerToPayload then none else some (.payload, { s with solid := false })
    else some (.exit .a, { s with solid := true })
  | (.exit _, _) => none

/-- Advance only through local transitions and fixed wires. -/
def run (f : X → X) (cut : Cut) : Nat → Node × State X → Option (Node × State X)
  | 0, s => some s
  | n + 1, s => (tick f cut s).bind (run f cut n)

theorem route (f : X → X) (x : X) (i : Entry) :
  run f .intact 3 (start i, ⟨x, true⟩) = some (.exit i, ⟨f x, true⟩) := by
  cases i <;> rfl

theorem firstIntermediates (f : X → X) (x : X) :
    run f .intact 1 (start .a, ⟨x,true⟩) = some (.upper, ⟨f x,true⟩) ∧
    run f .intact 2 (start .a, ⟨x,true⟩) = some (.lower, ⟨f x,false⟩) ∧
    run f .intact 1 (start .b, ⟨x,true⟩) = some (.payload, ⟨x,false⟩) ∧
    run f .intact 2 (start .b, ⟨x,true⟩) = some (.upper, ⟨f x,false⟩) := by
  repeat' constructor

theorem upperCut (f : X → X) (x : X) :
    run f .upperToLower 3 (start .a, ⟨x,true⟩) = none ∧
    run f .upperToLower 3 (start .b, ⟨x,true⟩) = some (.exit .b, ⟨f x,true⟩) := by
  constructor <;> rfl

theorem lowerCut (f : X → X) (x : X) :
    run f .lowerToPayload 3 (start .b, ⟨x,true⟩) = none ∧
    run f .lowerToPayload 3 (start .a, ⟨x,true⟩) = some (.exit .a, ⟨f x,true⟩) := by
  constructor <;> rfl

/-- A wrongly initialized auxiliary exchanges the two callers. -/
theorem wrongInit (f : X → X) (x : X) :
    run f .intact 2 (start .a, ⟨x,false⟩) = some (.exit .b, ⟨f x,true⟩) := by
  rfl

#print axioms route
#print axioms firstIntermediates
#print axioms upperCut
#print axioms lowerCut
#print axioms wrongInit
end UMCFormal.EdgeDuplicator
