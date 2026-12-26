import Std
/-! Four shared switches: one fixed network implements modular INC
    and true DECJZ on the same two-bit storage. C and D are temporary
    state, restored at every public exit. -/
namespace Guarded
inductive Request where | inc | decjz deriving DecidableEq, Repr
inductive Exit where | normal | zero deriving DecidableEq, Repr
abbrev Port := Sum Nat Exit
def entry : Request → Nat
  | .inc => 0
  | .decjz => 2
/-- A is the high bit; B is the low bit; both auxiliary poses are zero. -/
def encode (n : Nat) : Nat := n/2 + 2*(n%2)
def wire : Nat → Port
  | 0 => .inl 4
  | 1 => .inl 2
  | 2 => .inr .zero
  | 3 => .inl 5
  | 4 => .inl 6
  | 5 => .inr .normal
  | 6 => .inl 7
  | 7 => .inl 0
  | 8 => .inl 6
  | 9 => .inl 1
  | 10 => .inl 4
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
def target : Request → Nat → Nat × Exit
  | .inc, n => (encode ((n+1)%4), .normal)
  | .decjz, 0 => (encode 0, .zero)
  | .decjz, n+1 => (encode n, .normal)
theorem exact (r : Request) (n : Fin 4) :
    walk 10 (encode n.val) (entry r) = some (target r n.val) := by
  have h : n.val=0 ∨ n.val=1 ∨ n.val=2 ∨ n.val=3 := by omega
  rcases h with h|h|h|h <;> cases r <;> rw [h] <;> decide
theorem zero_preserved :
    walk 8 (encode 0) (entry .decjz) = some (encode 0, .zero) := by decide
theorem becoming_zero_is_normal :
    walk 5 (encode 1) (entry .decjz) = some (encode 0, .normal) := by decide
theorem encode_aux_ready (n : Fin 4) : encode n.val < 4 := by
  have h : n.val=0 ∨ n.val=1 ∨ n.val=2 ∨ n.val=3 := by omega
  rcases h with h|h|h|h <;> rw [h] <;> decide
#print axioms exact
#print axioms zero_preserved
#print axioms becoming_zero_is_normal
#print axioms encode_aux_ready
end Guarded
