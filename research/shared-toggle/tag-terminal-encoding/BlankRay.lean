import Std

namespace UMC.BlankRay

inductive Symbol where
  | zero | mark | other
deriving DecidableEq

abbrev Tape := Int → Symbol

def blankFrom (tape : Tape) (head : Int) : Prop :=
  ∀ i, head ≤ i → tape i = .zero

def markAt (tape : Tape) (head : Int) : Tape :=
  fun i => if i = head then .mark else tape i

/-- One concrete q2/zero transition leaves the whole next suffix blank. -/
theorem blankFrom_next {tape : Tape} {head : Int}
    (h : blankFrom tape head) : blankFrom (markAt tape head) (head + 1) := by
  intro i hi
  have ne : i ≠ head := by omega
  have le : head ≤ i := by omega
  simp [markAt, ne, h i le]

/-- Finite prefixes of the q2/zero transition yR2. -/
def visit : Nat → Tape → Int → Tape × Int
  | 0, tape, head => (tape, head)
  | n+1, tape, head => visit n (markAt tape head) (head+1)

/-- Every step on the branch remains admissible; every scanned cell is blank. -/
theorem visit_blank (n : Nat) (tape : Tape) (head : Int)
    (h : blankFrom tape head) : blankFrom (visit n tape head).1 (visit n tape head).2 := by
  induction n generalizing tape head with
  | zero => exact h
  | succ n ih => exact ih _ _ (blankFrom_next h)

#print axioms visit_blank

end UMC.BlankRay
