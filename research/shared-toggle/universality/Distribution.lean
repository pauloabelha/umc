import BatchSize
import Relay

/-!
# One helper at a time

At each auxiliary lever, a left exit leads to the collecting barrel.
A right exit leads to the next lever. Both exits of the final, shared
lever lead to the barrel. Counting only the helpers sent to each stage
gives exactly the same state as following each marble all the way.
-/

namespace MarbleRelay

def distribute : List Bool → Bool → List Bool × Bool
  | [], b => ([], (lever b).2)
  | a :: bits, b =>
    let (arm, next) := lever a
    match arm with
    | .arm true =>
      let rest := distribute bits b
      (next :: rest.1, rest.2)
    | _ => (next :: bits, b)

def repeatHelpers : Nat → List Bool → Bool → List Bool × Bool
  | 0, bits, b => (bits,b)
  | m+1, bits, b =>
    let next := distribute bits b
    repeatHelpers m next.1 next.2

/-- Group the same visits by lever instead of by helper. Removing the
    first stage leaves exactly as many calls as it sent to the right. -/
private theorem first_stage (a : Bool) (bits : List Bool) (b : Bool) (m : Nat) :
    repeatHelpers m (a :: bits) b =
      let first := split m a
      let rest := repeatHelpers first.1 bits b
      (first.2 :: rest.1, rest.2) := by
  induction m generalizing a bits b with
  | zero => rfl
  | succ m ih =>
    cases a with
    | false => exact ih true bits b
    | true => exact ih false (distribute bits b).1 (distribute bits b).2

theorem distribute_many (bits : List Bool) (b : Bool) (m : Nat) :
    repeatHelpers m bits b =
      ((cascade bits m).2, (split (cascade bits m).1 b).2) := by
  induction bits generalizing m with
  | nil =>
    induction m generalizing b with
    | zero => rfl
    | succ m ih =>
      cases b with
      | false => exact ih true
      | true => exact ih false
  | cons a bits ih => simp only [first_stage, ih, cascade]

#print axioms distribute_many
end MarbleRelay
