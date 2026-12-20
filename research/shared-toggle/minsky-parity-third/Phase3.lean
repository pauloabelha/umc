import Std
namespace MinskyParity
inductive S where | A | a | B | b | C | c | S | s | D1 | D0 | d1 | d0 | T1 | T0 | t1 | t0
  | A0 | a0 | B0 | b0 | A1 | a1 | B1 | b1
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
  | D1 => some [A1,a1]
  | d1 => some [a1,a1]
  | D0 => some [a0,A0,a0]
  | d0 => some [a0,a0]
  | T1 => some [B1,b1]
  | t1 => some [b1,b1]
  | T0 => some [B0,b0]
  | t0 => some [b0,b0]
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


def blocks (x y : S) (n : Nat) := (List.replicate n [x,y]).flatten

theorem sweepMixed (x y : S) (p : List S) (hp : production x = some p)
    (n : Nat) (tail : List S) :
    SafeRun n (blocks x y n ++ tail) (tail ++ (List.replicate n p).flatten) := by
  induction n generalizing tail with
  | zero => simpa [blocks] using SafeRun.nil tail
  | succ n ih =>
    apply SafeRun.cons (r := blocks x y n ++ (tail ++ p))
    · simp [blocks, List.replicate_succ]
    · simp [blocks, List.replicate_succ, step, hp]
    · simpa [List.replicate_succ, List.append_assoc] using ih (tail ++ p)

theorem plainPairs (x : S) (n : Nat) : blocks x x n = pairs x n := by
  induction n with
  | zero => rfl
  | succ n ih => simp [blocks, pairs, List.replicate_succ] at *; exact ih

theorem stepThen (x y : S) (p : List S) (hp : production x = some p) (tail : List S) :
    SafeRun 1 (x :: y :: tail) (tail ++ p) :=
  .cons (by simp) (by simp [step, hp]) (.nil _)

theorem oddHalf (head shadow x y z w : S) (hp : production head = some [z,w])
    (hx : production x = some [w,w]) (n : Nat) (tail : List S) :
    SafeRun (n+1) (head :: shadow :: (blocks x y n ++ tail))
      (tail ++ z :: w :: pairs w n) := by
  rw [show n+1 = 1+n by omega]
  simpa [blocks, ← plainPairs, List.append_assoc] using
    (stepThen head shadow [z,w] hp (blocks x y n ++ tail)).thenRun
      (by simpa only [List.append_assoc] using sweepMixed x y [w,w] hx n (tail ++ [z,w]))


theorem rotate (x y z : S) (n : Nat) (tail : List S) :
    blocks x y (n+1) ++ z :: tail =
    x :: (blocks y x n ++ y :: z :: tail) := by
  induction n with
  | zero => simp [blocks]
  | succ n ih =>
    simpa [blocks, List.replicate_succ] using congrArg (x :: y :: ·) ih

