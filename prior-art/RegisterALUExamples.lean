import RegisterALU
namespace MarbleCore.RegisterALUExamples
open PriorArt Certificate Common RegisterALU

/-- Actual mixed write/add/read chain. No reload of the physical
register or its return banks between external calls. -/
def writeAddRead : Option Config := do
  let t ← run (advance circuit) 18 (beginState false false .aw1)
  let u ← run (advance circuit) 130 ⟨entry .add0,t.state⟩
  run (advance circuit) 36 ⟨entry .br,u.state⟩

set_option maxRecDepth 30000
set_option maxHeartbeats 0
example : writeAddRead = some (finishState true true .br) := by decide +kernel

/-- Sever the first add entry; it may appear to report carry zero,
but the actual register update and exact first-exit trace must fail. -/
def broken : Circuit :=
  ⟨circuit.sites.modify 40 (fun s => {s with wires := s.wires.set 2 (.exit 8)}),11⟩

example :
    check broken ⟨beginState true false .add0,finishState true false .add0,130⟩ = false :=
  by decide +kernel

end MarbleCore.RegisterALUExamples
