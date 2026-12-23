import Lean

/-!
# Pitt (2021 preprint, 2023 journal), Turing Tumble is Turing-Complete

The primitive here is the geared bit in §2.1: a marble reads its OLD
value, leaves through the opposite physical direction, and flips the
entire gear chain. Logical output names use the crossover convention of
§2.2. This file formalizes that ideal operation, not contact dynamics.
-/
namespace PriorArt.Pitt

inductive Side where
  | left | right
  deriving DecidableEq, Repr

/-- A connected gear chain has one Boolean degree of freedom. Each encounter
    with any gear bit on the chain flips that shared value. -/
def visit (b : Bool) : Side × Bool :=
  (if b then .left else .right, !b)

/-- A visit is destructive; two encounters restore the value. -/
theorem visit_twice (b : Bool) : (visit (visit b).2).2 = b := by
  cases b <;> rfl

/-- Which gear-bit branch was traversed? The crossover translates the
    physical exit direction into the old Boolean value. -/
def decoded (s : Side) : Bool :=
  match s with
  | .left => true
  | .right => false

theorem visit_decodes_old (b : Bool) : decoded (visit b).1 = b := by
  cases b <;> rfl

/-- Trace at the shared chain, including the initial state. The first branch
    chooses whether to enter a second connected gear bit or bypass it. -/
def readTrace (b : Bool) : List Bool :=
  [b, (visit b).2, (visit (visit b).2).2]

def writeTrace (target b : Bool) : List Bool :=
  let first := visit b
  if decoded first.1 == target then
    [b, first.2, (visit first.2).2]
  else
    [b, first.2]

/-- The §2.2 non-destructive read uses three gear-bit sites: first branch,
    plus a distinct restoration visit on either branch. -/
def read (b : Bool) : Bool × Bool :=
  (decoded (visit b).1, (visit (visit b).2).2)

/-- The §2.2 Write-0 / Write-1 branch uses a second contact exactly when
    the OLD bit already equaled the desired target. -/
def write (target b : Bool) : Bool × Bool :=
  let first := visit b
  let last := if decoded first.1 == target then (visit first.2).2 else first.2
  (decoded first.1, last)

theorem read_contract (b : Bool) : read b = (b, b) := by
  cases b <;> rfl

theorem write_contract (target b : Bool) : write target b = (b, target) := by
  cases target <;> cases b <;> rfl

/-- The Ignore gadget merges both read exits, without replacing the gear
    operation by an identity before its contract is proved. -/
def ignore (b : Bool) : Bool := (read b).2

theorem ignore_contract (b : Bool) : ignore b = b := by
  simp [ignore, read_contract]

/-- Cutting either restoration path breaks the read contract for that
    input: observing the first exit alone leaves the bit complemented. -/
theorem cut_restoration (b : Bool) : (visit b).2 ≠ b := by
  cases b <;> decide

/-- A common tape value at a selected gear chain index. The different gear
    sites are aliases, not duplicated independent variables. -/
def setBit (bits : Nat → Bool) (i : Nat) (target : Bool) : Nat → Bool :=
  fun j => if i = j then (write target (bits j)).2 else bits j

theorem setBit_at (bits : Nat → Bool) (i : Nat) (target : Bool) :
    setBit bits i target i = target := by
  simp [setBit, write_contract]

theorem setBit_elsewhere (bits : Nat → Bool) {i j : Nat} (target : Bool)
    (different : i ≠ j) : setBit bits i target j = bits j := by
  simp [setBit, different]

/-- Marker family encoding the unique active head (or state). -/
def oneHot (active : Nat) : Nat → Bool :=
  fun j => decide (j = active)

theorem oneHot_unique (i : Nat) : ∀ j, oneHot i j = true ↔ j = i := by
  intro j
  simp [oneHot]

/-- Source §4/§5 p-h gear chain: p(j+1) is literally a geared alias of h(j).
    There is no operation here that can edit a second, separate p copy. -/
def previousMarker (h : Nat → Bool) (j : Nat) : Bool :=
  match j with
  | 0 => false
  | k + 1 => h k

theorem previous_alias (h : Nat → Bool) (j : Nat) :
    previousMarker h (j + 1) = h j := rfl

/-- Changing the head performs precisely two local writes. Their intermediate
    state has no active marker when the previous head is cleared. -/
def changeHead (h : Nat → Bool) (origin dest : Nat) : Nat → Bool :=
  setBit (setBit h origin false) dest true

