import PrimitiveTrace

/-! Generic schedule-indexed refinement of primitive paths, without a source machine. -/
namespace FixedNeighbor.SignedReplay.Passage

variable {X Noise Cell T : Type} [DecidableEq Cell]

/-- A passage includes the switch and the trip along its outgoing wire.
    A jam or a failure to reach the next checkpoint is recorded as none.
    At a terminal no further passage is allowed. -/
structure Contract (wire : Wire Cell T) (X Noise : Type) where
  observe : X → (Pos Cell T × Store Cell)
  pass : X → Noise → Option X
  local_law : ∀ x d, (pass x d).map observe =
    step wire (observe x).1 (observe x).2

variable {wire : Wire Cell T} (C : Contract wire X Noise)

/-- Iterate a partial transition under a fresh disturbance at each call.
    This executable part uses no observation map or proof of correctness. -/
def iterate (next : X → Noise → Option X) (d : Nat → Noise) : Nat → X → Option X
  | 0, x => some x
  | k + 1, x => (next x (d 0)).bind (iterate next (fun i => d (i+1)) k)

abbrev follow (d : Nat → Noise) := iterate C.pass d

/-- Even when speeds and phases differ, every admissible schedule gives
    exactly the same visible history up to and including the first sink. -/
theorem project (d : Nat → Noise) (k : Nat) (x : X) (p : Pos Cell T) (s : Store Cell) :
    (follow C d k x).map C.observe = some (p, s) ↔
      Steps wire k (C.observe x).1 (C.observe x).2 p s := by
  induction k generalizing d x with
  | zero =>
    constructor
    · intro h
      have e : C.observe x = (p, s) := Option.some.inj h
      rw [e]
      exact .nil _ _
    · intro h
      cases h
      rfl
  | succ k ih =>
    have one := C.local_law x (d 0)
    rw [follow, iterate]
    cases first : C.pass x (d 0) with
    | none =>
      rw [first] at one
      constructor
      · intro h
        cases h
      · intro h
        cases h with
        | more move _ => rw [← one] at move; cases move
    | some y =>
      rw [first] at one
      change some (C.observe y) = _ at one
      change (follow C (fun i => d (i+1)) k y).map C.observe = some (p,s) ↔ _
      rw [ih]
      constructor
      · exact fun tail => .more one.symm tail
      · intro h
        cases h with
        | more move tail =>
          have e := Option.some.inj (one.trans move)
          rw [e]
          exact tail

#print axioms project
end FixedNeighbor.SignedReplay.Passage
