import Relay

/-!
# Two meetings at the same barrel

On a through call T the two marbles meet twice. On the first release
each encounters a private alternating lever. The control returns to the
barrel. The helper goes through the data lever and also returns. The
barrel can therefore release the control a second time only after the
write. On this release the two private levers route the control out
and the helper home, restoring their own orientations as they do so.

A read S sends the control directly to the data lever. Every lever has
one mouth and obeys the same post-flip rule. Sorters after the barrel
and on the two data arms discriminate the material of the marble.
The barrel waits for both and releases both. These are hypotheses on
components, with no constraint on their relative travel times.

Start with `meetings` for the complete local theorem. Its proof combines
a finite certificate (`check`) and a single induction covering every
schedule (`sound`). The network uses `relay`. The cost of a string of
immediate calls is given by `reuse_cost`.
-/

namespace MarbleRelay.OneBarrel

inductive Place where
  | barrel | sorter | phase | mouth | arm (right : Bool) | out (channel : Nat)
  deriving DecidableEq, Repr

structure Room where
  control : Place
  helper : Place
  bit : Bool
  cPhase : Bool
  hPhase : Bool
  deriving DecidableEq, Repr

/-- One direction bit per lever, always the next exit. Each physical
    lever flips to this side, and the marble follows it. -/
def route (next : Bool) (left right : Place) : Place × Bool :=
  match lever next with
  | (.arm true, b) => (right, b)
  | (_, b) => (left, b)

theorem direction (last : Bool) (l r : Place) :
    route (!last) l r = (if last then l else r, last) := by
  cases last <;> rfl

def moveC (s : Room) : Option Room :=
  match s.control with
  | .sorter => some { s with control := .phase }
  | .phase =>
    let (p, b) := route s.cPhase .barrel (.out 2)
    some { s with control := p, cPhase := b }
  | .mouth =>
    let (p, b) := route s.bit (.arm false) (.arm true)
    some { s with control := p, bit := b }
  | .arm side => some { s with control := .out side.toNat }
  | _ => none

def moveH (s : Room) : Option Room :=
  match s.helper with
  | .sorter => some { s with helper := .phase }
  | .phase =>
    let (p, b) := route s.hPhase .mouth .barrel
    some { s with helper := p, hPhase := b }
  | .mouth =>
    let (p, b) := route s.bit (.arm false) (.arm true)
    some { s with helper := p, bit := b }
  | .arm _ => some { s with helper := .barrel }
  | _ => none

/-- The two occurrences of phase name distinct pieces, one on each
    outlet of the single material sorter. There is only one data mouth. -/
def tick (s : Room) (helperFirst : Bool) : Option Room :=
  match s.control, s.helper with
  | .barrel, .barrel => some { s with control := .sorter, helper := .sorter }
  | _, _ => if helperFirst then (moveH s).or (moveC s) else (moveC s).or (moveH s)

inductive ReturnStage where
  | waiting | sorting | resetting
  deriving DecidableEq, Repr

/-- The pending return is a real location and a real orientation.
    In particular the helper lever may still point the wrong way. -/
def home : ReturnStage → Place × Bool
  | .waiting => (.barrel, false)
  | .sorting => (.sorter, true)
  | .resetting => (.phase, true)

/-- `line = false` is S (enter D). `line = true` is T (enter B).
    Only one phase lever, the helper's H, may still owe a turn. -/
def start (line b : Bool) (r : ReturnStage) : Room :=
  ⟨if line then .barrel else .mouth, (home r).1, b, false, (home r).2⟩

structure Receipt where
  channel : Nat
  bit : Bool
  stage : ReturnStage
  deriving DecidableEq, Repr

def stopped (s : Room) : Bool :=
  match s.control with
  | .out _ => true
  | _ => false

/-- Reject a first exit if the control phase was lost, the helper was
    stranded or either of the two phase levers has the wrong tilt. -/
