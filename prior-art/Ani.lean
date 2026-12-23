import Std

/-!
# Ani–Demaine–Hendrickson–Lynch: deterministic input/output gadgets

Source: *Trains, Games, and Complexity*, arXiv:2005.03192v2,
§2.3.4, Theorem 2.9, Figures 21–22. This file checks the construction
at the switch/set-up/set-down basis. The many independently addressed
set lines on a basis switch are the edge-expanded interface, not
assumed to be a single two-entrance Fig. 3(e) primitive.
-/
namespace PriorArt.Ani

/-- At this level a physical bit is a switch with a nonmutating read,
    a set-up entrance and a set-down entrance (Fig. 3(b)). -/
inductive Entry where
  | read | setUp | setDown
  deriving DecidableEq, Repr

inductive Exit where
  | branch (old : Bool) | up | down
  deriving DecidableEq, Repr

def visit (b : Bool) : Entry → Exit × Bool
  | .read => (.branch b, b)
  | .setUp => (.up, true)
  | .setDown => (.down, false)

/-! Figure 9. The duplicated central tunnel may be any one-output
    transition; its return never tests the caller outside the gadget. -/
namespace Fig9

inductive Caller where | a | b
  deriving DecidableEq, Repr
inductive Node where
  | setA | setB | tunnel | branch | exit (c : Caller)
  deriving DecidableEq, Repr
abbrev State (X : Type) := Node × Bool × X

def start (c : Caller) (aux : Bool) (x : X) : State X :=
  (match c with | .a => .setA | .b => .setB, aux, x)

/-- Every step executes the named basis entrance and follows its output.
    The tunnel is a parameter because Figure 9 places this wrapper around
    a pre-existing one-output transition. -/
def advance (f : X → X) : State X → Option (State X)
  | (.setA, b, x) => some (.tunnel, (visit b .setDown).2, x)
  | (.setB, b, x) => some (.tunnel, (visit b .setUp).2, x)
  | (.tunnel, b, x) => some (.branch, b, f x)
  | (.branch, b, x) => some (.exit (if b then .b else .a), (visit b .read).2, x)
  | (.exit _, _, _) => none

def run (f : X → X) : Nat → State X → Option (State X)
  | 0, s => some s
  | n+1, s => (advance f s).bind (run f n)

def mark : Caller → Bool | .a => false | .b => true

theorem correct (f : X → X) (c : Caller) (b : Bool) (x : X) :
    run f 3 (start c b x) = some (.exit c, mark c, f x) := by
  cases c <;> rfl

/-- No intermediate point exits, and the setter changes only the
    auxiliary, never the payload. The auxiliary need not reset because
    either next caller deliberately overwrites it. -/
theorem internal (f : X → X) (c : Caller) (b : Bool) (x : X) :
    run f 1 (start c b x) = some (.tunnel, mark c, x) ∧
    run f 2 (start c b x) = some (.branch, mark c, f x) := by
  cases c <;> exact ⟨rfl,rfl⟩

#print axioms correct
#print axioms internal
end Fig9

/-! Figures 13–14, at the independently addressed toggle-line interface. -/
namespace Fig13

inductive Site where | first | second | third
  deriving DecidableEq, Repr
inductive Route where | line (caller : Site) | branch (caller : Site)
  deriving DecidableEq, Repr
inductive Node where
  | atSite (r : Route) (s : Site) (oldOutlet : Option Bool)
  | exit (r : Route) (oldOutlet : Option Bool)
  deriving DecidableEq, Repr

/-- Three separately retained bits, not one shared variable in the evaluator. -/
structure Bits where
  first : Bool
  second : Bool
  third : Bool
  deriving DecidableEq, Repr

def ready (b : Bool) : Bits := ⟨b,b,b⟩

def bit (bs : Bits) : Site → Bool
  | .first => bs.first | .second => bs.second | .third => bs.third

def flip (bs : Bits) : Site → Bits
  | .first => {bs with first := !bs.first}
  | .second => {bs with second := !bs.second}
  | .third => {bs with third := !bs.third}

abbrev State := Node × Bits

def start (r : Route) (b : Bool) : State := (.atSite r .first none, ready b)

/-- Follow one physical toggle entrance. The oldOutlet field is only a
    name for distinct wires after a branch has taken place. Before then
    it is absent. It is never used to choose an outlet at another switch. -/
def advance : State → Option State
  | (.atSite r s oldOutlet, bs) =>
    let outlet := match r with
      | .line _ => oldOutlet
      | .branch caller => if caller == s then some (bit bs s) else oldOutlet
    let next := match s with
      | .first => Node.atSite r .second outlet
      | .second => Node.atSite r .third outlet
      | .third => Node.exit r outlet
    some (next, flip bs s)
  | (.exit _ _, _) => none

