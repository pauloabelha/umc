import Std

namespace UMC.CounterLimbs

inductive Direction where
  | inc | dec
  deriving DecidableEq, Repr

inductive Exit where
  | ordinary | edge
  deriving DecidableEq, Repr

def Direction.propagates : Direction → Bool → Bool
  | .inc, b => b
  | .dec, b => !b

structure Limb where
  a : Bool
  b : Bool
  deriving DecidableEq, Repr

def Limb.pair (b : Bool) : Limb := ⟨b,b⟩

/-- The consumed prefix is stored in reverse order. Its cells are not
    touched again unless the caller enters a new passage. -/
inductive Position where
  | line (doneRev : List Limb) (here : Limb) (ahead : List Limb)
  | switch (doneRev : List Limb) (here : Limb) (ahead : List Limb)
  | exit (which : Exit) (bits : List Limb)
  deriving DecidableEq, Repr

def enter (past : List Limb) : List Limb → Position
  | [] => .exit .edge past.reverse
  | l :: ls => .line past l ls

/-- The literal two entrances of bank() in compiled-counter.mjs.
    INC uses B.T then A.S, DEC uses A.T then B.S. Only the old bit of
    the switch leaf selects its outgoing wire. The edge is the top
    carry/borrow boundary, before the caller latch or rollback wire. -/
def step (dir : Direction) : Position → Option Position
  | .line past l tail =>
    match dir with
    | .inc => some (.switch past {l with b := !l.b} tail)
    | .dec => some (.switch past {l with a := !l.a} tail)
  | .switch past l tail =>
    let (old, after) := match dir with
      | .inc => (l.a, {l with a := !l.a})
      | .dec => (l.b, {l with b := !l.b})
    if dir.propagates old then some (enter (after :: past) tail)
    else some (.exit .ordinary (past.reverse ++ after :: tail))
  | .exit _ _ => none

def run (dir : Direction) : Nat → Position → Option Position
  | 0, s => some s
  | n+1, s => (step dir s).bind (run dir n)

def paired : List Bool → List Limb := List.map Limb.pair

structure Scan where
  which : Exit
  bits : List Bool
  visits : Nat
  deriving Repr

/-- Reference ripple contract; unlike step, it does not visit the two
    physical leaves separately. -/
def scan (dir : Direction) : List Bool → Scan
  | [] => ⟨.edge, [], 0⟩
  | b :: bs =>
    if dir.propagates b then
      let higher := scan dir bs
      ⟨higher.which, (!b) :: higher.bits, higher.visits + 2⟩
    else ⟨.ordinary, (!b) :: bs, 2⟩

/-- The fixed two-leaf wires implement a ripple for any number of higher
    limbs, with no state changes to the given lower prefix. -/
theorem literalRipple (dir : Direction) (bits : List Bool) (past : List Limb) :
    let observed := scan dir bits
    run dir observed.visits (enter past (paired bits)) =
      some (.exit observed.which (past.reverse ++ paired observed.bits)) := by
  induction bits generalizing past with
  | nil => simp [scan, paired, enter, run]
  | cons b bs ih =>
    cases dir <;> cases b <;>
      simp [scan, paired, Direction.propagates, enter, run, step, Limb.pair,
        List.reverse_cons] at *
    · simpa [List.reverse_cons, List.append_assoc] using ih (⟨false, false⟩ :: past)
    · simpa [List.reverse_cons, List.append_assoc] using ih (⟨true, true⟩ :: past)

def value : List Bool → Nat
  | [] => 0
  | b :: bs => (if b then 1 else 0) + 2 * value bs

def capacity : List Bool → Nat
  | [] => 1
  | _ :: bs => 2 * capacity bs

def edgeCredit (input : List Bool) (which : Exit) : Nat :=
  if which == .edge then capacity input else 0

theorem capacity_pow (bs : List Bool) : capacity bs = 2 ^ bs.length := by
  induction bs with
  | nil => rfl
  | cons b bs ih => simp [capacity, ih, Nat.pow_succ, Nat.mul_comm]

theorem value_lt_capacity (bs : List Bool) : value bs < capacity bs := by
  induction bs with
  | nil => decide
  | cons b bs ih => cases b <;> simp [value, capacity] <;> omega