def collect (s : Room) : Option Receipt :=
  match s.control, s.cPhase, s.helper, s.hPhase with
  | .out e, false, .barrel, false => some ⟨e, s.bit, .waiting⟩
  | .out e, false, .sorter, true => some ⟨e, s.bit, .sorting⟩
  | .out e, false, .phase, true => some ⟨e, s.bit, .resetting⟩
  | _, _, _, _ => none

theorem recover (s : Room) (r : Receipt) (ok : collect s = some r) :
    s = ⟨.out r.channel, (home r.stage).1, r.bit, false, (home r.stage).2⟩ := by
  obtain ⟨p, q, b, c, h⟩ := s
  cases p <;> cases c <;> try cases ok
  all_goals cases q <;> cases h <;> cases ok <;> rfl

/-- Both the one-helper and batch devices stop at the very first exit.
    Only the local transition law changes between them. -/
def travel (step : Nat → Room → Option Room) : Nat → Room → Option Receipt
  | 0, s => collect s
  | k + 1, s => if stopped s then collect s else
      (step 0 s).bind (travel (fun j => step (j + 1)) k)

def follow (order : Order) := travel (fun i s => tick s (order i))

theorem follow_zero (order : Order) (s : Room) : follow order 0 s = collect s := rfl

theorem follow_succ (order : Order) (k : Nat) (s : Room) :
    follow order (k + 1) s = if stopped s then collect s else
      (tick s (order 0)).bind (follow (fun j => order (j + 1)) k) := rfl

/-! ## Checking all schedules

An observer may note what happened at a contact. It cannot affect the
choice of contact. The run and its record stop on the same event. -/

variable {α : Type}

def record (update : α → Room → Room → α) :
    Order → α → Nat → Room → Option α
  | _, seen, 0, s => (collect s).map (fun _ => seen)
  | order, seen, k + 1, s =>
    if stopped s then (collect s).map (fun _ => seen) else
      (tick s (order 0)).bind fun t =>
        record update (fun j => order (j + 1)) (update seen s t) k t

private def both (f : Bool → Bool) : Bool := f false && f true

/-- Check both priorities at each fork. A stall or timeout rejects the
    branch. The postcondition sees the observation, receipt and elapsed
    event count. It has no role in the dynamics. -/
def safeWith (update : α → Room → Room → α) :
    (α → Receipt → Nat → Bool) → α → Nat → Room → Bool
  | accept, seen, 0, s => (collect s).any fun p => accept seen p 0
  | accept, seen, k + 1, s =>
    if stopped s then (collect s).any fun p => accept seen p 0 else
      both fun h => (tick s h).any fun t =>
        safeWith update (fun a p n => accept a p (n + 1)) (update seen s t) k t

private theorem witness {x : Option α} {p : α → Bool}
    (h : x.any p = true) : ∃ a, x = some a ∧ p a = true := by
  cases x with
  | none => cases h
  | some a => exact ⟨a, rfl, h⟩

private theorem choose {f : Bool → Bool}
    (yes : both f = true) (h : Bool) : f h = true := by
  unfold both at yes
  cases a : f false with
  | false => rw [a] at yes; cases yes
  | true =>
    rw [a] at yes
    cases h with
    | false => exact a
    | true => exact yes

private theorem pending {s : Room} (h : ¬ stopped s = true) : collect s = none := by
  cases eq : collect s with
  | none => rfl
  | some p => exact (h (by rw [recover s p eq]; rfl)).elim

/-- Prepending one contact delays a first observation by exactly one. -/
private theorem later {f g : Nat → Option α} {n : Nat} {a : α}
    (zero : f 0 = none) (step : ∀ k, f (k + 1) = g k)
    (first : ∀ j, g j = if n ≤ j then some a else none) :
    ∀ j, f j = if n + 1 ≤ j then some a else none := by
  intro j
  cases j with
  | zero => rw [if_neg (Nat.not_succ_le_zero n)]; exact zero
  | succ j =>
    rw [step, first]
    by_cases h : n ≤ j
    · rw [if_pos h, if_pos (Nat.succ_le_succ h)]
    · rw [if_neg h, if_neg (fun h' => h (Nat.le_of_succ_le_succ h'))]