def run : Nat → State → Option State
  | 0, s => some s
  | n+1, s => (advance s).bind (run n)

def result (r : Route) (b : Bool) : State :=
  (.exit r (match r with | .line _ => none | .branch _ => some b), ready !b)

/-- Every external route toggles each stored bit exactly once; the
    externally selected branching route returns its old state. -/
theorem correct (r : Route) (b : Bool) : run 3 (start r b) = some (result r b) := by
  cases r <;> rename_i site <;> cases site <;> cases b <;> rfl

theorem internal (r : Route) (b : Bool) :
    (∃ out bs, run 1 (start r b) = some (.atSite r .second out,bs)) ∧
    (∃ out bs, run 2 (start r b) = some (.atSite r .third out,bs)) := by
  cases r <;> rename_i site <;> cases site <;> cases b <;>
    exact ⟨⟨_,_,rfl⟩,⟨_,_,rfl⟩⟩

/-- There are three external line paths, one per not-yet-taken branch,
    two per earlier branch, and one local branching entrance. The
    count of line entrances is therefore 5, 6, 7 in source order. -/
def lineCount : Site → Nat
  | .first => 3+2
  | .second => 3+1+2
  | .third => 3+2+2

theorem lineCounts : lineCount .first = 5 ∧ lineCount .second = 6 ∧
    lineCount .third = 7 := ⟨rfl,rfl,rfl⟩

#print axioms correct
#print axioms internal
#print axioms lineCounts
end Fig13

namespace Fig14

/-- The three public operations use independent Fig. 13 route pairs:
    read uses the first pair, set-up the second, set-down the third. -/
def site : Entry → Fig13.Site
  | .read => .first | .setUp => .second | .setDown => .third

inductive Stage where
  | lineBeforeRead
  | branch (e : Entry)
  | restore (e : Entry)
  | exit (e : Exit)
  deriving DecidableEq, Repr

abbrev State := Stage × Bool

def start (e : Entry) (b : Bool) : State :=
  (match e with | .read => .lineBeforeRead | _ => .branch e, b)

/-- One transition is a complete Fig. 13 route. For a read, first
    cross a blind line, then a branching route; relabel the two outlets
    to report the bit from before either flip. For a setter, branch and
    take the restore line precisely when the first flip is unwanted.
    A separate route label encodes each such fixed destination. -/
def advance : State → Option State
  | (.lineBeforeRead,b) => some (.branch .read,!b)
  | (.branch .read,b) => some (.exit (.branch !b),!b)
  | (.branch .setUp,b) =>
    some (if b then .restore .setUp else .exit .up,!b)
  | (.branch .setDown,b) =>
    some (if b then .exit .down else .restore .setDown,!b)
  | (.restore .setUp,b) => some (.exit .up,!b)
  | (.restore .setDown,b) => some (.exit .down,!b)
  | (.restore .read,_) => none
  | (.exit _,_) => none

def run : Nat → State → Option State
  | 0, s => some s
  | n+1, s => (advance s).bind (run n)

def length (e : Entry) (b : Bool) : Nat :=
  match e with
  | .read => 2
  | .setUp => if b then 2 else 1
  | .setDown => if b then 1 else 2

theorem correct (e : Entry) (b : Bool) :
    run (length e b) (start e b) = some (.exit (visit b e).1, (visit b e).2) := by
  cases e <;> cases b <;> rfl

/-- Each Fig. 14 step invokes an actual Fig. 13 route; these are the
    exact subroutes at the two call sites. Their correctness follows
    from Fig13.correct and not from a newly assumed read/set action. -/
def subroute : Stage → Option Fig13.Route
  | .lineBeforeRead => some (.line .first)
  | .branch e => some (.branch (site e))
  | .restore e => some (.line (site e))
  | .exit _ => none

theorem subroute_flips (r : Fig13.Route) (b : Bool) :
    ∃ out, Fig13.run 3 (Fig13.start r b) =
      some (.exit r out, Fig13.ready !b) := by
  exact ⟨_, Fig13.correct r b⟩

#print axioms correct
#print axioms subroute_flips
end Fig14

/-- A k-state chain has k-1 binary switches. The first q are down;
    all subsequent switches are up. -/
def encode : Nat → Nat → List Bool
  | 0, _ => []
  | w + 1, q => (q == 0) :: encode w (q - 1)

/-- Fixed read wiring: branch down leads to the next switch, branch up
    reaches the current public output; the end reaches the last output. -/
def readChain : List Bool → Nat
  | [] => 0
  | b :: bs => match (visit b .read).1 with
    | .branch true => 0
    | .branch false => readChain bs + 1
    | _ => 0