theorem clear_old_head (i : Nat) :
    setBit (oneHot i) i false = fun _ => false := by
  funext j
  by_cases same : i = j
  · subst j; simp [setBit_at]
  · have rev : j ≠ i := Ne.symm same
    simp [setBit, same, oneHot, rev]

theorem changeHead_contract (i j : Nat) :
    changeHead (oneHot i) i j = oneHot j := by
  unfold changeHead
  rw [clear_old_head]
  funext k
  by_cases same : j = k
  · subst k; simp [setBit_at, oneHot]
  · have rev : k ≠ j := Ne.symm same
    simp [setBit, same, oneHot, rev]


/-- The vertical query/compute bus never branches until it finds the active
    h marker. Each inspected marker is read nondestructively; skipped rows
    have Ignore gadgets. Fuel is an explicit finite prefix, not an oracle. -/
def scan (bits : Nat → Bool) (start : Nat) : Nat → Option Nat
  | 0 => none
  | n + 1 =>
    if (read (bits start)).1 then some start
    else scan bits (start + 1) n

theorem scan_oneHot (start distance fuel : Nat) (enough : distance < fuel) :
    scan (oneHot (start + distance)) start fuel = some (start + distance) := by
  induction distance generalizing start fuel with
  | zero =>
      cases fuel with
      | zero => omega
      | succ n => simp [scan, oneHot, read_contract]
  | succ d ih =>
      cases fuel with
      | zero => omega
      | succ n =>
          have ne : start ≠ start + (d + 1) := by omega
          have same : start + (d + 1) = (start + 1) + d := by omega
          simp only [scan, read_contract, oneHot, ne, decide_false, Bool.false_eq_true,
            if_false]
          rw [same]
          exact ih (start + 1) n (by omega)

theorem scan_from_zero (active fuel : Nat) (enough : active < fuel) :
    scan (oneHot active) 0 fuel = some active := by
  simpa using scan_oneHot 0 active fuel enough

/-- Destructive STM tree scan. A traversed row flips; the branch depends
    on its OLD state. The returned row state records those flips. -/
def destructiveScan (bits : Nat → Bool) (start : Nat) : Nat → Option Nat × (Nat → Bool)
  | 0 => (none, bits)
  | n + 1 =>
    let encounter := visit (bits start)
    let after := fun j => if start = j then encounter.2 else bits j
    if decoded encounter.1 then (some start, after)
    else destructiveScan after (start + 1) n

/-- The traversed state rows do not alter untouched future rows; therefore
    destructive and nondestructive scanning select the same exit. -/
theorem scan_congr_suffix (a b : Nat → Bool) (start fuel : Nat)
    (same : ∀ j, start ≤ j → a j = b j) :
    scan a start fuel = scan b start fuel := by
  induction fuel generalizing start with
  | zero => rfl
  | succ n ih =>
    simp only [scan, read_contract, same start (by omega)]
    rw [ih (start + 1) (fun j h => same j (by omega))]

theorem destructiveScan_branch (bits : Nat → Bool) (start fuel : Nat) :
    (destructiveScan bits start fuel).1 = scan bits start fuel := by
  induction fuel generalizing bits start with
  | zero => rfl
  | succ n ih =>
      simp only [destructiveScan, scan, read_contract, visit_decodes_old]
      split
      · rfl
      · rw [ih]
        exact scan_congr_suffix _ _ (start + 1) n (by
          intro j h; simp [show start ≠ j by omega])

theorem destructiveScan_frame (bits : Nat → Bool) (start fuel j : Nat)
    (outside : start + fuel ≤ j) :
    (destructiveScan bits start fuel).2 j = bits j := by
  induction fuel generalizing start bits with
  | zero => rfl
  | succ n ih =>
      simp only [destructiveScan]
      split
      · simp [show start ≠ j by omega]
      · rw [ih _ _ (by omega)]
        simp [show start ≠ j by omega]

/-- Figure 2's C-shaped write chains are traversed in reverse row order.
    Every write is the local Write-0 / Write-1 gadget proved above. -/
def rewriteRows (target : Nat) : Nat → (Nat → Bool) → Nat → Bool
  | 0, rows => rows
  | n + 1, rows => rewriteRows target n (setBit rows n (decide (n = target)))

