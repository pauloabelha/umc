/-!
# One arm is enough

Let both approaches use the same left track. On the right we can catch
them separately. We consider two ways a marble can reach the second
right track. In the first it falls from a different height and toggles
as usual. In the second it lands on the right paddle and resets the bit.

There are no logical operations on a track. Each wire has exactly one
destination. One unit of time below counts one contact with one lever.
-/

namespace OneArm

inductive Kind where
  | height
  | reset

inductive Feed where
  | a | b
  deriving DecidableEq, Repr

inductive Track where
  | left | rightA | rightB
  deriving DecidableEq, Repr

/-- The bit labels the next ordinary exit. Rightward travel leaves zero.
    Both heights use the very same track when the marble leaves left. -/
def fall : Kind → Feed → Bool → Track × Bool
  | .reset, .b, _ => (.rightB, false)
  | _, _, false => (.left, true)
  | _, .a, true => (.rightA, false)
  | _, .b, true => (.rightB, false)

inductive Target (V : Type) where
  | next (v : V) (feed : Feed)
  | out (channel : Nat)

abbrev Bits (V : Type) := V → Bool
abbrev Inlet (V : Type) := V × Feed

structure Circuit (V : Type) where
  kind : Kind
  enter : Bool → Inlet V
  wire : V → Track → Target V
  load : Bool → Bits V
  main : V

variable {V : Type} [DecidableEq V]

/-- Only the struck rocker can change. The wire sees only its track. -/
def hit (d : Circuit V) (p : Inlet V) (s : Bits V) : Target V × Bits V :=
  let (track, after) := fall d.kind p.2 (s p.1)
  (d.wire p.1 track, fun v => if v = p.1 then after else s v)

/-- First exit at exactly the indicated contact. Earlier exits are rejected. -/
def walk (d : Circuit V) : Nat → Inlet V → Bits V → Option (Nat × Bits V)
  | 0, _, _ => none
  | k+1, p, s =>
    let (q, t) := hit d p s
    match q with
    | .out e => if k = 0 then some (e,t) else none
    | .next v f => walk d k (v,f) t

def channel (line b : Bool) := if line then 2 else if b then 1 else 0

/-- The cost is a witness, never an instruction to the marble. -/
structure Realizes (d : Circuit V) (bound : Nat) : Prop where
  read : ∀ b, d.load b d.main = b
  run : ∀ line b, ∃ k, 0 < k ∧ k ≤ bound ∧
    walk d k (d.enter line) (d.load b) = some (channel line b, d.load (!b))

namespace Height

inductive Gate where
  | x | y | z
  deriving DecidableEq, Repr
open Gate

/-- X holds the bit. Y and Z both begin and end at zero. -/
def circuit : Circuit Gate where
  kind := .height
  enter line := if line then (y,.a) else (x,.a)
  wire
    | x, .left   => .next z .a
    | x, .rightA => .out 1
    | x, .rightB => .next z .a
    | y, .left   => .next z .b
    | y, .rightA => .next x .b
    | y, .rightB => .out 0
    | z, .left   => .next y .a
    | z, .rightA => .out 2
    | z, .rightB => .next y .b
  load b
    | x => b
    | y | z => false
  main := x

def cost (line b : Bool) := if !line && b then 1 else 5

theorem exact_walk (line b : Bool) :
    walk circuit (cost line b) (circuit.enter line) (circuit.load b) =
      some (channel line b, circuit.load (!b)) := by
  cases line <;> cases b <;> apply congrArg some <;>
    apply Prod.ext <;> first | rfl | (funext v; cases v <;> rfl)

theorem correct : Realizes circuit 5 where
  read _ := rfl
  run l b := ⟨cost l b, by unfold cost; split <;> decide,
    by unfold cost; split <;> decide, exact_walk l b⟩

end Height

namespace Reset

inductive Gate where
  | a | b | c | d
  deriving DecidableEq, Repr
open Gate

/-- A and D agree at the boundary. A reset has its own fixed exit,
    even when the lever is already in position. -/
def circuit : Circuit Gate where
  kind := .reset
  enter line := if line then (c,.a) else (a,.a)
  wire
    | a, .left   => .next b .a
    | a, .rightA => .next d .b
    | a, .rightB => .next d .a
    | b, .left   => .next c .a
    | b, .rightA => .next c .b
    | b, .rightB => .out 2
    | c, .left   => .next a .b
    | c, .rightA => .next b .b
    | c, .rightB => .out 0
    | d, .left   => .next a .a
    | d, .rightA => .next b .a
    | d, .rightB => .out 1
  load bit
    | a | d => bit
    | b | c => false
  main := a

def cost : Bool → Bool → Nat
  | false, false => 8
  | false, true => 2
  | true, false => 7
  | true, true => 6

theorem exact_walk (line bit : Bool) :
    walk circuit (cost line bit) (circuit.enter line) (circuit.load bit) =
      some (channel line bit, circuit.load (!bit)) := by
  cases line <;> cases bit <;> apply congrArg some <;>
    apply Prod.ext <;> first | rfl | (funext v; cases v <;> rfl)

theorem correct : Realizes circuit 8 where
  read _ := rfl
  run l bit := ⟨cost l bit, by cases l <;> cases bit <;> decide,
    by cases l <;> cases bit <;> decide, exact_walk l bit⟩

end Reset

#print axioms Height.exact_walk
#print axioms Height.correct
#print axioms Reset.exact_walk
#print axioms Reset.correct
end OneArm
