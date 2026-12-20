import Std

namespace UMCFormal.NondestructiveRead

inductive Entry where | read | toggle
  deriving DecidableEq, Repr
inductive Output where | read (old : Bool) | toggled
  deriving DecidableEq, Repr

inductive Site where | p0 | p1 | x0 | x1 | y0 | y1
  deriving DecidableEq, Repr
inductive Port where | line | switch
  deriving DecidableEq, Repr

inductive Position where
  | atPort (s : Site) (p : Port)
  | exit (o : Output)
  deriving DecidableEq, Repr

/-- Six physical bit locations. P is the payload; X and Y are auxiliaries. -/
structure Bits where
  p0 : Bool
  p1 : Bool
  x0 : Bool
  x1 : Bool
  y0 : Bool
  y1 : Bool
  deriving DecidableEq, Repr

def init (b : Bool) : Bits := ⟨b,b,true,true,true,true⟩

def bit (s : Bits) : Site → Bool
  | .p0 => s.p0 | .p1 => s.p1 | .x0 => s.x0 | .x1 => s.x1
  | .y0 => s.y0 | .y1 => s.y1

def update (s : Bits) (i : Site) : Bits :=
  match i with
  | .p0 => {s with p0 := !s.p0}
  | .p1 => {s with p1 := !s.p1}
  | .x0 => {s with x0 := !s.x0}
  | .x1 => {s with x1 := !s.x1}
  | .y0 => {s with y0 := !s.y0}
  | .y1 => {s with y1 := !s.y1}

def enter : Entry → Position
  | .read => .atPort .p1 .line
  | .toggle => .atPort .y0 .line

/-- Each case names a physical output wire; merged outputs are two wires
    with one destination. False= dashed and true= solid for auxiliary X. -/
def wire : Site → Port → Bool → Position
  | .p0, .line, _ => .atPort .p1 .switch
  | .p1, .line, _ => .atPort .p0 .switch
  | .x0, .line, _ => .atPort .x1 .switch
  | .x1, .line, _ => .atPort .x0 .switch
  | .p0, .switch, false => .atPort .p0 .line
  | .p0, .switch, true => .atPort .x0 .line
  | .p1, .switch, _ => .atPort .x1 .line
  | .x0, .switch, true => .atPort .x0 .line
  | .x0, .switch, false => .exit (.read true)
  | .x1, .switch, true => .atPort .p0 .line
  | .x1, .switch, false => .atPort .y1 .line
  | .y0, .line, _ => .atPort .y1 .switch
  | .y1, .line, _ => .atPort .y0 .switch
  | .y0, .switch, true => .atPort .y0 .line
  | .y0, .switch, false => .exit .toggled
  | .y1, .switch, true => .atPort .p0 .line
  | .y1, .switch, false => .exit (.read false)

abbrev Configuration := Position × Bits

def advance : Configuration → Option Configuration
  | (.atPort s p, bs) => some (wire s p (bit bs s), update bs s)
  | (.exit _, _) => none

def run : Nat → Configuration → Option Configuration
  | 0, c => some c
  | n+1, c => (advance c).bind (run n)

def time (b : Bool) : Entry → Nat
  | .read => if b then 8 else 12
  | .toggle => 10

def output (b : Bool) : Entry → Output
  | .read => .read b
  | .toggle => .toggled

def next (b : Bool) : Entry → Bool
  | .read => b
  | .toggle => !b

/-- Correct output, stored value and all four auxiliary bits at boundary. -/
theorem transition (b : Bool) (e : Entry) :
    run (time b e) (enter e, init b) = some (.exit (output b e), init (next b e)) := by
  cases b <;> cases e <;> rfl

/-- No earlier primitive transit is a public exit. -/
theorem noEarlyExit (b : Bool) (e : Entry) (k : Nat) (hk : k < time b e) :
    ∃ i p s, run k (enter e, init b) = some (.atPort i p, s) := by
  cases b <;> cases e <;> simp [time] at hk
  all_goals
    have casesK : k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 ∨ k = 4 ∨ k = 5 ∨
        k = 6 ∨ k = 7 ∨ k = 8 ∨ k = 9 ∨ k = 10 ∨ k = 11 := by omega
    rcases casesK with h|h|h|h|h|h|h|h|h|h|h|h
    all_goals subst k
    all_goals try omega
    all_goals exact ⟨_, _, _, rfl⟩

#print axioms transition
#print axioms noEarlyExit
end UMCFormal.NondestructiveRead