theorem rewriteRows_frame (target n j : Nat) (rows : Nat → Bool) (outside : n ≤ j) :
    rewriteRows target n rows j = rows j := by
  induction n generalizing rows with
  | zero => rfl
  | succ n ih =>
      simp only [rewriteRows]
      rw [ih _ (by omega)]
      exact setBit_elsewhere rows _ (by omega)

theorem rewriteRows_at (target n j : Nat) (rows : Nat → Bool) (inside : j < n) :
    rewriteRows target n rows j = decide (j = target) := by
  induction n generalizing rows with
  | zero => omega
  | succ n ih =>
      simp only [rewriteRows]
      by_cases h : j < n
      · exact ih _ h
      · have hj : j = n := by omega
        subst j
        rw [rewriteRows_frame _ _ _ _ (by omega), setBit_at]

theorem rewriteRows_contract (target old n : Nat) (ht : target < n) (ho : old < n) :
    rewriteRows target n (oneHot old) = oneHot target := by
  funext j
  by_cases h : j < n
  · exact rewriteRows_at target n j _ h
  · rw [rewriteRows_frame _ _ _ _ (by omega)]
    have jold : j ≠ old := by omega
    have jt : j ≠ target := by omega
    simp [oneHot, jold, jt]

/-- Full STM writes erase the temporary destructive-read state, as Pitt
    explains in Figure 3. Only rows inside the configured finite control
    are touched, and all are set exactly once. -/
theorem destructive_rewrite_contract (old target n : Nat) (ht : target < n) (ho : old < n) :
    rewriteRows target n (destructiveScan (oneHot old) 0 n).2 = oneHot target := by
  funext j
  by_cases h : j < n
  · exact rewriteRows_at target n j _ h
  · rw [rewriteRows_frame _ _ _ _ (by omega), destructiveScan_frame _ _ _ _ (by omega)]
    have jold : j ≠ old := by omega
    have jt : j ≠ target := by omega
    simp [oneHot, jold, jt]

inductive Direction where
  | left | right
  deriving DecidableEq, Repr

structure Instruction where
  next : Nat
  symbol : Bool
  direction : Direction
  deriving DecidableEq, Repr

/-- A finite transition table, represented by a function for this model.
    None is the designated halt at the STM interceptor. -/
abbrev Machine := Nat → Bool → Option Instruction

def neighbor (h : Nat) (d : Direction) : Option Nat :=
  match d with
  | .left => match h with
    | 0 => none
    | k + 1 => some k
  | .right => some (h + 1)

/-- Independent source-machine configuration and extensional tape update. -/
structure Configuration where
  state : Nat
  head : Nat
  tape : Nat → Bool

def sourceTapeWrite (t : Nat → Bool) (i : Nat) (symbol : Bool) : Nat → Bool :=
  fun j => if j = i then symbol else t j

theorem tape_write_correspondence (t : Nat → Bool) (i : Nat) (symbol : Bool) :
    setBit t i symbol = sourceTapeWrite t i symbol := by
  funext j
  by_cases same : i = j
  · subst j; simp [sourceTapeWrite, setBit_at]
  · simp [sourceTapeWrite, setBit, same, Ne.symm same]

def sourceStep (m : Machine) (c : Configuration) : Option Configuration := do
  let action ← m c.state (c.tape c.head)
  let head ← neighbor c.head action.direction
  return ⟨action.next, head, sourceTapeWrite c.tape c.head action.symbol⟩

/-- Only the physical marker families and symbol chains are retained.
    Neither a numeric head position nor numeric state is stored separately. -/
structure Board where
  q : Nat → Bool
  h : Nat → Bool
  symbols : Nat → Bool

def encode (c : Configuration) : Board :=
  ⟨oneHot c.state, oneHot c.head, c.tape⟩

/-- First (Q) marble: scan the h row and read S nondestructively.
    The branch triggers the corresponding 0 or 1 hopper. -/
def queryBall (cells : Nat) (b : Board) : Option Bool := do
  let h ← scan b.h 0 cells
  return (read (b.symbols h)).1

theorem queryBall_correct (cells : Nat) (c : Configuration) (fits : c.head < cells) :
    queryBall cells (encode c) = some (c.tape c.head) := by
  simp [queryBall, encode, scan_from_zero _ _ fits, read_contract]

inductive BallResult where
  | next (board : Board)
  | halt
  | boundaryCrash
  | capacity
  | noMarker

