import Std
/-! A three-switch modulo-four register. INC always returns normally;
    DEC reports old-zero underflow but leaves the modular wrapped value.
    This is deliberately not the guarded Minsky instruction. -/
namespace OneFlag
inductive Request where | inc | dec deriving DecidableEq, Repr
inductive Exit where | normal | underflow deriving DecidableEq, Repr
abbrev Port := Sum Nat Exit
def entry : Request → Nat
  | .inc => 0
  | .dec => 4
/-- A and B duplicate the low bit at boundaries; C holds the high bit. -/
def encode (n : Nat) : Nat := 3*(n%2)+4*(n/2)
def wire : Nat → Port
  | 0 => .inl 2
  | 1 => .inl 3
  | 2 => .inl 2
  | 3 => .inl 5
  | 4 => .inr .underflow
  | 5 => .inr .normal
  | 6 => .inl 0
  | 7 => .inl 1
  | _ => .inr .normal

def step (s p : Nat) : Nat × Port :=
  let i := p/2
  let t := s ^^^ (2^i)
  let o := if p%2=1 then 2 else (t/2^i)%2
  (t, wire (3*i+o))
def walk (fuel s p : Nat) : Option (Nat × Exit) :=
  match fuel with
  | 0 => none
  | k+1 =>
    let (t,q) := step s p
    match q with
    | .inr e => some (t,e)
    | .inl next => walk k t next

def target (r : Request) (n : Nat) : Nat × Exit :=
  match r with
  | .inc => (encode ((n+1)%4), .normal)
  | .dec => (encode ((n+3)%4), if n=0 then .underflow else .normal)

theorem exact (r : Request) (n : Fin 4) :
    walk 8 (encode n.val) (entry r) = some (target r n.val) := by
  have h : n.val=0 ∨ n.val=1 ∨ n.val=2 ∨ n.val=3 := by omega
  rcases h with h|h|h|h <;> cases r <;> rw [h] <;> decide

theorem underflow_not_guarded :
    walk 8 (encode 0) (entry .dec) = some (encode 3, .underflow) ∧
    walk 8 (encode 0) (entry .dec) ≠ some (encode 0, .underflow) := by decide

theorem becoming_zero_is_normal :
    walk 8 (encode 1) (entry .dec) = some (encode 0, .normal) := by decide
#print axioms exact
#print axioms underflow_not_guarded
#print axioms becoming_zero_is_normal
end OneFlag
