import Std
namespace WireAudit
/-! Exact finite single-wire perturbation audit for the six-switch, four-exit
    board. State encodes physical poses, not the complementary engine bits. -/
structure State where
  pose : Nat
  port : Int
deriving DecidableEq, BEq, Repr
def wire : Array Int :=
  #[7,-2,2, -5,5,0, 9,-2,6, -5,11,4, -3,3,10, -4,11,8]
def step (w : Array Int) (s : State) : State :=
  if s.port < 0 then s else
    let p := s.port.toNat
    let i := p / 2
    let t := s.pose ^^^ (2^i)
    let o := if p%2 = 1 then 2 else (t/2^i)%2
    ⟨t,w[3*i+o]!⟩
def initialPose (n : Nat) : Nat :=
  3*(n%2) + 12*(n/2)
def start (inc : Bool) (n : Nat) : State :=
  ⟨initialPose n, if inc then 3 else 1⟩
def expected (inc : Bool) (n : Nat) : State :=
  if inc then ⟨initialPose ((n+1)%4), if n==3 then -3 else -2⟩
  else ⟨initialPose (n-1), if n==0 then -4 else -5⟩
/-- Failure certificate: either an incorrect terminal state, or a repeated
    nonterminal state in the literal deterministic traversal. Exhausted fuel
    does *not* count as failure evidence. -/
def fails (w : Array Int) (goal : State) : Nat → State → List State → Bool
  | 0, _, _ => false
  | k+1, s, seen =>
    if s.port < 0 then s != goal
    else if seen.contains s then true
    else fails w goal k (step w s) (s::seen)
def calls : List (Bool × Nat) :=
  [(true,0),(true,1),(true,2),(true,3),(false,0),(false,1),(false,2),(false,3)]
def destinations : List Int :=
  [-5,-4,-3,-2,0,1,2,3,4,5,6,7,8,9,10,11]
def invalid (w : Array Int) : Bool :=
  calls.any fun (inc,n) => fails w (expected inc n) 32 (start inc n) []
def alternativesFail (edge : Nat) : Bool :=
  destinations.all fun d => d == wire[edge]! || invalid (wire.set! edge d)
-- Each wire is checked independently, limiting kernel reduction.
theorem edge0 : alternativesFail 0 = true := by decide
theorem edge1 : alternativesFail 1 = true := by decide
theorem edge2 : alternativesFail 2 = true := by decide
theorem edge3 : alternativesFail 3 = true := by decide
theorem edge4 : alternativesFail 4 = true := by decide
theorem edge5 : alternativesFail 5 = true := by decide
theorem edge6 : alternativesFail 6 = true := by decide
theorem edge7 : alternativesFail 7 = true := by decide
theorem edge8 : alternativesFail 8 = true := by decide
theorem edge9 : alternativesFail 9 = true := by decide
theorem edge10 : alternativesFail 10 = true := by decide
theorem edge11 : alternativesFail 11 = true := by decide
theorem edge12 : alternativesFail 12 = true := by decide
theorem edge13 : alternativesFail 13 = true := by decide
theorem edge14 : alternativesFail 14 = true := by decide
theorem edge15 : alternativesFail 15 = true := by decide
theorem edge16 : alternativesFail 16 = true := by decide
theorem edge17 : alternativesFail 17 = true := by decide
theorem allEdges : (List.range 18).all alternativesFail = true := by
  have h : List.range 18 = [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17] := by decide
  rw [h]
  simp only [List.all_cons, List.all_nil, edge0,edge1,edge2,edge3,edge4,edge5,edge6,
    edge7,edge8,edge9,edge10,edge11,edge12,edge13,edge14,edge15,edge16,edge17,
    Bool.and_self]
end WireAudit
#print axioms WireAudit.allEdges
