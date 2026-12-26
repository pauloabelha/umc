import Exact
import PassageCore

/-! Specialize the generic passage theorem to a finite fixed-interpreter board. -/
namespace FixedNeighbor.SignedReplay.Passage

variable {X Noise : Type}

/-- The observation includes both position and the entire logical store. -/
abbrev Snapshot (Cell : Type) (T : Type := Stop) := Pos Cell T × Store Cell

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

#print axioms board_iff
end FixedNeighbor.SignedReplay.Passage
