import Neighbor
import Check

/-!
# A one-shot return marker in ten primitive switches

The two copies of the marker occupy sites 0 and 1. Each needs one
switch input and three independent blind paths. A physical line already
supplies the first blind path. Each of two successive duplications adds
one path and costs one pair of synchronized auxiliary switches.

The ten-site prefix uses the same 2048-leaf representation and external
port convention as the larger cell. All padding is inert on the five
certified transactions.
-/

namespace Direct

private def filled (x : α) : Nat → Tree α
  | 0 => .leaf x
  | n+1 => let t := filled x n; .node t t

/-- Extend a sixteen-leaf prefix by full, shared right subtrees. -/
private def extend16 (headTree : Tree α) (x : α) : Nat → Tree α
  | 0 => headTree
  | n+1 => .node (extend16 headTree x n) (filled x (4+n))

private def pair (a b : α) : Tree α := .node (.leaf a) (.leaf b)

private def ten (a b c d e f g h i j pad : α) : Tree α :=
  extend16
    (.node (.node (.node (pair a b) (pair c d)) (.node (pair e f) (pair g h)))
           (.node (.node (pair i j) (filled pad 1)) (filled pad 2))) pad 7

/-- The two marker bits agree and all four auxiliary pairs start at one. -/
def flag (b : Bool) : FixedNeighbor.Bank :=
  ten b b true true true true true true true true false

/-- Triples list the two switch outlets in old-bit order, then the blind outlet.
For the first marker, the auxiliary pairs are (2,3) and (4,5). Its blind
entries are 1 to set, 9 to undo a miss, and 5 to clear on the other
query's hit. For the second marker the pairs are (6,7) and (8,9), and
the corresponding entries are 3, 17 and 13. -/
def flagGraph : FixedNeighbor.LocalGraph :=
  ten
    (9, 13, 7)      (17, 5, 15)
    (3336, 5, 6)    (11, 1, 4)
    (3333, 9, 10)   (3, 1, 8)
    (3335, 13, 14)  (19, 3, 12)
    (3334, 17, 18)  (3332, 3, 16)
    (3332, 3332, 3332)

def setPort : Nat := 1

def askPort (j : Bool) : Nat := 2 * j.toNat

theorem setPort_lt : setPort < 3332 := by decide

theorem askPort_lt (j : Bool) : askPort j < 3332 := by cases j <;> decide

theorem flag_read (b : Bool) : (flag b).read 1024 0 = b := by rfl

set_option maxRecDepth 10000
set_option maxHeartbeats 0

/-- Set both markers and leave by SEND. -/
theorem set_ok : execute flagGraph 100 setPort (flag false) =
    some (3332, flag true) := by decide +kernel

/-- A miss undoes its own flip. A hit clears the other copy.
Both transactions restore every auxiliary site and retain the caller index. -/
theorem ask_ok (j b : Bool) : execute flagGraph 100 (askPort j) (flag b) =
    some ((if b then 3335 else 3333) + j.toNat, flag false) := by
  cases j <;> cases b <;> decide +kernel

/-- Every one of the next `k` inlets is at a site below 10 and the following
position is an external exit. The transition is the original primitive one. -/
def onTen : Nat → Nat → FixedNeighbor.Bank → Bool
  | 0, p, _ => decide (3332 ≤ p)
  | k+1, p, s =>
    let (q, t) := advance flagGraph p s
    decide (p < 20) && onTen k q t

theorem set_trace : onTen 18 setPort (flag false) = true := by decide +kernel

theorem ask_trace (j b : Bool) :
    onTen (if b then 6 else 10) (askPort j) (flag b) = true := by
  cases j <;> cases b <;> decide +kernel

#print axioms flag_read
#print axioms set_ok
#print axioms ask_ok
#print axioms set_trace
#print axioms ask_trace
end Direct
