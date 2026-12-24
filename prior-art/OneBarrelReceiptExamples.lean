import OneBarrelReceiptAdapter
import TypedElaborationExamples

namespace PriorArt.OneBarrelReceiptAdapter.Examples
open Certificate ScopedHierarchy HierarchicalReceipt TypedElaboration
open TypedElaboration.Examples
open FixedNeighbor

/-! Test the actual native evaluator and compare its finite observation.
The run is not supplied with expected events, output or final state. -/
def observe (c : Circuit) (x : Native) : Pos Nat (Option Nat) × List Nat :=
  (x.pos, (List.range c.sites.length).map fun i => (x.bits i).read 1024 0 |>.toNat)

def schedule (seed : Nat) (k : Nat) : Schedule :=
  ⟨fun j => ((seed + 3*k + j) % 5 < 2), fun i j => (seed + i + j + k) % 4⟩

def runExample (seed : Nat) : Option (Pos Nat (Option Nat) × List Nat) :=
  let c := flatten nestedFeedback
  let n := (expand (eraseCalls nestedReceipt)).length
  (MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) (schedule seed) n
    (prepare nestedStart)).map (observe c)

example : (List.range 16).all (fun seed => decide (runExample seed =
    some (.terminal (some 2), [1,0,0]))) = true := by decide

/-! A repeated visit to the same leaf is the fourth event, not a fifth
room. Arbitrary initial resident helper stage is retained between calls. -/
def nonWaiting : Native :=
  { prepare nestedStart with stages := fun i _ => if i = 0 then .sorting else .resetting }

theorem nonWaiting_match : FullMatches (flatten nestedFeedback) nestedStart nonWaiting :=
  initialCheck_sound (c := flatten nestedFeedback) (s := nestedStart) (by decide)

example (d : Nat → Schedule) :
    ∃ y count, Metered (flatten nestedFeedback) (expand (eraseCalls nestedReceipt)) d nonWaiting y count ∧
      FullMatches (flatten nestedFeedback) nestedFinish y ∧
      ((List.range 3).map count).sum + ((List.range 3).map (fun i => debt (y.stages i 0))).sum = 22 := by
  obtain ⟨_,_,y,count,m,full,_,_,h⟩ :=
    blueprint_metered (b := nestedFeedback) (r := nestedReceipt) (s := nestedStart)
      (f := nestedFinish) (by decide) nonWaiting_match d
  exact ⟨y,count,m,full,h⟩

/-! Negative case: disabling the carry changes the native destination
reached by the actual first crossing. No observer repairs the wire. -/
example : (MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair
    (wire (flatten severedCarry)) (schedule 3) 1
    (prepare (rippleStart 1 0))).map (observe (flatten severedCarry)) =
    some (.terminal (some 1), [0,0]) := by decide

end PriorArt.OneBarrelReceiptAdapter.Examples
