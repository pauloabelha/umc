import Common

/-!
# Recurrent control and resource custody

A return channel transports control, not necessarily the original marble.
Credits are abstract authorized traversal resources, NOT measured joules.
A physical model must justify its credit production and consumption.
This bridge separates control feedback from the mechanism that supplies
the next activated carrier.
-/
namespace PriorArt.Cycle
open Common

inductive Supply where
  | externalPower
  | reservoir (credits : Nat)
  deriving DecidableEq, Repr

/-- An ideal external supply is a declared assumption, not perpetual motion.
    A finite charged reservoir can supply only finitely many further cycles. -/
def withdraw : Supply → Option Supply
  | .externalPower => some .externalPower
  | .reservoir 0 => none
  | .reservoir (n+1) => some (.reservoir n)

structure System (I O S : Type) where
  traverse : I → S → Option (O × S)
  returnPort : O → Option I

structure Config (I S : Type) where
  inlet : I
  retained : S
  supply : Supply
  deriving DecidableEq, Repr

inductive Result (I O S : Type) where
  | ready (config : Config I S)
  | halted (outlet : O) (retained : S) (supply : Supply)
  | depleted
  | blocked

/-- This is a boundary-level operation. The traversal and physical return
    must independently be realized and have first-exit contracts. A
    returnPort of none designates a halt rather than a missing wire. -/
def cycle (m : System I O S) (c : Config I S) : Result I O S :=
  match withdraw c.supply with
  | none => .depleted
  | some fuel =>
    match m.traverse c.inlet c.retained with
    | none => .blocked
    | some (o,s) =>
      match m.returnPort o with
      | none => .halted o s fuel
      | some i => .ready ⟨i,s,fuel⟩

/-- Logical recurrence does not include the power source. -/
def logical (m : System I O S) : Step (I × S)
  | (i,s) => do
    let (o,t) ← m.traverse i s
    let next ← m.returnPort o
    return (next,t)

def physicalCycle (m : System I O S) : Step (Config I S)
  | c => match cycle m c with
    | .ready d => some d
    | _ => none

def abstractSupply (c : Config I S) : I × S := (c.inlet,c.retained)

theorem power_step (m : System I O S) (i : I) (s : S) :
    (physicalCycle m ⟨i,s,.externalPower⟩).map abstractSupply =
      logical m (i,s) := by
  cases h : m.traverse i s with
  | none => simp [physicalCycle,cycle,withdraw,logical,h]
  | some p =>
    rcases p with ⟨o,t⟩
    cases r : m.returnPort o <;> simp [physicalCycle,cycle,withdraw,logical,h,r,abstractSupply]

/-- One cycle of a precharged reservoir is observationally identical
    to the externally powered recurrence if a credit is available. -/
theorem reservoir_step (m : System I O S) (i : I) (s : S) (n : Nat) :
    physicalCycle m ⟨i,s,.reservoir (n+1)⟩ =
      (logical m (i,s)).map (fun d => ⟨d.1,d.2,.reservoir n⟩) := by
  cases h : m.traverse i s with
  | none => simp [physicalCycle,cycle,withdraw,logical,h]
  | some p =>
    rcases p with ⟨o,t⟩
    cases r : m.returnPort o <;> simp [physicalCycle,cycle,withdraw,logical,h,r]

theorem exhausted (m : System I O S) (i : I) (s : S) :
    cycle m ⟨i,s,.reservoir 0⟩ = .depleted := rfl

/-- Arbitrarily many finite recurrent steps are available if the
    reservoir was precharged with enough credits. No source run is
    precomputed by the energy model. -/
theorem reservoir_prefix (m : System I O S) (i : I) (s : S)
    (n remaining : Nat) :
    run (physicalCycle m) n ⟨i,s,.reservoir (n+remaining)⟩ =
      (run (logical m) n (i,s)).map (fun d => ⟨d.1,d.2,.reservoir remaining⟩) := by
  induction n generalizing i s with
  | zero => simp [run]
  | succ n ih =>
    rw [Nat.succ_add]
    simp only [run, reservoir_step]
    cases h : logical m (i,s) with
    | none => rfl
    | some d =>
      rcases d with ⟨j,t⟩
      exact ih j t

#print axioms power_step
#print axioms reservoir_step
#print axioms exhausted
#print axioms reservoir_prefix
end PriorArt.Cycle
