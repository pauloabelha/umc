import Std
/-! One fixed two-switch graph for modular INC and DEC, with no wrap outputs.
    State is the physical binary pose (bit 0 = A; bit 1 = B).
    The cursor is 2*site for Branch, 2*site+1 for Blind. -/
namespace ModularPair

inductive Request where | inc | dec deriving DecidableEq, Repr

def entry : Request → Nat
  | .inc => 0
  | .dec => 2

/-- Nothing depends on the request after entry. Outlet 0,1 are new pose;
    outlet 2 is the fixed Blind outlet. None is the sole public exit. -/
def wire : Nat → Option Nat
  | 0 => some 3 -- A.Branch 0 → B.Blind
  | 3 => some 0 -- B.Branch 0 → A.Branch
  | 4 => some 0 -- B.Branch 1 → A.Branch
  | _ => none

def flip (s site : Nat) : Nat := s ^^^ (2^site)

def step (w : Nat → Option Nat) (s p : Nat) : Nat × Option Nat :=
  let i := p / 2
  let s' := flip s i
  let o := if p % 2 = 1 then 2 else (s' / 2^i) % 2
  (s', w (3*i+o))

def walk (w : Nat → Option Nat) (fuel s p : Nat) : Option (Nat × Nat) :=
  match fuel with
  | 0 => none
  | k+1 =>
    let (s', q) := step w s p
    match q with
    | none => some (s', 1)
    | some next => (walk w k s' next).map fun (t,h) => (t,h+1)

def target (r : Request) (s : Nat) : Nat :=
  match r with | .inc => (s+1)%4 | .dec => (s+3)%4

def bound (r : Request) (s : Nat) : Nat :=
  match r with
  | .inc => if s%2=0 then 1 else 2
  | .dec => if s%2=0 then 2 else 3

/-- All eight cases on the actual fixed graph; first exit and exact hops. -/
theorem exact (r : Request) (s : Fin 4) :
    walk wire 3 s.val (entry r) = some (target r s.val, bound r s.val) := by
  have h : s.val = 0 ∨ s.val = 1 ∨ s.val = 2 ∨ s.val = 3 := by omega
  rcases h with h | h | h | h <;> cases r <;> rw [h] <;> decide

/-- Suppressing the carry connection does not implement the reference. -/
def broken (idx : Nat) : Option Nat := if idx = 0 then none else wire idx

theorem missing_carry : walk broken 3 1 (entry .inc) ≠ some (target .inc 1, bound .inc 1) := by
  decide

#print axioms exact
#print axioms missing_carry
end ModularPair
