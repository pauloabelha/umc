import CallMuxTyped
open Lean PriorArt.Certificate MarbleCore.CallMux
def encodePos : PriorArt.Certificate.Position → Int
  | .inlet i p => Int.ofNat (2*i+p)
  | .exit e => -2-Int.ofNat e
def exportMux (n : Nat) (b : Bool) : Json :=
  let c := circuit n b
  Json.mkObj [("n",toJson n),("target",toJson b),("sites",toJson c.sites.length),
    ("wires",toJson (c.sites.flatMap (fun s => s.wires.map encodePos))),
    ("entries",toJson ((List.range n).map (fun i => 8*i+1))),
    ("start0",toJson (start n 0 false).state),("start1",toJson (start n 0 true).state)]
def main : IO Unit := IO.println (toJson ([1,2,4,8,32].flatMap fun n => [false,true].map (exportMux n))).compress
