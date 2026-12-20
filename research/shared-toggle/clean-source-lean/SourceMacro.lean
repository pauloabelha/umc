import Std
namespace UMC.SourceMacro
inductive S where | A | a | B | b | C | c | S | s | D1 | D0 | d1 | d0 | T1 | T0 | t1 | t0
  | A0 | a0 | B0 | b0 | A1 | a1 | B1 | b1
deriving DecidableEq
open S

/-- Historical sixteen-rule source macro. Only the first production depends on the bit written. -/
def header (written : Bool) : List S := if written then [C,c,c,c] else [C,c]

def production (written : Bool) : S → Option (List S)
  | A => some (header written)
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

def step (written : Bool) : List S → Option (List S)
  | x :: _ :: rest => (production written x).map (rest ++ ·)
  | _ => none

/-- Every non-final queue on this trace has two symbols to delete. -/
inductive SafeRun (written : Bool) : Nat → List S → List S → Prop
  | nil (q) : SafeRun written 0 q q
  | cons {n q r t} : 2 ≤ q.length → step written q = some r → SafeRun written n r t →
      SafeRun written (n+1) q t

variable {written : Bool}

def pairs (x : S) : Nat → List S
  | 0 => []
  | n+1 => x :: x :: pairs x n

theorem sweep (x : S) (p : List S) (hp : production written x = some p)
    (n : Nat) (suffix : List S) :
    SafeRun written n (pairs x n ++ suffix) (suffix ++ (List.replicate n p).flatten) := by
  induction n generalizing suffix with
  | zero => simpa [pairs] using SafeRun.nil suffix
  | succ n ih =>
    apply SafeRun.cons (r := pairs x n ++ (suffix ++ p))
    · simp [pairs]
    · simp [pairs, step, hp]
    · simpa [List.replicate_succ, List.append_assoc] using ih (suffix ++ p)

theorem firstPass (n : Nat) (right : List S) :
    SafeRun written (n+1) (A :: a :: (pairs a n ++ right))
      ((right ++ header written) ++ (List.replicate n [c,c,c,c]).flatten) := by
  apply SafeRun.cons (r := pairs a n ++ (right ++ header written))
  · simp
  · simp [step, production, List.append_assoc]
  · exact sweep a [c,c,c,c] rfl n (right ++ header written)

