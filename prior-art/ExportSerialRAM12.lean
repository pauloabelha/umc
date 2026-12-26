import SerialRAM12Native

open Lean PriorArt Certificate MarbleCore.SerialRAM12

def rawPosition : Certificate.Position → Int
  | .inlet s p => Int.ofNat (2*s+p)
  | .exit o => -2-Int.ofNat o

/-- Export actual Lean typed elaboration, not the expected reference
table. The independent executable test must compare all 576 values. -/
def main : IO Unit := do
  let c := TypedElaboration.flatten blueprint
  let wires := c.sites.flatMap fun site => site.wires.map rawPosition
  let entries := [loadEntry,storeEntry,setAddressEntry 0,setAddressEntry 1].map rawPosition
  IO.println (Json.mkObj [
    ("sites",toJson c.sites.length),("exitCount",toJson c.exitCount),
    ("wire",toJson wires),("entries",toJson entries)]).compress
