import Ports

/-!
# The marble follows the lever

The physical observation is a *post*-flip side. The logical bit names
the exit of the next marble. They are opposite at rest. This translation
uses just the ordinary input and makes no assumption about a through line.
-/

namespace UMCFormal.Lever
open FixedNeighbor

inductive Side where
  | left | right
  deriving DecidableEq, Repr

def flip : Side → Side
  | .left => .right
  | .right => .left

/-- One drop. Both the departing marble and the lever end on the new side. -/
def drop (before : Side) : Side × Side :=
  (flip before, flip before)

/-- Which outlet will the next marble take? Left outlet = 0, right = 1. -/
def bit : Side → Bool
  | .left => true
  | .right => false

def outlet : Side → Exit
  | .left => .zero
  | .right => .one

/-- The existing switch convention needs no change to either wire. -/
theorem switch (before : Side) :
    (outlet (drop before).1, bit (drop before).2) = primitive .switch (bit before) := by
  cases before <;> rfl

/-- A visit to an ordinary inlet has exactly the graph's destination and
    storage update, with no claim about any other inlet. -/
theorem graph_step {C T : Type} [DecidableEq C] (w : Wire C T)
    (c : C) (p : Nat) (s : Store C) (before : Side)
    (ordinary : entryOfPort p = .switch)
    (stored : (s c).read 1024 (p / 2) = bit before) :
    step w (.inlet c p) s =
      let (side, after) := drop before
      some (w c (p / 2) (outletNumber (outlet side)),
            replace s c ((s c).put 1024 (p / 2) (bit after))) := by
  rw [step_primitive, ordinary]
  dsimp only
  rw [stored, ← switch before]

/-- A bank stores the low bit first. A left exit completes the call.
    A right exit sends the marble to the next gate or out as overflow. -/
def increment : List Side → List Side × Bool
  | [] => ([], true)
  | a :: rest =>
    let (side, after) := drop a
    match side with
    | .left => (after :: rest, false)
    | .right =>
      let (next, carry) := increment rest
      (after :: next, carry)

def value : List Side → Nat
  | [] => 0
  | a :: rest => (bit a).toNat + 2 * value rest

/-- A single marble adds one at every width, counting the final carry. -/
theorem increment_exact (bank : List Side) :
    (increment bank).1.length = bank.length ∧
    value (increment bank).1 + 2 ^ bank.length * (increment bank).2.toNat = value bank + 1 := by
  induction bank with
  | nil => decide
  | cons a rest ih =>
    cases a <;> simp [increment, drop, flip, value, bit, ih.1, Nat.pow_succ,
      Nat.mul_right_comm (2 ^ rest.length) 2] <;> omega

#print axioms switch
#print axioms graph_step
#print axioms increment_exact
end UMCFormal.Lever
