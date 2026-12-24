/- Ideal Fig. 12 rocker substitution; no claim about physical transport. -/
namespace Libbey

inductive Rocker | data | phase | aux deriving DecidableEq, Repr
inductive Entrance | a | b deriving DecidableEq, Repr
inductive Outlet | c | d | f | e deriving DecidableEq, Repr
inductive Terminal | zero | one | through deriving DecidableEq, Repr

abbrev Port := Rocker × Entrance
abbrev State := Bool × Bool × Bool

inductive Destination
  | port (p : Port)
  | exit (t : Terminal)
  deriving DecidableEq, Repr

def readBit (s : State) : Rocker → Bool
  | .data => s.1
  | .phase => s.2.1
  | .aux => s.2.2

def writeBit (s : State) (r : Rocker) (b : Bool) : State :=
  match r with
  | .data => (b, s.2.1, s.2.2)
  | .phase => (s.1, b, s.2.2)
  | .aux => (s.1, s.2.1, b)

/-- Libbey Fig. 12: the entrance sets the bit; the outlet reports old state. -/
def contact : Entrance → Bool → Outlet × Bool
  | .a, false => (.c, false)
  | .a, true  => (.d, false)
  | .b, false => (.f, true)
  | .b, true  => (.e, true)

def wire : Rocker → Outlet → Destination
  | .data, .c => .port (.phase, .b)
  | .data, .d => .port (.aux, .a)
  | .data, .f => .port (.phase, .a)
  | .data, .e => .port (.data, .a)
  | .phase, .c => .port (.aux, .b)
  | .phase, .d => .exit .zero
  | .phase, .f => .port (.data, .a)
  | .phase, .e => .port (.data, .b)
  | .aux, .c => .exit .one
  | .aux, .d => .exit .through
  | .aux, .f => .port (.data, .b)
  | .aux, .e => .port (.aux, .a)

def step (p : Port) (s : State) : Destination × State :=
  let (o,b) := contact p.2 (readBit s p.1)
  (wire p.1 o, writeBit s p.1 b)

/-- Exact first exit within fuel, including ordered contact trace. -/
def run : Nat → Port → State → Option (Terminal × State × List Port)
  | 0, _, _ => none
  | n+1, p, s =>
    match step p s with
    | (.exit t, s') => some (t, s', [p])
    | (.port p', s') =>
      match run n p' s' with
      | none => none
      | some (t, s'', ps) => some (t, s'', p :: ps)

inductive Request | sense | toggle deriving DecidableEq, Repr

def entry : Request → Port
  | .sense => (.data, .a)
  | .toggle => (.phase, .a)

def ready (b : Bool) : State := (b,false,false)

def expected : Request → Bool → Terminal
  | .sense, false => .zero
  | .sense, true => .one
  | .toggle, _ => .through

theorem sense0 :
  run 6 (entry .sense) (ready false) =
    some (.zero, ready true,
      [(.data,.a),(.phase,.b),(.data,.a),(.phase,.b),(.data,.b),(.phase,.a)]) := rfl

theorem sense1 :
  run 2 (entry .sense) (ready true) =
    some (.one, ready false, [(.data,.a),(.aux,.a)]) := rfl

theorem toggle0 :
  run 6 (entry .toggle) (ready false) =
    some (.through, ready true,
      [(.phase,.a),(.aux,.b),(.data,.b),(.phase,.a),(.aux,.b),(.aux,.a)]) := rfl

theorem toggle1 :
  run 5 (entry .toggle) (ready true) =
    some (.through, ready false,
      [(.phase,.a),(.aux,.b),(.data,.b),(.data,.a),(.aux,.a)]) := rfl

def call (r : Request) (s : State) : Option (Terminal × State) :=
  (run 6 (entry r) s).map fun (t,s',_) => (t,s')

theorem call_correct (r : Request) (b : Bool) :
  call r (ready b) = some (expected r b, ready (!b)) := by
  cases r <;> cases b <;> rfl

def program : List Request → State → Option (List Terminal × State)
  | [], s => some ([],s)
  | r::rs, s => do
    let (t,s') ← call r s
    let (ts,s'') ← program rs s'
    pure (t::ts,s'')

def ideal : List Request → Bool → List Terminal × Bool
  | [], b => ([],b)
  | r::rs,b =>
    let (ts,b') := ideal rs (!b)
    (expected r b :: ts, b')

theorem program_correct (rs : List Request) (b : Bool) :
  program rs (ready b) = some ((ideal rs b).1, ready (ideal rs b).2) := by
  induction rs generalizing b with
  | nil => rfl
  | cons r rs ih =>
    simp [program, call_correct, ih, ideal]

#print axioms sense0
#print axioms sense1
#print axioms toggle0
#print axioms toggle1
#print axioms program_correct
end Libbey
