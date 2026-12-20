import Std

namespace UMCFormal.MergedPayload

inductive Entry where | read | a | b
  deriving DecidableEq, Repr
inductive Output where | read (old : Bool) | a | b
  deriving DecidableEq, Repr

inductive Site where | p0 | p1 | x0 | x1
  deriving DecidableEq, Repr
inductive Port where | line | switch
  deriving DecidableEq, Repr

inductive Position where
  | atPort (s : Site) (p : Port)
  | exit (o : Output)
  deriving DecidableEq, Repr

/-- Four physical bit locations. P is the shared payload and X the auxiliary. -/
structure Bits where
  p0 : Bool
  p1 : Bool
  x0 : Bool
  x1 : Bool
  deriving DecidableEq, Repr

def init (b : Bool) : Bits := ⟨b,b,true,true⟩

def bit (s : Bits) : Site → Bool
  | .p0 => s.p0 | .p1 => s.p1 | .x0 => s.x0 | .x1 => s.x1

def update (s : Bits) (i : Site) : Bits :=
  match i with
  | .p0 => {s with p0 := !s.p0}
  | .p1 => {s with p1 := !s.p1}
  | .x0 => {s with x0 := !s.x0}
  | .x1 => {s with x1 := !s.x1}

def enter : Entry → Position
  | .read => .atPort .p1 .line
  | .a => .atPort .p0 .line
  | .b => .atPort .x0 .line

/-- Each case names a physical output wire; merged outputs are two wires
    with one destination. False= dashed and true= solid for auxiliary X. -/
def wire : Site → Port → Bool → Position
  | .p0, .line, _ => .atPort .p1 .switch
  | .p1, .line, _ => .atPort .p0 .switch
  | .x0, .line, _ => .atPort .x1 .switch
  | .x1, .line, _ => .atPort .x0 .switch
  | .p0, .switch, b => .exit (.read b)
  | .p1, .switch, _ => .atPort .x1 .line
  | .x0, .switch, true => .atPort .x0 .line
  | .x0, .switch, false => .exit .b
  | .x1, .switch, true => .atPort .p0 .line
  | .x1, .switch, false => .exit .a

abbrev Configuration := Position × Bits

def advance : Configuration → Option Configuration
  | (.atPort s p, bs) => some (wire s p (bit bs s), update bs s)
  | (.exit _, _) => none

def run : Nat → Configuration → Option Configuration
  | 0, c => some c
  | n+1, c => (advance c).bind (run n)

def time : Entry → Nat
  | .read => 2
  | _ => 6

def output (b : Bool) : Entry → Output
  | .read => .read b
  | .a => .a
  | .b => .b

/-- Correct public output and all four physical bits at the next boundary. -/
theorem transition (b : Bool) (e : Entry) :
    run (time e) (enter e, init b) = some (.exit (output b e), init !b) := by
  cases b <;> cases e <;> rfl

/-- No earlier physical step reaches any public output. -/
theorem noEarlyExit (b : Bool) (e : Entry) (k : Nat) (hk : k < time e) :
    ∃ i p s, run k (enter e, init b) = some (.atPort i p, s) := by
  cases e <;> simp [time] at hk
  all_goals
    have casesK : k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 ∨ k = 4 ∨ k = 5 := by omega
    rcases casesK with h|h|h|h|h|h
    all_goals subst k
    all_goals try omega
    all_goals cases b <;> exact ⟨_, _, _, rfl⟩

#print axioms transition
#print axioms noEarlyExit

end UMCFormal.MergedPayload