/-- Second marble: the Boolean hopper choice selects one STM tree.
    Scan the active Q row, rewrite every Q row in reverse order, choose
    one of four router tracks, then find the active h row on that bus.
    A left move writes p, the previous cell's h alias; a right move
    reaches the next cell's h directly. -/
def computeBall (m : Machine) (rows cells : Nat) (b : Board) (symbol : Bool) : BallResult :=
  let stm := destructiveScan b.q 0 rows
  match stm.1 with
  | none => .noMarker
  | some q =>
      match m q symbol with
      | none => .halt
      | some action =>
          let updatedQ := rewriteRows action.next rows stm.2
          match scan b.h 0 cells with
          | none => .noMarker
          | some h =>
              let updatedSymbols := setBit b.symbols h action.symbol
              match neighbor h action.direction with
              | none => .boundaryCrash
              | some dest =>
                  if dest < cells then
                    .next ⟨updatedQ, changeHead b.h h dest, updatedSymbols⟩
                  else .capacity

/-- One complete query/compute pair, with no oracle selecting the active
    state or the active cell. -/
def pair (m : Machine) (rows cells : Nat) (b : Board) : BallResult :=
  match queryBall cells b with
  | none => .noMarker
  | some symbol => computeBall m rows cells b symbol

/-- Theorem 5.4's local induction step. State selection uses the one-hot row;
    tape selection uses the vertical bus. Both markers and all symbols
    agree with the independent source configuration after the pair. -/
theorem pair_correct (m : Machine) (rows cells : Nat) (c : Configuration)
    (action : Instruction) (dest : Nat)
    (qfits : c.state < rows) (hfits : c.head < cells)
    (nextfits : action.next < rows) (destfits : dest < cells)
    (transition : m c.state (c.tape c.head) = some action)
    (move : neighbor c.head action.direction = some dest) :
    pair m rows cells (encode c) =
      .next (encode ⟨action.next, dest, sourceTapeWrite c.tape c.head action.symbol⟩) := by
  unfold pair
  rw [queryBall_correct cells c hfits]
  simp [computeBall, encode,
    destructiveScan_branch, scan_from_zero _ _ qfits, transition, scan_from_zero _ _ hfits, move,
    destfits, destructive_rewrite_contract _ _ _ nextfits qfits,
    changeHead_contract, tape_write_correspondence]

theorem pair_halts (m : Machine) (rows cells : Nat) (c : Configuration)
    (qfits : c.state < rows) (hfits : c.head < cells)
    (halted : m c.state (c.tape c.head) = none) :
    pair m rows cells (encode c) = .halt := by
  unfold pair
  rw [queryBall_correct cells c hfits]
  simp [computeBall, encode,
    destructiveScan_branch, scan_from_zero _ _ qfits, halted]

theorem pair_boundary_left (m : Machine) (rows cells : Nat) (c : Configuration)
    (action : Instruction) (qfits : c.state < rows) (hfits : c.head < cells)
    (transition : m c.state (c.tape c.head) = some action)
    (move : neighbor c.head action.direction = none) :
    pair m rows cells (encode c) = .boundaryCrash := by
  unfold pair
  rw [queryBall_correct cells c hfits]
  simp [computeBall, encode,
    destructiveScan_branch, scan_from_zero _ _ qfits, transition, scan_from_zero _ _ hfits, move]

/-- Finite board exhaustion is a distinct outcome from an invalid left move. -/
theorem pair_capacity (m : Machine) (rows cells : Nat) (c : Configuration)
    (action : Instruction) (dest : Nat) (qfits : c.state < rows) (hfits : c.head < cells)
    (transition : m c.state (c.tape c.head) = some action)
    (move : neighbor c.head action.direction = some dest) (exhausted : cells ≤ dest) :
    pair m rows cells (encode c) = .capacity := by
  unfold pair
  rw [queryBall_correct cells c hfits]
  simp [computeBall, encode, destructiveScan_branch, scan_from_zero _ _ qfits,
    transition, scan_from_zero _ _ hfits, move, show ¬ dest < cells by omega]

/-- A source path consisting only of successful transitions in the
    chosen finite prefix. Boundary and halt cases are separate. -/
