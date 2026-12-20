import Std
namespace MinskyParity
inductive S where | A | a | B | b | C | c | S | s
deriving DecidableEq
open S

/-- The first-pass fragment of the actual source production table. -/
def production : S → Option (List S)
  | A => some [C,c]
  | a => some [c,c,c,c]
  | B => some [S.S]
  | b => some [s]
  | _ => none

def step : List S → Option (List S)
  | x :: _ :: rest => (production x).map (rest ++ ·)
  | _ => none

/-- Every non-final queue on this trace has two symbols to delete. -/
inductive SafeRun : Nat → List S → List S → Prop
  | nil (q) : SafeRun 0 q q
  | cons {n q r t} : 2 ≤ q.length → step q = some r → SafeRun n r t →
      SafeRun (n+1) q t

def pairs (x : S) : Nat → List S
  | 0 => []
  | n+1 => x :: x :: pairs x n

theorem sweep (x : S) (p : List S) (hp : production x = some p)
    (n : Nat) (suffix : List S) :
    SafeRun n (pairs x n ++ suffix) (suffix ++ (List.replicate n p).flatten) := by
  induction n generalizing suffix with
  | zero => simpa [pairs] using SafeRun.nil suffix
  | succ n ih =>
    apply SafeRun.cons (r := pairs x n ++ (suffix ++ p))
    · simp [pairs]
    · simp [pairs, step, hp]
    · simpa [List.replicate_succ, List.append_assoc] using ih (suffix ++ p)

theorem firstPass (n : Nat) (right : List S) :
    SafeRun (n+1) (A :: a :: (pairs a n ++ right))
      ((right ++ [C,c]) ++ (List.replicate n [c,c,c,c]).flatten) := by
  apply SafeRun.cons (r := pairs a n ++ (right ++ [C,c]))
  · simp
  · simp [step, production, List.append_assoc]
  · exact sweep a [c,c,c,c] rfl n (right ++ [C,c])

/-- Join two source traces without introducing a new step at the boundary. -/
theorem SafeRun.thenRun {n m : Nat} {a b c : List S}
    (h : SafeRun n a b) (h' : SafeRun m b c) : SafeRun (n+m) a c := by
  induction h with
  | nil => simpa using h'
  | @cons k q r t len tr tail ih =>
    rw [show (k+1)+m = (k+m)+1 by omega]
    exact SafeRun.cons len tr (ih h')

/-- Consume the B header after any number of homogeneous pairs, leaving its
    actual production S at the rear, followed by one s per trailing pair. -/
theorem bPass (m : Nat) (tail : List S) :
    SafeRun (m+1) (B :: b :: (pairs b m ++ tail))
      ((tail ++ [S.S]) ++ (List.replicate m [s]).flatten) := by
  apply SafeRun.cons (r := pairs b m ++ (tail ++ [S.S]))
  · simp
  · simp [step, production, List.append_assoc]
  · exact sweep b [s] rfl m (tail ++ [S.S])

def afterA (n : Nat) : List S :=
  [C,c] ++ (List.replicate n [c,c,c,c]).flatten

/-- Both counter sweeps of the first pass (any natural counter values).
    No singleton occurs before either sweep ends; the final queue also has
    at least three symbols, so the next historical phase may begin. -/
theorem fullFirstPass (n m : Nat) :
    SafeRun ((n+1)+(m+1))
      (A :: a :: (pairs a n ++ B :: b :: pairs b m))
      ((afterA n ++ [S.S]) ++ (List.replicate m [s]).flatten) := by
  have h := firstPass n (B :: b :: pairs b m)
  have h' : SafeRun (n+1) (A :: a :: (pairs a n ++ B :: b :: pairs b m))
      (B :: b :: (pairs b m ++ afterA n)) := by
    simpa [afterA, List.append_assoc] using h
  exact h'.thenRun (bPass m (afterA n))

theorem fullFirstPass_output (n m : Nat) :
    3 ≤ ((afterA n ++ [S.S]) ++ (List.replicate m [s]).flatten).length := by
  simp only [afterA, List.length_append, List.length_cons, List.length_nil]
  omega

#print axioms fullFirstPass
#print axioms fullFirstPass_output
end MinskyParity
