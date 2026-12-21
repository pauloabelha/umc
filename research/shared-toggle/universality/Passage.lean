import Exact

/-!
# What a track must deliver

A detailed state can include position, speed, latch motion and motor phase.
A disturbance schedule makes the next passage deterministic. The hypothesis
must hold for *every* admitted disturbance and every admissible state.

A failed passage at a live inlet cannot satisfy the hypothesis. Producing
a successor of type X requires that the next state be admissible again.
This module is a sufficient condition. It supplies no dynamics or hardware.
-/

namespace FixedNeighbor.SignedReplay.Passage

variable {X Noise Cell T : Type} [DecidableEq Cell]

/-- The observation includes both position and the entire logical store. -/
abbrev Snapshot (Cell : Type) (T : Type := Stop) := Pos Cell T × Store Cell

/-- A passage includes the switch and the trip along its outgoing wire.
    A jam or a failure to reach the next checkpoint is recorded as none.
    At a terminal no further passage is allowed. -/
structure Contract (wire : Wire Cell T) (X Noise : Type) where
  observe : X → Snapshot Cell T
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

/-- Once an admissible start has been prepared, a board with this passage
    contract has the precise halting tapes of the ideal board on that interval. -/
theorem board_iff {lo hi : Int} (a : Start) (fit : Fits lo hi a.config)
    (left : lo ≤ a.lo) (right : a.hi ≤ hi)
    (B : Contract (signedWire lo hi) X Noise) (d : Nat → Noise) (x : X)
    (init : B.observe x = (actualInlet a.config fit, initStore (load a.image)))
    (y : Tape) :
    (∃ k z, follow B d k x = some z ∧ (B.observe z).1 = .terminal .halt ∧
      readTape (B.observe z).2 = y) ↔ BoardResult a lo hi y := by
  constructor
  · rintro ⟨k, z, run, halt, tape⟩
    refine ⟨left, right, fit, k, (B.observe z).2, ?_, tape⟩
    have p := (project B d k x (.terminal .halt) (B.observe z).2).mp
      (by rw [run, Option.map_some, ← halt])
    rw [init] at p
    exact p
  · rintro ⟨_, _, fit', k, t, path, tape⟩
    have p := (project B d k x (.terminal .halt) t).mpr (by rw [init]; exact path)
    cases h : follow B d k x with
    | none => rw [h] at p; cases p
    | some z =>
      rw [h, Option.map_some] at p
      refine ⟨k, z, h, ?_, ?_⟩ <;> rw [Option.some.inj p]
      exact tape

#print axioms project
#print axioms board_iff
end FixedNeighbor.SignedReplay.Passage