/-- Each setter has a fixed path along all switches: down before its
    target index, up thereafter. Each elementary step is a basis visit.
    The path does not read old bits or compute a future source run. -/
def setChain : List Bool → Nat → List Bool
  | [], _ => []
  | b :: bs, q => (visit b (if q == 0 then .setUp else .setDown)).2 ::
      setChain bs (q - 1)

@[simp] theorem encode_length (w q : Nat) : (encode w q).length = w := by
  induction w generalizing q with
  | zero => rfl
  | succ w ih => simp [encode, ih]

/-- Figure 21: setting a k-switch establishes its state from arbitrary
    old bits, including a noncanonical old configuration. -/
theorem setChain_correct (bs : List Bool) (q : Nat) :
    setChain bs q = encode bs.length q := by
  induction bs generalizing q with
  | nil => rfl
  | cons b bs ih =>
    cases q <;> simp [setChain, encode, visit, ih]

/-- Figure 21: the chain reads the first up bit, or its last outlet. -/
theorem readChain_correct (w q : Nat) (hq : q ≤ w) :
    readChain (encode w q) = q := by
  induction w generalizing q with
  | zero =>
    have h : q = 0 := by omega
    subst q
    rfl
  | succ w ih =>
    cases q with
    | zero => rfl
    | succ q => simp [encode, readChain, visit, ih q (by omega)]

/-- Figure 22: m copies of the k-state switch, one for each input.
    The unary chain representation is replicated, not identified. -/
abbrev Bank := List (List Bool)

def bank (width inputs q : Nat) : Bank := List.replicate inputs (encode width q)

/-- Every private setter visits all m physical reader chains, in series. -/
def setBank (q : Nat) : Bank → Bank
  | [] => []
  | bs :: rest => setChain bs q :: setBank q rest

/-- All copies are synchronized after a complete setter traversal. -/
theorem setBank_correct (w m q r : Nat) :
    setBank r (bank w m q) = bank w m r := by
  induction m with
  | zero => rfl
  | succ m ih =>
    simp [bank, List.replicate_succ] at ih ⊢
    simp [setBank, setChain_correct, encode_length, ih]

/-- The caller enters its own switch. Input location is wiring, not
    mutable caller metadata; it determines which physical replica is read. -/
def readBank (bs : Bank) (input : Nat) : Nat := readChain (bs[input]?.getD [])

theorem readBank_correct (w m q i : Nat) (hi : i < m) (hq : q ≤ w) :
    readBank (bank w m q) i = q := by
  simp [readBank, bank, hi, readChain_correct w q hq]

/-- Static transition wires: each reader outlet (old,input) either
    enters a private setter path targeting r and ending at b, or stops.
    `wire` is evaluated only at that physical outlet. -/
def traverse {O : Type} (wire : Nat → Nat → Option (Nat × O))
    (bs : Bank) (input : Nat) : Option (O × Bank) :=
  match wire (readBank bs input) input with
  | none => none
  | some (r, b) => some (b, setBank r bs)

/-- Theorem 2.9 at the expanded basis: every defined deterministic
    transition has exactly the specified outlet and resynchronizes all
    reader copies to the new state. -/
theorem transition {O : Type} (wire : Nat → Nat → Option (Nat × O))
    (w m q i r : Nat) (b : O) (hi : i < m) (hq : q ≤ w)
    (edge : wire q i = some (r, b)) :
    traverse wire (bank w m q) i = some (b, bank w m r) := by
  simp [traverse, readBank_correct w m q i hi hq, edge, setBank_correct]

/-- A missing source edge is an unwired outlet, not a fabricated output. -/
theorem blocked {O : Type} (wire : Nat → Nat → Option (Nat × O))
    (w m q i : Nat) (hi : i < m) (hq : q ≤ w)
    (edge : wire q i = none) : traverse wire (bank w m q) i = none := by
  simp [traverse, readBank_correct w m q i hi hq, edge]

/-- A finite deterministic source gadget. There are w+1 states and m
    inputs. Finite state and input ranges cannot be violated by its table. -/
abbrev Table (w m : Nat) (O : Type) :=
  Fin (w+1) → Fin m → Option (Fin (w+1) × O)

/-- Compile source transitions to fixed outlet wiring. Out-of-range
    outlets are not connected. -/
def compile {w m : Nat} {O : Type} (t : Table w m O)
    (q i : Nat) : Option (Nat × O) :=
  if hq : q < w+1 then
    if hi : i < m then (t ⟨q,hq⟩ ⟨i,hi⟩).map (fun (r,b) => (r.val,b))
    else none
  else none