theorem evenHalf (n : Nat) (rest : List S) :
    SafeRun (n+1) (D0 :: (blocks d1 d0 n ++ T1 :: rest))
      (rest ++ a0 :: A0 :: a0 :: pairs a0 n) := by
  cases n with
  | zero => simpa [blocks,pairs] using stepThen D0 T1 [a0,A0,a0] rfl rest
  | succ n =>
    rw [rotate]
    have h := stepThen D0 d1 [a0,A0,a0] rfl (blocks d0 d1 n ++ d0 :: T1 :: rest)
    have h2 := sweepMixed d0 d1 [a0,a0] rfl n ((d0 :: T1 :: rest) ++ [a0,A0,a0])
    have h3 := stepThen d0 T1 [a0,a0] rfl (rest ++ [a0,A0,a0] ++ pairs a0 n)
    have h2' : SafeRun n ((blocks d0 d1 n ++ d0 :: T1 :: rest) ++ [a0,A0,a0])
       (d0 :: T1 :: (rest ++ [a0,A0,a0] ++ pairs a0 n)) := by
      simpa [blocks, ← plainPairs, List.append_assoc] using h2
    have last : ∀ j : Nat, pairs a0 j ++ [a0,a0] = pairs a0 (j+1) := by
      intro j
      induction j with
      | zero => rfl
      | succ j ih => simp [pairs, ih]
    simpa [List.append_assoc, last, Nat.add_assoc, Nat.add_comm, Nat.add_left_comm]
      using (h.thenRun h2').thenRun h3

theorem fullThirdOdd (n k : Nat) :
    SafeRun (2*n+k+2) (D1 :: (dTail n ++ tTail k))
      (A1 :: a1 :: (pairs a1 (2*n) ++ B1 :: b1 :: pairs b1 k)) := by
  have h := oddHalf D1 D0 d1 d0 A1 a1 rfl rfl (2*n) (tTail k)
  have h' := oddHalf T1 T0 t1 t0 B1 b1 rfl rfl k (A1 :: a1 :: pairs a1 (2*n))
  have h'' : SafeRun (k+1) (tTail k ++ A1 :: a1 :: pairs a1 (2*n))
      (A1 :: a1 :: (pairs a1 (2*n) ++ B1 :: b1 :: pairs b1 k)) := by
    simpa [tTail, blocks, List.append_assoc] using h'
  rw [show 2*n+k+2 = (2*n+1)+(k+1) by omega]
  simpa [dTail, blocks, Nat.add_assoc, Nat.add_comm, Nat.add_left_comm]
    using h.thenRun h''

theorem fullThirdEven (n k : Nat) :
    SafeRun (2*n+k+2) (dTail n ++ tTail k)
      (A0 :: a0 :: (pairs a0 (2*n) ++ B0 :: b0 :: pairs b0 k)) := by
  have h := evenHalf (2*n) (T0 :: blocks t1 t0 k)
  have h' : SafeRun (2*n+1) (dTail n ++ tTail k)
      (T0 :: (blocks t1 t0 k ++ a0 :: A0 :: a0 :: pairs a0 (2*n))) := by
    simpa [dTail,tTail,blocks] using h
  have e (j : Nat) : SafeRun (j+1)
      (T0 :: (blocks t1 t0 j ++ a0 :: A0 :: a0 :: pairs a0 (2*n)))
      (A0 :: a0 :: (pairs a0 (2*n) ++ B0 :: b0 :: pairs b0 j)) := by
    cases j with
    | zero => simpa [blocks, pairs] using stepThen T0 a0 [B0,b0] rfl (A0 :: a0 :: pairs a0 (2*n))
    | succ j =>
      rw [rotate]
      have h1 := stepThen T0 t1 [B0,b0] rfl
        (blocks t0 t1 j ++ t0 :: a0 :: A0 :: a0 :: pairs a0 (2*n))
      have h2 := sweepMixed t0 t1 [b0,b0] rfl j
        ([t0,a0,A0,a0] ++ pairs a0 (2*n) ++ [B0,b0])
      have h2' : SafeRun j
        ((blocks t0 t1 j ++ t0 :: a0 :: A0 :: a0 :: pairs a0 (2*n)) ++ [B0,b0])
        (t0 :: a0 :: A0 :: a0 :: (pairs a0 (2*n) ++ B0 :: b0 :: pairs b0 j)) := by
        simpa [blocks, ← plainPairs, List.append_assoc] using h2
      have h3 := stepThen t0 a0 [b0,b0] rfl
        (A0 :: a0 :: (pairs a0 (2*n) ++ B0 :: b0 :: pairs b0 j))
      have last : ∀ i : Nat, pairs b0 i ++ [b0,b0] = pairs b0 (i+1) := by
        intro i
        induction i with
        | zero => rfl
        | succ i ih => simp [pairs, ih]
      simpa [List.append_assoc, last, Nat.add_assoc, Nat.add_comm, Nat.add_left_comm]
        using (h1.thenRun h2').thenRun h3
  rw [show 2*n+k+2 = (2*n+1)+(k+1) by omega]
  simpa [Nat.add_assoc, Nat.add_comm, Nat.add_left_comm] using h'.thenRun (e k)

theorem fullWriteRightEven (n k : Nat) :
    SafeRun (5*n+4*k+6)
      (A :: a :: (pairs a n ++ B :: b :: pairs b (2*k)))
      (A0 :: a0 :: (pairs a0 (2*n) ++ B0 :: b0 :: pairs b0 k)) := by
  rw [show 5*n+4*k+6 = ((n+1)+(2*k+1))+((2*n+1)+(k+1))+(2*n+k+2) by omega]
  exact (firstThenSecondEven n k).thenRun (fullThirdEven n k)

theorem fullWriteRightOdd (n k : Nat) :
    SafeRun (5*n+4*k+7)
      (A :: a :: (pairs a n ++ B :: b :: pairs b (2*k+1)))
      (A1 :: a1 :: (pairs a1 (2*n) ++ B1 :: b1 :: pairs b1 k)) := by
  rw [show 5*n+4*k+7 = ((n+1)+(2*k+1+1))+((2*n+1)+(k+1))+(2*n+k+2) by omega]
  exact (firstThenSecondOdd n k).thenRun (fullThirdOdd n k)

#print axioms fullThirdEven
#print axioms fullThirdOdd
#print axioms fullWriteRightEven
#print axioms fullWriteRightOdd
end MinskyParity