theorem scan_length (dir : Direction) (bs : List Bool) :
    (scan dir bs).bits.length = bs.length := by
  induction bs with
  | nil => rfl
  | cons b bs ih => by_cases h : dir.propagates b <;> simp [scan, h, ih]

theorem scan_visit_bound (dir : Direction) (bs : List Bool) :
    (scan dir bs).visits ≤ 2 * bs.length := by
  induction bs with
  | nil => simp [scan]
  | cons b bs ih =>
    by_cases h : dir.propagates b <;> simp [scan, h] <;> omega

/-- INC agrees with ordinary successor unless it crosses capacity. -/
theorem successor (bs : List Bool) :
    let observed := scan .inc bs
    value observed.bits + edgeCredit bs observed.which = value bs + 1 := by
  induction bs with
  | nil => decide
  | cons b bs ih =>
    cases b <;> simp [scan, Direction.propagates, value, edgeCredit, capacity] at *
    all_goals cases h : (scan .inc bs).which <;> simp [h] at * <;> omega

/-- DEC's initial borrow agrees with ordinary predecessor unless it
    reaches the edge. A separate rollback is needed at that edge. -/
theorem predecessor (bs : List Bool) :
    let observed := scan .dec bs
    value observed.bits + 1 = value bs + edgeCredit bs observed.which := by
  induction bs with
  | nil => decide
  | cons b bs ih =>
    cases b <;> simp [scan, Direction.propagates, value, edgeCredit, capacity] at *
    all_goals try omega
    all_goals cases h : (scan .dec bs).which <;> simp [h] at * <;> omega


/-- Concatenating two stretches neither skips a missing transition nor
    passes a terminal boundary. -/
theorem run_append (dir : Direction) (n m : Nat) (s : Position) :
    run dir (n + m) s = (run dir n s).bind (run dir m) := by
  induction n generalizing s with
  | zero => simp [run]
  | succ n ih =>
    rw [Nat.succ_add]
    cases h : step dir s with
    | none => simp [run, h]
    | some next => simpa [run, h] using ih next

/-- A run certified to extend to a later checkpoint cannot have reached
    a public exit at this earlier transit. -/
theorem noEarlyExit (dir : Direction) {n m : Nat}
    {start last : Position} {status : Exit} {bs : List Limb}
    (early : run dir n start = some (.exit status bs))
    (later : run dir (n + (m + 1)) start = some last) : False := by
  rw [run_append, early] at later
  simp [run, step] at later

theorem incEdge_iff (bs : List Bool) :
    (scan .inc bs).which = .edge ↔ value bs + 1 = capacity bs := by
  have rel := successor bs
  have inputBound := value_lt_capacity bs
  have bound := value_lt_capacity (scan .inc bs).bits
  rw [capacity_pow, scan_length] at bound
  rw [← capacity_pow] at bound
  cases h : (scan .inc bs).which with
  | edge => simp [h, edgeCredit] at rel ⊢; omega
  | ordinary => simp [h, edgeCredit] at rel ⊢; omega

theorem decEdge_iff (bs : List Bool) :
    (scan .dec bs).which = .edge ↔ value bs = 0 := by
  have rel := predecessor bs
  have bound := value_lt_capacity (scan .dec bs).bits
  rw [capacity_pow, scan_length] at bound
  rw [← capacity_pow] at bound
  cases h : (scan .dec bs).which with
  | edge => simp [h, edgeCredit] at rel ⊢; omega
  | ordinary => simp [h, edgeCredit] at rel ⊢; omega

theorem borrowZero (n : Nat) :
    scan .dec (List.replicate n false) = ⟨.edge, List.replicate n true, 2 * n⟩ := by
  induction n with
  | zero => rfl
  | succ n ih =>
    simp [List.replicate_succ, scan, Direction.propagates, ih]
    omega

theorem carryFull (n : Nat) :
    scan .inc (List.replicate n true) = ⟨.edge, List.replicate n false, 2 * n⟩ := by
  induction n with
  | zero => rfl
  | succ n ih =>
    simp [List.replicate_succ, scan, Direction.propagates, ih]
    omega

