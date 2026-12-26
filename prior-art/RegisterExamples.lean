import RegisterBlueprint
namespace MarbleCore.RegisterExamples
open PriorArt Certificate Common TypedElaboration RegisterCell RegisterBank

/-- Removing the blind entry's actual wire destroys the read. -/
def brokenCell : Circuit :=
  ⟨circuit.sites.modify 1 (fun s => {s with wires := s.wires.set 2 (.exit 0)}),4⟩

example : check brokenCell ⟨beginState false .read,finishState false .read,visits false .read⟩ =
    false := by decide +kernel

example :
  check (bankCircuit 3)
    ⟨liftConfig [true] [false] (beginState true .write0),
      liftConfig [true] [false] (finishState true .write0),18⟩ = true := by decide +kernel

example :
  check (bankCircuit 3)
    ⟨liftConfig [true] [false] (beginState true .write0),
      liftConfig [false] [false] (finishState true .write0),18⟩ = false := by decide +kernel

/-- Complete write, externally relaunch read at the same cell with
the *actual* whole physical state from the write, then read the new bit. -/
def seqBank : Option Config := do
  let a ← run (advance (bankCircuit 3)) 18
    (liftConfig [true] [false] (beginState true .write0))
  run (advance (bankCircuit 3)) 12
    ⟨shiftPosition 1 (entry .read),a.state⟩

example : seqBank = some (liftConfig [true] [false] (finishState false .read)) := by decide +kernel

end MarbleCore.RegisterExamples
