import OneBarrelCapacity
import Writers

/-!
Run two program-specific boards until their actual first sink. No answer,
length or expected address is supplied to the room evaluator. Compare
the observed head, state, two output bits and call count only at the end.
-/

open FixedNeighbor MarbleRelay.OneBarrel
open Cocke.Examples (writer)
open Direct (entry slot memory inspect)

private abbrev MachineState := State (Direct.Cell (2*2)) (Option (Int × Nat))

private def drive (bit : Bool) (mode : Nat) : Nat → Nat → MachineState → IO Unit
  | 0, _, _ => throw (IO.userError "no sink within the execution budget")
  | remaining+1, k, s => do
    let priority := fun i => match mode with
      | 0 => false
      | 1 => true
      | _ => (i + k) % 3 == 1
    let d : Delay (Direct.Cell (2*2)) MarbleRelay.Order :=
      ⟨priority,fun _ j => if mode == 2 then (j+k)%3 else 0⟩
    match s.pos with
    | .terminal (some (head,q)) =>
      let x := inspect (n := 2) s.bits 0
      let y := inspect (n := 2) s.bits 1
      unless head == 0 && q == 1 && x && y == bit && k == (if bit then 170 else 225) do
        throw (IO.userError "bad terminal record")
      IO.println s!"schedule {mode}, writer {bit.toNat}, calls {k}, tape {x.toNat}{y.toNat}, head {head}, state {q}"
    | .terminal none => throw (IO.userError "invalid exit")
    | .inlet _ _ =>
      let some t := pass pair (Direct.board (writer bit)) s d |
        throw (IO.userError "room stalled")
      drive bit mode remaining (k+1) t

def main : IO Unit := do
  for mode in [:3] do
    for bit in [false,true] do
      drive bit mode 500 0 (ready (entry 0 (slot (0 : Fin 2) false))
        (memory Direct.Writers.blank))