/-- Join two source traces without introducing a new step at the boundary. -/
theorem SafeRun.thenRun {n m : Nat} {a b c : List S}
    (h : SafeRun written n a b) (h' : SafeRun written m b c) : SafeRun written (n+m) a c := by
  induction h with
  | nil => simpa using h'
  | @cons k q r t len tr tail ih =>
    rw [show (k+1)+m = (k+m)+1 by omega]
    exact SafeRun.cons len tr (ih h')

/-- Consume the B header after any number of homogeneous pairs, leaving its
    actual production S at the rear, followed by one s per trailing pair. -/
theorem bPass (m : Nat) (tail : List S) :
    SafeRun written (m+1) (B :: b :: (pairs b m ++ tail))
      ((tail ++ [S.S]) ++ (List.replicate m [s]).flatten) := by
  apply SafeRun.cons (r := pairs b m ++ (tail ++ [S.S]))
  · simp
  · simp [step, production, List.append_assoc]
  · exact sweep b [s] rfl m (tail ++ [S.S])

def afterA (written : Bool) (n : Nat) : List S :=
  header written ++ (List.replicate n [c,c,c,c]).flatten

/-- Both counter sweeps of the first pass (any natural counter values).
    No singleton occurs before either sweep ends; the final queue also has
    at least three symbols, so the next historical phase may begin. -/
theorem fullFirstPass (n m : Nat) :
    SafeRun written ((n+1)+(m+1))
      (A :: a :: (pairs a n ++ B :: b :: pairs b m))
      ((afterA written n ++ [S.S]) ++ (List.replicate m [s]).flatten) := by
  have h := firstPass (written := written) n (B :: b :: pairs b m)
  have h' : SafeRun written (n+1) (A :: a :: (pairs a n ++ B :: b :: pairs b m))
      (B :: b :: (pairs b m ++ afterA written n)) := by
    simpa [afterA, List.append_assoc] using h
  exact h'.thenRun (bPass m (afterA written n))

theorem fullFirstPass_output (n m : Nat) :
    3 ≤ ((afterA written n ++ [S.S]) ++ (List.replicate m [s]).flatten).length := by
  simp only [afterA, List.length_append, List.length_cons, List.length_nil]
  cases written <;> simp [header] <;> omega

def dTail (n : Nat) : List S := D0 :: (List.replicate (n) [d1,d0]).flatten

def tTail (k : Nat) : List S := [T1,T0] ++ (List.replicate k [t1,t0]).flatten

theorem cPass (n : Nat) (tail : List S) :
    SafeRun written (n+1) (C :: c :: (pairs c (n) ++ tail))
      (tail ++ D1 :: dTail n) := by
  apply SafeRun.cons (r := pairs c (n) ++ (tail ++ [D1,D0]))
  · simp
  · simp [step, production, List.append_assoc]
  · simpa [dTail, List.append_assoc] using sweep c [d1,d0] rfl (n) (tail ++ [D1,D0])

theorem sOdd (k : Nat) (tail : List S) :
    SafeRun written (k+1) (S.S :: s :: (pairs s k ++ tail)) (tail ++ tTail k) := by
  apply SafeRun.cons (r := pairs s k ++ (tail ++ [T1,T0]))
  · simp
  · simp [step, production, List.append_assoc]
  · simpa [tTail, List.append_assoc] using sweep s [t1,t0] rfl k (tail ++ [T1,T0])

theorem sEven (k : Nat) (tail : List S) :
    SafeRun written (k+1) (S.S :: (pairs s k ++ D1 :: tail)) (tail ++ tTail k) := by
  cases k with
  | zero =>
    exact SafeRun.cons (by simp [pairs]) (by simp [pairs, step, production, tTail]) (.nil _)
  | succ k =>
    have h := sOdd (written := written) k (s :: D1 :: tail)
    have h' : SafeRun written 1 ((s :: D1 :: tail) ++ tTail k)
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
    SafeRun written ((n+1)+(k+1)) (C :: c :: (pairs c (n) ++ S.S :: s :: pairs s k))
      (D1 :: (dTail n ++ tTail k)) := by
  simpa [List.append_assoc] using
    (cPass (written := written) n (S.S :: s :: pairs s k)).thenRun (sOdd (written := written) k (D1 :: dTail n))

theorem fullSecondEven (n k : Nat) :
    SafeRun written ((n+1)+(k+1)) (C :: c :: (pairs c (n) ++ S.S :: pairs s k))
      (dTail n ++ tTail k) := by
  simpa [List.append_assoc] using
    (cPass (written := written) n (S.S :: pairs s k)).thenRun (sEven (written := written) k (dTail n))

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

def blocks (x y : S) (n : Nat) := (List.replicate n [x,y]).flatten

theorem sweepMixed (x y : S) (p : List S) (hp : production written x = some p)
    (n : Nat) (tail : List S) :
    SafeRun written n (blocks x y n ++ tail) (tail ++ (List.replicate n p).flatten) := by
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

theorem stepThen (x y : S) (p : List S) (hp : production written x = some p) (tail : List S) :
    SafeRun written 1 (x :: y :: tail) (tail ++ p) :=
  .cons (by simp) (by simp [step, hp]) (.nil _)

theorem oddHalf (head shadow x y z w : S) (hp : production written head = some [z,w])
    (hx : production written x = some [w,w]) (n : Nat) (tail : List S) :
    SafeRun written (n+1) (head :: shadow :: (blocks x y n ++ tail))
      (tail ++ z :: w :: pairs w n) := by
  rw [show n+1 = 1+n by omega]
  simpa [blocks, ← plainPairs, List.append_assoc] using
    (stepThen (written := written) head shadow [z,w] hp (blocks x y n ++ tail)).thenRun
      (by simpa only [List.append_assoc] using sweepMixed (written := written) x y [w,w] hx n (tail ++ [z,w]))


theorem rotate (x y z : S) (n : Nat) (tail : List S) :
    blocks x y (n+1) ++ z :: tail =
    x :: (blocks y x n ++ y :: z :: tail) := by
  induction n with
  | zero => simp [blocks]
  | succ n ih =>
    simpa [blocks, List.replicate_succ] using congrArg (x :: y :: ·) ih

theorem evenHalf (n : Nat) (rest : List S) :
    SafeRun written (n+1) (D0 :: (blocks d1 d0 n ++ T1 :: rest))
      (rest ++ a0 :: A0 :: a0 :: pairs a0 n) := by
  cases n with
  | zero => simpa [blocks,pairs] using stepThen (written := written) D0 T1 [a0,A0,a0] rfl rest
  | succ n =>
    rw [rotate]
    have h := stepThen (written := written) D0 d1 [a0,A0,a0] rfl (blocks d0 d1 n ++ d0 :: T1 :: rest)
    have h2 := sweepMixed (written := written) d0 d1 [a0,a0] rfl n ((d0 :: T1 :: rest) ++ [a0,A0,a0])
    have h3 := stepThen (written := written) d0 T1 [a0,a0] rfl (rest ++ [a0,A0,a0] ++ pairs a0 n)
    have h2' : SafeRun written n ((blocks d0 d1 n ++ d0 :: T1 :: rest) ++ [a0,A0,a0])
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
    SafeRun written (n+k+2) (D1 :: (dTail n ++ tTail k))
      (A1 :: a1 :: (pairs a1 (n) ++ B1 :: b1 :: pairs b1 k)) := by
  have h := oddHalf (written := written) D1 D0 d1 d0 A1 a1 rfl rfl (n) (tTail k)
  have h' := oddHalf (written := written) T1 T0 t1 t0 B1 b1 rfl rfl k (A1 :: a1 :: pairs a1 (n))
  have h'' : SafeRun written (k+1) (tTail k ++ A1 :: a1 :: pairs a1 (n))
      (A1 :: a1 :: (pairs a1 (n) ++ B1 :: b1 :: pairs b1 k)) := by
    simpa [tTail, blocks, List.append_assoc] using h'
  rw [show n+k+2 = (n+1)+(k+1) by omega]
  simpa [dTail, blocks, Nat.add_assoc, Nat.add_comm, Nat.add_left_comm]
    using h.thenRun h''

theorem fullThirdEven (n k : Nat) :
    SafeRun written (n+k+2) (dTail n ++ tTail k)
      (A0 :: a0 :: (pairs a0 (n) ++ B0 :: b0 :: pairs b0 k)) := by
  have h := evenHalf (written := written) (n) (T0 :: blocks t1 t0 k)
  have h' : SafeRun written (n+1) (dTail n ++ tTail k)
      (T0 :: (blocks t1 t0 k ++ a0 :: A0 :: a0 :: pairs a0 (n))) := by
    simpa [dTail,tTail,blocks] using h
  have e (j : Nat) : SafeRun written (j+1)
      (T0 :: (blocks t1 t0 j ++ a0 :: A0 :: a0 :: pairs a0 (n)))
      (A0 :: a0 :: (pairs a0 (n) ++ B0 :: b0 :: pairs b0 j)) := by
    cases j with
    | zero => simpa [blocks, pairs] using stepThen (written := written) T0 a0 [B0,b0] rfl (A0 :: a0 :: pairs a0 (n))
    | succ j =>
      rw [rotate]
      have h1 := stepThen (written := written) T0 t1 [B0,b0] rfl
        (blocks t0 t1 j ++ t0 :: a0 :: A0 :: a0 :: pairs a0 (n))
      have h2 := sweepMixed (written := written) t0 t1 [b0,b0] rfl j
        ([t0,a0,A0,a0] ++ pairs a0 (n) ++ [B0,b0])
      have h2' : SafeRun written j
        ((blocks t0 t1 j ++ t0 :: a0 :: A0 :: a0 :: pairs a0 (n)) ++ [B0,b0])
        (t0 :: a0 :: A0 :: a0 :: (pairs a0 (n) ++ B0 :: b0 :: pairs b0 j)) := by
        simpa [blocks, ← plainPairs, List.append_assoc] using h2
      have h3 := stepThen (written := written) t0 a0 [b0,b0] rfl
        (A0 :: a0 :: (pairs a0 (n) ++ B0 :: b0 :: pairs b0 j))
      have last : ∀ i : Nat, pairs b0 i ++ [b0,b0] = pairs b0 (i+1) := by
        intro i
        induction i with
        | zero => rfl
        | succ i ih => simp [pairs, ih]
      simpa [List.append_assoc, last, Nat.add_assoc, Nat.add_comm, Nat.add_left_comm]
        using (h1.thenRun h2').thenRun h3
  rw [show n+k+2 = (n+1)+(k+1) by omega]
  simpa [Nat.add_assoc, Nat.add_comm, Nat.add_left_comm] using h'.thenRun (e k)


/-- A written one contributes one extra pair to the growing stack. -/
def grown (written : Bool) (n : Nat) : Nat := 2*n + written.toNat

/-- Stable two-stack encoding. The arguments count symbol pairs, not symbols. -/
def stackWord (leftHeader leftUnit rightHeader rightUnit : S)
    (left right : Nat) : List S :=
  leftHeader :: leftUnit :: (pairs leftUnit left ++ rightHeader :: rightUnit :: pairs rightUnit right)

private theorem normalizedAfterA (written : Bool) (n : Nat) :
    afterA written n = C :: c :: pairs c (grown written n) := by
  cases written <;> simp [afterA, header, grown, fourC, pairs]

/-- An even right stack reads zero. The exact trace cost includes both passes
    over the additional pair when the machine writes one. -/
theorem writeRightEven (written : Bool) (left halfRight : Nat) :
    SafeRun written (5*left + 4*halfRight + 2*written.toNat + 6)
      (stackWord A a B b left (2*halfRight))
      (stackWord A0 a0 B0 b0 (grown written left) halfRight) := by
  have first := fullFirstPass (written := written) left (2*halfRight)
  simp [normalizedAfterA, pairedS, List.append_assoc] at first
  have later := (fullSecondEven (written := written) (grown written left) halfRight).thenRun
    (fullThirdEven (written := written) (grown written left) halfRight)
  rw [show 5*left + 4*halfRight + 2*written.toNat + 6 =
      ((left+1)+(2*halfRight+1)) + (((grown written left+1)+(halfRight+1))+
      (grown written left+halfRight+2)) by unfold grown; omega]
  exact first.thenRun later

/-- An odd right stack reads one and selects the other output headers. -/
theorem writeRightOdd (written : Bool) (left halfRight : Nat) :
    SafeRun written (5*left + 4*halfRight + 2*written.toNat + 7)
      (stackWord A a B b left (2*halfRight+1))
      (stackWord A1 a1 B1 b1 (grown written left) halfRight) := by
  have first := fullFirstPass (written := written) left (2*halfRight+1)
  simp [normalizedAfterA, List.replicate_succ, pairedS, List.append_assoc] at first
  have later := (fullSecondOdd (written := written) (grown written left) halfRight).thenRun
    (fullThirdOdd (written := written) (grown written left) halfRight)
  rw [show 5*left + 4*halfRight + 2*written.toNat + 7 =
      ((left+1)+(2*halfRight+1+1)) + (((grown written left+1)+(halfRight+1))+
      (grown written left+halfRight+2)) by unfold grown; omega]
  exact first.thenRun later

/-- Independent literal production list, in the historical fixture order. -/
def productionRows : List (S × List S) :=
  [(A,[C,c]),(a,[c,c,c,c]),(B,[S.S]),(b,[s]),(C,[D1,D0]),(c,[d1,d0]),
   (S.S,[T1,T0]),(s,[t1,t0]),(D1,[A1,a1]),(d1,[a1,a1]),(D0,[a0,A0,a0]),
   (d0,[a0,a0]),(T1,[B1,b1]),(t1,[b1,b1]),(T0,[B0,b0]),(t0,[b0,b0])]

theorem literalZeroRows :
    productionRows.all (fun (x, p) => production false x == some p) = true := by decide

theorem literalOneRows :
    productionRows.all (fun (x, p) =>
      production true x == some (if x == A then [C,c,c,c] else p)) = true := by decide

/-- Executable iteration of the deterministic source rules for regression. -/
def run (written : Bool) : Nat → List S → Option (List S)
  | 0, q => some q
  | n+1, q => (step written q).bind (run written n)

private def passesFixture (written odd : Bool) (n k : Nat) : Bool :=
  let cost := 5*n + 4*k + 2*written.toNat + odd.toNat + 6
  let input := stackWord A a B b n (2*k + odd.toNat)
  let output := if odd then stackWord A1 a1 B1 b1 (grown written n) k
                       else stackWord A0 a0 B0 b0 (grown written n) k
  run written cost input == some output && run written (cost+1) input == none

#eval ([false,true].all fun w => [false,true].all fun p =>
  (List.range 12).all fun n => (List.range 12).all fun k => passesFixture w p n k)

#print axioms literalZeroRows
#print axioms literalOneRows
#print axioms writeRightEven
#print axioms writeRightOdd
end UMC.SourceMacro