inductive SourcePath (m : Machine) (rows cells : Nat) : Nat → Configuration → Configuration → Prop where
  | nil (c : Configuration) : SourcePath m rows cells 0 c c
  | cons (c : Configuration) (action : Instruction) (dest steps : Nat)
      (last : Configuration)
      (qfits : c.state < rows) (hfits : c.head < cells)
      (nextfits : action.next < rows) (destfits : dest < cells)
      (transition : m c.state (c.tape c.head) = some action)
      (move : neighbor c.head action.direction = some dest)
      (tail : SourcePath m rows cells steps
        ⟨action.next, dest, sourceTapeWrite c.tape c.head action.symbol⟩ last) :
      SourcePath m rows cells (steps + 1) c last

/-- A board path counting completed Q/compute pairs, not polling balls
    or primitive gear contacts. -/
inductive BoardPath (m : Machine) (rows cells : Nat) : Nat → Board → Board → Prop where
  | nil (b : Board) : BoardPath m rows cells 0 b b
  | cons (b next last : Board) (steps : Nat)
      (step : pair m rows cells b = .next next)
      (tail : BoardPath m rows cells steps next last) :
      BoardPath m rows cells (steps + 1) b last

/-- Theorem 5.4 induction for every successful finite source prefix: the
    observed board after 2*n balls stores exactly the source state and tape
    after n source transitions. -/
theorem finite_prefix (m : Machine) (rows cells steps : Nat)
    (first last : Configuration)
    (boundedPath : SourcePath m rows cells steps first last) :
    BoardPath m rows cells steps (encode first) (encode last) := by
  induction boundedPath with
  | nil c => exact .nil _
  | cons c action dest steps last qfits hfits nextfits destfits transition move tail ih =>
      exact .cons _ _ _ _ (pair_correct m rows cells c action dest qfits hfits nextfits
        destfits transition move) ih

/-- Arbitrary finite source prefixes have finite row/cell bounds. This is
    independent of board fabrication or the communication implementation. -/
inductive UnboundedPath (m : Machine) : Nat → Configuration → Configuration → Prop where
  | nil (c : Configuration) : UnboundedPath m 0 c c
  | cons (c : Configuration) (action : Instruction) (dest steps : Nat)
      (last : Configuration)
      (transition : m c.state (c.tape c.head) = some action)
      (move : neighbor c.head action.direction = some dest)
      (tail : UnboundedPath m steps
        ⟨action.next, dest, sourceTapeWrite c.tape c.head action.symbol⟩ last) :
      UnboundedPath m (steps + 1) c last

theorem sourcePath_extend (m : Machine) {rows cells moreRows moreCells steps : Nat}
    (first last : Configuration)
    (boundedPath : SourcePath m rows cells steps first last)
    (rp : rows ≤ moreRows) (cp : cells ≤ moreCells) :
    SourcePath m moreRows moreCells steps first last := by
  induction boundedPath with
  | nil c => exact .nil c
  | cons c action dest steps last qfits hfits nextfits destfits transition move tail ih =>
      exact .cons c action dest steps last (by omega) (by omega) (by omega) (by omega)
        transition move ih

theorem finite_capacity (m : Machine) (steps : Nat) (first last : Configuration)
    (path : UnboundedPath m steps first last) :
    ∃ rows cells, SourcePath m rows cells steps first last := by
  induction path with
  | nil c => exact ⟨1, 1, .nil c⟩
  | cons c action dest steps last transition move tail ih =>
      obtain ⟨rows, cells, boundedTail⟩ := ih
      let moreRows := max rows (max c.state action.next + 1)
      let moreCells := max cells (max c.head dest + 1)
      refine ⟨moreRows, moreCells, ?_⟩
      apply SourcePath.cons c action dest steps last
      · dsimp [moreRows]; omega
      · dsimp [moreCells]; omega
      · dsimp [moreRows]; omega
      · dsimp [moreCells]; omega
      · exact transition
      · exact move
      · exact sourcePath_extend m _ _ boundedTail (by dsimp [moreRows]; omega)
          (by dsimp [moreCells]; omega)

theorem every_finite_run (m : Machine) (steps : Nat) (first last : Configuration)
    (path : UnboundedPath m steps first last) :
    ∃ rows cells, BoardPath m rows cells steps (encode first) (encode last) := by
  obtain ⟨rows, cells, boundedPath⟩ := finite_capacity m steps first last path
  exact ⟨rows, cells, finite_prefix m rows cells steps first last boundedPath⟩

/-- Fixed finite control table: the two STM trees have one output branch
    per admissible state. This is an explicit finite inscription of the
    transition table, not a source-state callback during operation. -/
abbrev TransitionRow := Option Instruction × Option Instruction