variable {update : α → Room → Room → α} {accept : α → Receipt → Nat → Bool}
    {seen : α} {k : Nat} {s : Room}

private theorem already (update : α → Room → Room → α) (order : Order) (k : Nat)
    (ok : (collect s).any (fun p => accept seen p 0) = true) :
    ∃ n p final, n ≤ k ∧ accept final p n = true ∧
      (∀ j, record update order seen j s = if n ≤ j then some final else none) ∧
      ∀ j, follow order j s = if n ≤ j then some p else none := by
  obtain ⟨p, out, good⟩ := witness ok
  have stop : stopped s = true := by rw [recover s p out]; rfl
  refine ⟨0, p, seen, Nat.zero_le _, good, ?_, ?_⟩
  · intro j
    rw [if_pos (Nat.zero_le j)]
    cases j with
    | zero => rw [record, out]; rfl
    | succ => rw [record, if_pos stop, out]; rfl
  · intro j
    rw [if_pos (Nat.zero_le j)]
    cases j with
    | zero => exact out
    | succ => rw [follow_succ, if_pos stop, out]

/-- A successful finite certificate applies to every infinite stream
    of priorities. It identifies the first exit even if the evaluator
    is run again with a smaller or larger budget. -/
theorem sound (order : Order)
    (ok : safeWith update accept seen k s = true) :
    ∃ n p final, n ≤ k ∧ accept final p n = true ∧
      (∀ j, record update order seen j s = if n ≤ j then some final else none) ∧
      ∀ j, follow order j s = if n ≤ j then some p else none := by
  induction k generalizing accept seen order s with
  | zero => exact already update order 0 ok
  | succ k ih =>
    rw [safeWith] at ok
    by_cases stop : stopped s = true
    · rw [if_pos stop] at ok
      exact already update order (k + 1) ok
    rw [if_neg stop] at ok
    obtain ⟨t, step, next⟩ := witness (choose ok (order 0))
    obtain ⟨n, p, last, bound, test, log, run⟩ := ih (fun j => order (j + 1)) next
    refine ⟨n + 1, p, last, Nat.succ_le_succ bound, test, ?_, ?_⟩
    · refine later ?_ ?_ log
      · rw [record, pending stop]; rfl
      · intro j
        rw [record, if_neg stop, step]; rfl
    · refine later (pending stop) ?_ run
      intro j
      rw [follow_succ, if_neg stop, step]; rfl

/-! ## Counting contacts

A waiting helper has finished. One at H owes one turn. One at X owes
that turn and a sorting contact. This is the only unfinished work that
can cross a call boundary. -/

def debt : ReturnStage → Nat
  | .waiting => 0
  | .resetting => 1
  | .sorting => 2

/-- S uses D and an arm sorter. Each release on T contributes five
    contacts (barrel, two sorts, two turns). The first also visits
    D and one arm sorter. -/
def cost (line : Bool) : Nat := if line then 12 else 2

/-! ## Which marble writes?

The right final bit alone could conceal three flips. Record the releases
and data contacts in order, including the actual arm taken. -/

inductive Contact where
  | tip
  | flip (who : Marble) (right : Bool)
  deriving DecidableEq, Repr

/-- A release sends both marbles from B to X. A data contact sends one
    marble from the mouth of D to an arm. Log the arm actually taken. -/
def listen (w : List Contact) (s t : Room) : List Contact :=
  match s.control, s.helper, t.control, t.helper with
  | .barrel, .barrel, .sorter, .sorter => w ++ [.tip]
  | .mouth, _, .arm right, _ => w ++ [.flip .control right]
  | _, .mouth, _, .arm right => w ++ [.flip .helper right]
  | _, _, _, _ => w

/-- The through call hides the branch from the control marble. The
    helper nevertheless takes the very arm the control would have taken. -/