/-- The two genuine paths used by the top-borrow rollback wire. The
    open borrow transit ends at the all-ones word; the fixed connection
    to the INC input then runs on those very bits and restores zero. -/
theorem zeroRollback (n : Nat) :
    run .dec (2 * n) (enter [] (paired (List.replicate n false))) =
      some (.exit .edge (paired (List.replicate n true))) ∧
    run .inc (2 * n) (enter [] (paired (List.replicate n true))) =
      some (.exit .edge (paired (List.replicate n false))) := by
  constructor
  · simpa [borrowZero] using literalRipple .dec (List.replicate n false) []
  · simpa [carryFull] using literalRipple .inc (List.replicate n true) []


/-- Appending even an arbitrary higher word changes neither the transit
    count nor the low-word result when the lower ripple exits ordinarily.
    This is a local prefix-extension lemma, not a machine-wide one. -/
theorem ordinaryExtension (dir : Direction) (low high : List Bool)
    (stops : (scan dir low).which = .ordinary) :
    scan dir (low ++ high) =
      ⟨.ordinary, (scan dir low).bits ++ high, (scan dir low).visits⟩ := by
  induction low with
  | nil => simp [scan] at stops
  | cons b bs ih =>
    by_cases propagate : dir.propagates b
    · have tailStops : (scan dir bs).which = .ordinary := by
        simpa [scan, propagate] using stops
      simp [scan, propagate, ih tailStops]
    · simp [scan, propagate]

/-- Observer convention: index, whether A is visited, whether its switch
    inlet is used, and its old physical bit. The observer cannot route. -/
abbrev Visit := Nat × Bool × Bool × Bool

def observe (dir : Direction) : Position → Option Visit
  | .line doneRev l _ =>
    match dir with
    | .inc => some (doneRev.length, false, false, l.b)
    | .dec => some (doneRev.length, true, false, l.a)
  | .switch doneRev l _ =>
    match dir with
    | .inc => some (doneRev.length, true, true, l.a)
    | .dec => some (doneRev.length, false, true, l.b)
  | .exit _ _ => none

def trace (dir : Direction) : Nat → Position → List Visit
  | 0, _ => []
  | n + 1, s =>
    match observe dir s, step dir s with
    | some visit, some next => visit :: trace dir n next
    | _, _ => []

/-- The ordinary INC port realizes the mathematical successor. -/
theorem inBoundsInc (bs : List Bool) (room : value bs + 1 < capacity bs) :
    let out := scan .inc bs
    run .inc out.visits (enter [] (paired bs)) =
      some (.exit .ordinary (paired out.bits)) ∧ value out.bits = value bs + 1 := by
  have ordinary : (scan .inc bs).which = .ordinary := by
    cases e : (scan .inc bs).which with
    | ordinary => rfl
    | edge => exact (Nat.ne_of_lt room ((incEdge_iff bs).1 e)).elim
  have math := successor bs
  simp [ordinary, edgeCredit] at math
  exact ⟨by simpa [ordinary] using literalRipple .inc bs [], math⟩

/-- The ordinary DEC port realizes predecessor for positive input. -/
theorem positiveDec (bs : List Bool) (pos : 0 < value bs) :
    let out := scan .dec bs
    run .dec out.visits (enter [] (paired bs)) =
      some (.exit .ordinary (paired out.bits)) ∧ value out.bits + 1 = value bs := by
  have ordinary : (scan .dec bs).which = .ordinary := by
    cases e : (scan .dec bs).which with
    | ordinary => rfl
    | edge => exact ((Nat.ne_of_gt pos) ((decEdge_iff bs).1 e)).elim
  have math := predecessor bs
  simp [ordinary, edgeCredit] at math
  exact ⟨by simpa [ordinary] using literalRipple .dec bs [], math⟩

#print axioms literalRipple
#print axioms successor
#print axioms predecessor
#print axioms incEdge_iff
#print axioms decEdge_iff
#print axioms noEarlyExit
#print axioms zeroRollback
#print axioms ordinaryExtension
#print axioms inBoundsInc
#print axioms positiveDec

end UMC.CounterLimbs
