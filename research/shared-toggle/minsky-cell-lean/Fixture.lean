import Graph
set_option maxRecDepth 100000
set_option maxHeartbeats 0
-- Fixture copied independently from Minsky Table 14.8-1 (state-major).
-- Exits L1,L2,L3,L4,L7,R2,R5,R6,R7,halt; symbols 0,y,1,A.
def oracle : Array (Nat × Nat) := #[
  (0,0),(0,0),(1,2),(0,2),
  (5,1),(0,0),(5,3),(7,1),
  (9,0),(2,1),(2,3),(3,2),
  (6,1),(3,1),(4,2),(3,2),
  (2,1),(6,1),(6,3),(6,2),
  (2,3),(7,1),(7,3),(7,2),
  (7,1),(8,0),(8,2),(5,0)]
def initial : Array (Tree Bool) := #[s0,s1,s2,s3]
def checkArc (n : Nat) : Bool :=
  let q := n / 4
  let s := n % 4
  let (dest,new) := oracle[n]!
  match execute wires 1500 inlets[q]! initial[s]! with
  | none => false
  | some (p,out) => p == 3332+dest && out.bitEq initial[new]!

def allArcsOK : Bool := (List.range 28).all checkArc