def compileTable (m : Machine) (rows : Nat) : List TransitionRow :=
  List.ofFn fun (i : Fin rows) => (m i false, m i true)

def tableLookup (table : List TransitionRow) : Machine :=
  fun q b =>
    match table[q]? with
    | none => none
    | some row => if b then row.2 else row.1

theorem tableLookup_compile (m : Machine) (rows q : Nat) (b : Bool) (fits : q < rows) :
    tableLookup (compileTable m rows) q b = m q b := by
  cases b <;> simp [tableLookup, compileTable, fits]

/-- A finite compiled transition table can be used in place of the source
    function in the checked simulation step. -/
theorem compiled_pair_correct (m : Machine) (rows cells : Nat) (c : Configuration)
    (action : Instruction) (dest : Nat)
    (qfits : c.state < rows) (hfits : c.head < cells)
    (nextfits : action.next < rows) (destfits : dest < cells)
    (transition : m c.state (c.tape c.head) = some action)
    (move : neighbor c.head action.direction = some dest) :
    pair (tableLookup (compileTable m rows)) rows cells (encode c) =
      .next (encode ⟨action.next, dest, sourceTapeWrite c.tape c.head action.symbol⟩) := by
  apply pair_correct _ _ _ _ _ _ qfits hfits nextfits destfits _ move
  rw [tableLookup_compile _ _ _ _ qfits]
  exact transition

/-- Figure 11 of §6: each query-ladder rung retains readiness r and data c.
    No single gear chain joins all r or c copies; each rung may transfer to
    its immediate predecessor only. -/
structure Ladder where
  ready : Nat → Bool
  payload : Nat → Bool

inductive ClimbResult where
  | next (ladder : Ladder)
  | received (data : Bool)
  | noSignal

/-- One descending climbing ball finds the unique ready rung. It clears r,
    reads c, writes c to the preceding rung, and sets that preceding r.
    Arrival at the top is modelled separately, since no higher rung exists. -/
def climb (fuel : Nat) (l : Ladder) : ClimbResult :=
  match scan l.ready 0 fuel with
  | none => .noSignal
  | some 0 => .received (read (l.payload 0)).1
  | some (k + 1) =>
      let b := (read (l.payload (k + 1))).1
      .next ⟨changeHead l.ready (k + 1) k, setBit l.payload k b⟩

theorem climb_one (fuel k : Nat) (bits : Nat → Bool) (fits : k + 1 < fuel) :
    climb fuel ⟨oneHot (k + 1), bits⟩ =
      .next ⟨oneHot k, setBit bits k (bits (k + 1))⟩ := by
  simp [climb, scan_from_zero _ _ fits, changeHead_contract, read_contract]

theorem climb_top (fuel : Nat) (bits : Nat → Bool) (fits : 0 < fuel) :
    climb fuel ⟨oneHot 0, bits⟩ = .received (bits 0) := by
  simp [climb, scan_from_zero _ _ fits, read_contract]

/-- Repeated climbing balls (one descent per rung), holding an arrived
    message stable on an explicit received result. -/
def climbUntil (fuel : Nat) : Nat → Ladder → ClimbResult
  | 0, ladder => .next ladder
  | n + 1, ladder =>
      match climb fuel ladder with
      | .next next => climbUntil fuel n next
      | .received b => .received b
      | .noSignal => .noSignal

theorem ladder_delivery (fuel k : Nat) (bits : Nat → Bool) (fits : k < fuel) :
    climbUntil fuel (k + 1) ⟨oneHot k, bits⟩ = .received (bits k) := by
  induction k generalizing bits with
  | zero =>
      simp [climbUntil, climb_top _ _ fits]
  | succ k ih =>
      rw [show k.succ + 1 = Nat.succ (k + 1) by omega, climbUntil, climb_one _ _ _ fits]
      change climbUntil fuel (k + 1) ⟨oneHot k, setBit bits k (bits (k + 1))⟩ = .received (bits (k + 1))
      rw [ih _ (by omega), setBit_at]

#print axioms visit_twice
#print axioms read_contract
#print axioms write_contract
#print axioms cut_restoration
#print axioms destructiveScan_branch
#print axioms destructive_rewrite_contract
#print axioms pair_correct
#print axioms pair_halts
#print axioms pair_boundary_left
#print axioms pair_capacity
#print axioms finite_prefix
#print axioms every_finite_run
#print axioms compiled_pair_correct
#print axioms ladder_delivery

end PriorArt.Pitt
