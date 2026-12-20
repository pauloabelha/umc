import MinskyNeighbor

namespace FixedNeighbor
abbrev Address (lo hi : Int) := { x : Int // lo ≤ x ∧ x ≤ hi }

inductive Stop where
  | leftOverflow | rightOverflow | halt | invalidExit
deriving DecidableEq

def left {lo hi : Int} (c : Address lo hi) (q : Nat) : Pos (Address lo hi) Stop :=
  if h : lo ≤ c.val - 1 then
    .inlet ⟨c.val - 1,h,by have hc := c.property.2; omega⟩ inlets[q]!
  else .terminal .leftOverflow

def right {lo hi : Int} (c : Address lo hi) (q : Nat) : Pos (Address lo hi) Stop :=
  if h : c.val + 1 ≤ hi then
    .inlet ⟨c.val + 1,by have hc := c.property.1; omega,h⟩ inlets[q]!
  else .terminal .rightOverflow

/-- Connector list installed once per signed address. Index is an output
    wire label, not a command or tape symbol: q is zero-based here. -/
def signedLinks {lo hi : Int} (c : Address lo hi) : Nat → Pos (Address lo hi) Stop
  | 3332 => left c 0
  | 3333 => left c 1
  | 3334 => left c 2
  | 3335 => left c 3
  | 3336 => left c 6
  | 3337 => right c 1
  | 3338 => right c 4
  | 3339 => right c 5
  | 3340 => right c 6
  | 3341 => .terminal .halt
  | _ => .terminal .invalidExit

def signedWire (lo hi : Int) : Wire (Address lo hi) Stop :=
  compile wires signedLinks

theorem signed_transaction (c : Address lo hi) (n : Nat) (hn : n < 28)
    (s : Store (Address lo hi)) (ready : s c = initial[n%4]!) :
    let (dest,new) := oracle[n]!
    ∃ k ≤ 1500, 0 < k ∧ ∃ s',
      Within (signedWire lo hi) c k (.inlet c inlets[n/4]!) s
        (signedLinks c (3332+dest)) s' ∧
      s' c = initial[new]! ∧ (∀ d, d ≠ c → s' d = s d) :=
  minsky_cell_frame (signedWire lo hi) signedLinks c n hn s (fun _ _ => rfl) ready

theorem signed_left_in_bounds (c : Address lo hi) (q : Nat) (h : lo < c.val) :
    ∃ d : Address lo hi, d.val = c.val - 1 ∧ d ≠ c ∧ left c q = .inlet d inlets[q]! := by
  have hl : lo ≤ c.val - 1 := by omega
  have hu : c.val - 1 ≤ hi := by have hc := c.property.2; omega
  refine ⟨⟨c.val-1,hl,hu⟩,rfl,?_,?_⟩
  · intro e
    have hv := congrArg Subtype.val e
    change c.val-1 = c.val at hv
    omega
  · simp [left,hl]

theorem signed_right_in_bounds (c : Address lo hi) (q : Nat) (h : c.val < hi) :
    ∃ d : Address lo hi, d.val = c.val + 1 ∧ d ≠ c ∧ right c q = .inlet d inlets[q]! := by
  have hl : lo ≤ c.val + 1 := by have hc := c.property.1; omega
  have hu : c.val + 1 ≤ hi := by omega
  refine ⟨⟨c.val+1,hl,hu⟩,rfl,?_,?_⟩
  · intro e
    have hv := congrArg Subtype.val e
    change c.val+1 = c.val at hv
    omega
  · simp [right,hu]

theorem signed_left_at_bound (c : Address lo hi) (h : c.val = lo) (q : Nat) :
    left c q = .terminal .leftOverflow := by
  have hh : ¬lo ≤ c.val - 1 := by omega
  simp [left,hh]

theorem signed_right_at_bound (c : Address lo hi) (h : c.val = hi) (q : Nat) :
    right c q = .terminal .rightOverflow := by
  have hh : ¬c.val + 1 ≤ hi := by omega
  simp [right,hh]

#print axioms signed_transaction
#print axioms signed_left_in_bounds
#print axioms signed_right_in_bounds
#print axioms signed_left_at_bound
#print axioms signed_right_at_bound
end FixedNeighbor
