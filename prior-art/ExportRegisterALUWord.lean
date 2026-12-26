import RegisterALUWordNative
open Lean PriorArt.Certificate MarbleCore.RegisterALUWord

def encodePos : PriorArt.Certificate.Position → Int
  | .inlet i p => Int.ofNat (2*i+p)
  | .exit e => -2-Int.ofNat e

def exportWord (w : Nat) : Json :=
  let c := wordCircuit w
  Json.mkObj [
    ("width",toJson w),("sites",toJson c.sites.length),
    ("exitCount",toJson c.exitCount),
    ("wires",toJson (c.sites.flatMap (fun s => s.wires.map encodePos))),
    ("entries",toJson ((List.range (2+6*w)).map (fun p =>
      if hp : p < 2+6*w then publicCursor w ⟨p,hp⟩ else 0)))]

def main : IO Unit := IO.println (toJson ([1,2,4,8,32].map exportWord)).compress