/-- The single-step commuting square for the author's generic compiler. -/
theorem compiler_step {w m : Nat} {O : Type} (t : Table w m O)
    (q : Fin (w+1)) (i : Fin m) :
    traverse (compile t) (bank w m q.val) i.val =
      (t q i).map (fun (r,b) => (b, bank w m r.val)) := by
  have hq : q.val ≤ w := by omega
  simp [traverse, readBank_correct w m q.val i.val i.isLt hq, compile,
    q.isLt, i.isLt]
  cases t q i with
  | none => rfl
  | some v => rcases v with ⟨r,b⟩; simp [setBank_correct]

/-- Run a sequence of input locations. Halt on any undefined transition. -/
def sourceRun {w m : Nat} {O : Type} (t : Table w m O) :
    Fin (w+1) → List (Fin m) → Option (List O × Fin (w+1))
  | q, [] => some ([], q)
  | q, i :: is =>
      match t q i with
      | none => none
      | some (r,b) => (sourceRun t r is).map (fun (os,s) => (b :: os,s))

def boardRun {w m : Nat} {O : Type} (t : Table w m O) :
    Bank → List (Fin m) → Option (List O × Bank)
  | bs, [] => some ([], bs)
  | bs, i :: is =>
      match traverse (compile t) bs i.val with
      | none => none
      | some (b,bs') => (boardRun t bs' is).map (fun (os,bs'') => (b :: os,bs''))

/-- Full sequence equivalence at the expanded basis: all public traces,
    blocked runs and final retained state agree, for all finite sequences. -/
theorem compiler_sequence {w m : Nat} {O : Type} (t : Table w m O)
    (q : Fin (w+1)) (inputs : List (Fin m)) :
    boardRun t (bank w m q.val) inputs =
      (sourceRun t q inputs).map (fun (os,r) => (os, bank w m r.val)) := by
  induction inputs generalizing q with
  | nil => rfl
  | cons i is ih =>
    simp only [boardRun, sourceRun, compiler_step]
    cases h : t q i with
    | none => rfl
    | some v =>
      rcases v with ⟨r,b⟩
      change (boardRun t (bank w m r.val) is).map (fun (os,bs) => (b :: os, bs)) =
        ((sourceRun t r is).map (fun (os,s) => (b :: os, s))).map
          (fun (os,s) => (os, bank w m s.val))
      rw [ih]
      cases sourceRun t r is <;> rfl

/-- Count the actual binary reader bits of Figure 22. This does NOT
    count edge-duplicator sites, lifts, connectors or other overhead. -/
def readerBits (bs : Bank) : Nat := (bs.map List.length).sum

theorem readerBits_exact (w m q : Nat) : readerBits (bank w m q) = m*w := by
  simp [readerBits, bank]

/-- A Figure 9 wrapper adds one auxiliary basis switch for each extra
    copy of a setter entrance. Keeping zero entrances costs nothing. -/
def copiesCost (n : Nat) : Nat := n - 1

/-- Give each defined transition outlet its own setter path.
    For a bit with u set-up paths and d set-down paths the original
    basis switch already supplies one entrance of each kind. -/
def setterAux (u d : Nat) : Nat := copiesCost u + copiesCost d

theorem setterAux_bounds (u d : Nat) (h : 0 < u+d) :
    u+d-2 ≤ setterAux u d ∧ setterAux u d ≤ u+d-1 := by
  unfold setterAux copiesCost
  omega

/-- For a replicated binary-state gadget, every individual transition's
    setter traverses every physical reader. If t is the number of
    transition outlets, and u of those target up, the straightforward
    Figure 9/22 expansion costs this many basis switches, including the
    m reader switches. The count excludes physical routing and the
    reduction of each basis switch to another primitive. -/
def binaryBasisCount (m u d : Nat) : Nat := m * (1 + setterAux u d)

theorem binaryBasisCount_bounds (m u d : Nat) (h : 0 < u+d) :
    m * (1 + (u+d-2)) ≤ binaryBasisCount m u d ∧
    binaryBasisCount m u d ≤ m * (u+d) := by
  obtain ⟨lo,hi⟩ := setterAux_bounds u d h
  unfold binaryBasisCount
  constructor
  · exact Nat.mul_le_mul_left _ (by omega)
  · exact Nat.mul_le_mul_left _ (by omega)

theorem binaryBasisCount_both (m u d : Nat) (hu : 0 < u) (hd : 0 < d) :
    binaryBasisCount m u d = m * (u+d-1) := by
  unfold binaryBasisCount setterAux copiesCost
  congr 1
  omega

#print axioms setterAux_bounds
#print axioms binaryBasisCount_bounds
#print axioms binaryBasisCount_both

#print axioms setChain_correct
#print axioms readChain_correct
#print axioms setBank_correct
#print axioms compiler_step
#print axioms compiler_sequence
#print axioms readerBits_exact

end PriorArt.Ani
