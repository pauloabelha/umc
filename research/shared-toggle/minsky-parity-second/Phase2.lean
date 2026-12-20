import Std
namespace MinskyParity
inductive S where | A | a | B | b | C | c | S | s | D1 | D0 | d1 | d0 | T1 | T0 | t1 | t0
deriving DecidableEq
open S

/-- The first-pass fragment of the actual source production table. -/
def production : S → Option (List S)
  | A => some [C,c]
  | a => some [c,c,c,c]
  | B => some [S.S]
  | b => some [s]
  | C => some [D1,D0]
  | c => some [d1,d0]
  | S.S => some [T1,T0]
  | s => some [t1,t0]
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

def dTail (n : Nat) : List S := D0 :: (List.replicate (2*n) [d1,d0]).flatten

def tTail (k : Nat) : List S := [T1,T0] ++ (List.replicate k [t1,t0]).flatten

theorem cPass (n : Nat) (tail : List S) :
    SafeRun (2*n+1) (C :: c :: (pairs c (2*n) ++ tail))
      (tail ++ D1 :: dTail n) := by
  apply SafeRun.cons (r := pairs c (2*n) ++ (tail ++ [D1,D0]))
  · simp
  · simp [step, production, List.append_assoc]
  · simpa [dTail, List.append_assoc] using sweep c [d1,d0] rfl (2*n) (tail ++ [D1,D0])

theorem sOdd (k : Nat) (tail : List S) :
    SafeRun (k+1) (S.S :: s :: (pairs s k ++ tail)) (tail ++ tTail k) := by
  apply SafeRun.cons (r := pairs s k ++ (tail ++ [T1,T0]))
  · simp
  · simp [step, production, List.append_assoc]
  · simpa [tTail, List.append_assoc] using sweep s [t1,t0] rfl k (tail ++ [T1,T0])

theorem sEven (k : Nat) (tail : List S) :
    SafeRun (k+1) (S.S :: (pairs s k ++ D1 :: tail)) (tail ++ tTail k) := by
  cases k with
  | zero =>
    exact SafeRun.cons (by simp [pairs]) (by simp [pairs, step, production, tTail]) (.nil _)
  | succ k =>
    have h := sOdd k (s :: D1 :: tail)
    have h' : SafeRun 1 ((s :: D1 :: tail) ++ tTail k)
        (tail ++ (tTail k ++ [t1,t0])) := by
      exact SafeRun.cons (by simp) (by simp [step, production, List.append_assoc]) (.nil _)
    have moveLast : ∀ j : Nat, (List.replicate j [t1,t0]).flatten ++ [t1,t0] =
        [t1,t0] ++ (List.replicate j [t1,t0]).flatten := by
      intro j
      induction j with
      | zero => simp
      | succ j ih =>
        simpa only [List.replicate_succ, List.flatten_cons, List.append_assoc] using
          congrArg ([t1,t0] ++ ·) ih
    have pairLast : ∀ j : Nat, pairs s j ++ [s] = s :: pairs s j := by
      intro j
      induction j with
      | zero => rfl
      | succ j ih => exact congrArg (s :: s :: ·) ih
    have shift := congrArg (· ++ D1 :: tail) (pairLast k)
    simp only [List.append_assoc, List.cons_append, List.nil_append] at shift
    simpa [shift, pairs, tTail, List.replicate_succ, ← List.append_assoc, moveLast k]
      using (h.thenRun h')

theorem fullSecondOdd (n k : Nat) :
    SafeRun ((2*n+1)+(k+1)) (C :: c :: (pairs c (2*n) ++ S.S :: s :: pairs s k))
      (D1 :: (dTail n ++ tTail k)) := by
  simpa [List.append_assoc] using
    (cPass n (S.S :: s :: pairs s k)).thenRun (sOdd k (D1 :: dTail n))

theorem fullSecondEven (n k : Nat) :
    SafeRun ((2*n+1)+(k+1)) (C :: c :: (pairs c (2*n) ++ S.S :: pairs s k))
      (dTail n ++ tTail k) := by
  simpa [List.append_assoc] using
    (cPass n (S.S :: pairs s k)).thenRun (sEven k (dTail n))

theorem secondOutput (n k : Nat) : 3 ≤ (dTail n ++ tTail k).length := by
  simp [dTail, tTail]
  omega

theorem fourC (n : Nat) :
    (List.replicate n [c,c,c,c]).flatten = pairs c (2*n) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [show 2*(n+1) = (2*n+1)+1 by omega]
    simp [List.replicate_succ, pairs, ih]

theorem pairedS (k : Nat) :
    List.replicate (2*k) s = pairs s k := by
  induction k with
  | zero => rfl
  | succ k ih =>
    rw [show 2*(k+1) = (2*k+1)+1 by omega]
    simp [List.replicate_succ, pairs, ih]

/-- The re-encoded output of pass one is literally the input of pass two. -/
theorem firstThenSecondEven (n k : Nat) :
    SafeRun (((n+1)+(2*k+1))+((2*n+1)+(k+1)))
      (A :: a :: (pairs a n ++ B :: b :: pairs b (2*k))) (dTail n ++ tTail k) := by
  have h := fullFirstPass n (2*k)
  simp [afterA, fourC, pairedS, List.append_assoc] at h
  exact h.thenRun (fullSecondEven n k)

theorem firstThenSecondOdd (n k : Nat) :
    SafeRun (((n+1)+(2*k+1+1))+((2*n+1)+(k+1)))
      (A :: a :: (pairs a n ++ B :: b :: pairs b (2*k+1))) (D1 :: (dTail n ++ tTail k)) := by
  have h := fullFirstPass n (2*k+1)
  simp [afterA, fourC, List.replicate_succ, pairedS, List.append_assoc] at h
  exact h.thenRun (fullSecondOdd n k)

#print axioms firstThenSecondEven
#print axioms firstThenSecondOdd
#print axioms fullFirstPass
#print axioms fullSecondOdd
#print axioms fullSecondEven
#print axioms secondOutput
end MinskyParity
