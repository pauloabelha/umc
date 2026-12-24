import SharedAddressTradeoff

open Lean PriorArt Certificate MarbleCore.SharedAddress

def encodePos : Certificate.Position → Int
  | .inlet s p => Int.ofNat (2*s+p)
  | .exit e => -2-Int.ofNat e

def main : IO Unit := do
  let c := TypedElaboration.flatten blueprint
  let entries := (List.range 4).map (fun i => setMark (markId 4 0 i)) ++
    [dataEntry 4 .write0,dataEntry 4 .write1]
  IO.println (Json.mkObj [
    ("sites",toJson c.sites.length),("exitCount",toJson c.exitCount),
    ("wire",toJson (c.sites.flatMap fun s => s.wires.map encodePos)),
    ("entries",toJson (entries.map encodePos)),
    ("initial0",toJson (retained 4 false)),("initial1",toJson (retained 4 true))]).compress