def itinerary (line b : Bool) : List Contact :=
  if line then [.tip, .flip .helper b, .tip] else [.flip .control b]

/-- Check the itinerary, output, new bit and event count together.
    Kernel reduction explores both priorities at each fork from the
    twelve roots (two requests, two data bits, three return stages). -/
theorem check (line b : Bool) (r : ReturnStage) :
    safeWith listen (fun w p n => decide (
      w = itinerary line b ∧ p.channel = answer line b ∧ p.bit = !b ∧
      n + debt p.stage = cost line + debt r)) [] 14 (start line b r) = true := by
  cases line <;> cases b <;> cases r <;> decide

/-- The log and the receipt become available at precisely the same first
    exit. In particular, the through call flips D once, by the helper,
    strictly between the two releases of the same barrel. -/
theorem meetings (line b : Bool) (r : ReturnStage) (order : Order) :
    ∃ n p, n ≤ 14 ∧ n + debt p = cost line + debt r ∧
      (∀ j, record listen order [] j (start line b r) =
        if n ≤ j then some (itinerary line b) else none) ∧
      ∀ j, follow order j (start line b r) =
        if n ≤ j then some ⟨answer line b, !b, p⟩ else none := by
  obtain ⟨n, ⟨_, _, p⟩, _, bound, accepted, log, run⟩ := sound order (check line b r)
  obtain ⟨rfl, rfl, rfl, balance⟩ := of_decide_eq_true accepted
  exact ⟨n, p, bound, balance, log, run⟩

/-- The network needs only the receipt at first exit. It keeps the
    actual return stage, even when a helper has yet to turn H. -/
theorem relay (line b : Bool) (r : ReturnStage) (order : Order) :
    ∃ p, follow order 14 (start line b r) = some ⟨answer line b, !b, p⟩ := by
  obtain ⟨_, p, within, _, _, out⟩ := meetings line b r order
  exact ⟨p, (out 14).trans (if_pos within)⟩

/-! ## Immediate reuse -/

/-- Immediate reuse retains the actual receipt of each call, including
    its unfinished return. The budget counts only up to each first exit. -/
inductive Reuse : Bool → ReturnStage → List (Bool × Order) → Nat → ReturnStage → Prop
  | nil (b r) : Reuse b r [] 0 r
  | cons {b r line order n} {p : Receipt} {calls m q}
      (first : ∀ j, follow order j (start line b r) = if n ≤ j then some p else none)
      (rest : Reuse p.bit p.stage calls m q) :
      Reuse b r ((line, order) :: calls) (n + m) q

/-- Only the two endpoints matter. With the final return included,
    a sequence begun at rest costs two events per S and twelve per T. -/
theorem reuse_cost (calls : List (Bool × Order)) (b : Bool) (r : ReturnStage) :
    ∃ n p, Reuse b r calls n p ∧
      n + debt p = (calls.map (fun c => cost c.1)).sum + debt r := by
  induction calls generalizing b r with
  | nil => exact ⟨0, r, .nil b r, rfl⟩
  | cons call calls ih =>
    obtain ⟨line, order⟩ := call
    obtain ⟨n, p, _, first, _, run⟩ := meetings line b r order
    obtain ⟨m, q, rest, tail⟩ := ih (!b) p
    refine ⟨n + m, q, .cons run rest, ?_⟩
    let budget := (calls.map (fun c => cost c.1)).sum
    rw [List.map_cons, List.sum_cons]
    calc
      n + m + debt q = n + (budget + debt p) := by rw [Nat.add_assoc, tail]
      _ = n + debt p + budget := by rw [Nat.add_comm budget, Nat.add_assoc]
      _ = cost line + budget + debt r := by rw [first, Nat.add_right_comm]

#print axioms direction
#print axioms recover
#print axioms sound
#print axioms check
#print axioms meetings
#print axioms relay
#print axioms reuse_cost
end MarbleRelay.OneBarrel
