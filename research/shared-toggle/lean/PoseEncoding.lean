import UMCFormal
import Relay

/-!
The canonical pose b records the lowered arm, false = left, true = right.
The existing compiler digit q is its complement. Exit names are not
permuted: zero is physically left, one is physically right.
This module reuses the original definitions and proves their commuting laws.
-/
namespace UMC.Pose
open UMCFormal MarbleRelay

def digit (b : Bool) : Bool := !b
def pose (q : Bool) : Bool := !q

@[simp] theorem digit_pose (q : Bool) : digit (pose q) = q := by
  cases q <;> rfl
@[simp] theorem pose_digit (b : Bool) : pose (digit b) = b := by
  cases b <;> rfl

/-- The actual physical semantics already present in Relay.lean. -/
theorem output_is_new_pose (b : Bool) :
    MarbleRelay.flip b = (.arm (!b), !b) := rfl

/-- Decode the legacy lever step after using the same physical output port. -/
theorem lever_commutes (b : Bool) :
    (let (out, q') := MarbleRelay.lever (digit b)
     (out, pose q')) = MarbleRelay.flip b := by
  cases b <;> rfl

def numberedExit : Bool → UMCFormal.Exit
  | false => .zero
  | true => .one

/-- A pose-coordinate form of the full two-entrance ideal primitive.
The line entry has a common output, so output = pose applies only to S. -/
def step (e : Entry) (b : Bool) : UMCFormal.Exit × Bool :=
  match e with
  | .switch => (numberedExit (!b), !b)
  | .line => (.line, !b)

theorem primitive_commutes (e : Entry) (b : Bool) :
    (let (out, q') := UMCFormal.primitive e (digit b)
     (out, pose q')) = step e b := by
  cases e <;> cases b <;> rfl

/-- One physical transition preserves the old compiler digit interpretation. -/
theorem step_digit (e : Entry) (b : Bool) :
    UMCFormal.primitive e (digit b) =
      ((step e b).1, digit (step e b).2) := by
  cases e <;> cases b <;> rfl

/-- A sequence of shared callers in pose coordinates, with the same exit labels. -/
def sharedCalls : List Caller → Bool → List (Caller × UMCFormal.Exit) × Bool
  | [], b => ([], b)
  | c :: cs, b =>
    let (out, last) := sharedCalls cs (!b)
    ((c, numberedExit (!b)) :: out, last)

theorem sharedCalls_commute (cs : List Caller) (b : Bool) :
    UMCFormal.ideal cs (digit b) =
      ((sharedCalls cs b).1, digit (sharedCalls cs b).2) := by
  induction cs generalizing b with
  | nil => rfl
  | cons c cs ih =>
    cases b
    · have h := ih true
      simp [digit] at h
      simp [UMCFormal.ideal, sharedCalls, digit, UMCFormal.oldBitExit, numberedExit, h]
    · have h := ih false
      simp [digit] at h
      simp [UMCFormal.ideal, sharedCalls, digit, UMCFormal.oldBitExit, numberedExit, h]

/-- Arbitrary caller order, actual original two-component tick network.
No rewiring, relabeling, or assumed correctness of a reimplemented network. -/
theorem actual_shared_calls (cs : List Caller) (b : Bool) :
    UMCFormal.calls cs (UMCFormal.coherent (digit b)) =
      some ((sharedCalls cs b).1,
            UMCFormal.coherent (digit (sharedCalls cs b).2)) := by
  rw [UMCFormal.calls_refine_ideal, sharedCalls_commute]

#print axioms output_is_new_pose
#print axioms lever_commutes
#print axioms primitive_commutes
#print axioms step_digit
#print axioms sharedCalls_commute
#print axioms actual_shared_calls
end UMC.Pose
