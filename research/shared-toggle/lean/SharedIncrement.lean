import UMCFormal

namespace UMCFormal.SharedIncrement

inductive Node where
  | m | c | f | g | out (caller : Caller) | dead
  deriving DecidableEq, Repr

inductive Port where
  | m (old : Bool) | c (old : Bool) | f | g
  deriving DecidableEq, Repr

structure State where
  memory : Bool
  callerLatch : Bool
  deriving DecidableEq, Repr

abbrev Config := Node × State

/-- A starts at shared M; B flips the caller latch before entering the same M. -/
def enter : Caller → Node
  | .a => .m
  | .b => .f

/-- M and C branch before flipping. F and G are distinct blind entrances to
the *same* retained caller latch touched by C, not separately stored bits. -/
def transit : Node → State → Option (Port × State)
  | .m, s => some (.m s.memory, {s with memory := !s.memory})
  | .c, s => some (.c s.callerLatch, {s with callerLatch := !s.callerLatch})
  | .f, s => some (.f, {s with callerLatch := !s.callerLatch})
  | .g, s => some (.g, {s with callerLatch := !s.callerLatch})
  | _, _ => none

/-- A removed C0-to-G edge stops the marble at a dead end, not at either public exit. -/
def wire (cutG : Bool) : Port → Node
  | .m _ => .c
  | .f => .m
  | .c false => if cutG then .dead else .g
  | .c true => .out .b
  | .g => .out .a

def step (cutG : Bool) (x : Config) : Option Config := do
  let (port, after) ← transit x.1 x.2
  pure (wire cutG port, after)

def clean (memory : Bool) : State := ⟨memory, false⟩

def start (caller : Caller) (memory : Bool) : Config := (enter caller, clean memory)

def expected (caller : Caller) (memory : Bool) : Config := (.out caller, clean (!memory))

def run (cutG : Bool) : Nat → Config → Option Config
  | 0, x => some x
  | n+1, x => (step cutG x).bind (run cutG n)

/-- Exact successful A path: M, C, G, return A; no early public exit. -/
theorem a_path (b : Bool) :
    step false (start .a b) = some (.c, ⟨!b, false⟩) ∧
    step false (.c, ⟨!b, false⟩) = some (.g, ⟨!b, true⟩) ∧
    step false (.g, ⟨!b, true⟩) = some (expected .a b) := ⟨rfl, rfl, rfl⟩

/-- Exact successful B path: F, M, C, return B; no early public exit. -/
theorem b_path (b : Bool) :
    step false (start .b b) = some (.m, ⟨b, true⟩) ∧
    step false (.m, ⟨b, true⟩) = some (.c, ⟨!b, true⟩) ∧
    step false (.c, ⟨!b, true⟩) = some (expected .b b) := ⟨rfl, rfl, rfl⟩

/-- Both callers use the one shared M once and restore the one caller latch,
in three primitive transitions, with no additional step after completion. -/
theorem call (caller : Caller) (b : Bool) :
    run false 3 (start caller b) = some (expected caller b) ∧
    step false (expected caller b) = none := by
  cases caller <;> exact ⟨rfl, rfl⟩

def calls : List Caller → State → Option (List Caller × State)
  | [], s => some ([], s)
  | caller :: rest, s => do
    let (p, after) ← run false 3 (enter caller, s)
    match p with
    | .out returned =>
      let (later, final) ← calls rest after
      pure (returned :: later, final)
    | _ => none

def flipFor : List Caller → Bool → Bool
  | [], b => b
  | _ :: rest, b => flipFor rest (!b)

/-- Arbitrary caller order, exact returned caller trace, correct memory parity,
and clean reusable boundary. Scheduling caller new caller is still external. -/
theorem arbitrary_calls (as : List Caller) (b : Bool) :
    calls as (clean b) = some (as, clean (flipFor as b)) := by
  induction as generalizing b with
  | nil => rfl
  | cons caller rest ih =>
    change (do
      let (p, after) ← run false 3 (start caller b)
      match p with
      | .out returned =>
        let (later, final) ← calls rest after
        pure (returned :: later, final)
      | _ => none) = some (caller :: rest, clean (flipFor (caller :: rest) b))
    simp [((call caller b).1), expected, ih, flipFor]

/-- The selective cut does not undo the M update; it prevents A.s public
return and prevents the caller latch from being cleaned. -/
theorem cut_g (b : Bool) :
    run true 2 (start .a b) = some (.dead, ⟨!b, true⟩) ∧
    step true (.dead, ⟨!b, true⟩) = none ∧
    run true 3 (start .b b) = some (expected .b b) := ⟨rfl, rfl, rfl⟩

#print axioms a_path
#print axioms b_path
#print axioms call
#print axioms arbitrary_calls
#print axioms cut_g

end UMCFormal.SharedIncrement
