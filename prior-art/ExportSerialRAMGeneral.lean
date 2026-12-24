import SerialGeneralNative

open Lean PriorArt Certificate MarbleCore.SerialRAMGenerator

def encodePosition : Certificate.Position → Int
  | .inlet s p => Int.ofNat (2*s+p)
  | .exit o => -2-Int.ofNat o

def exportShape (s : Shape) (hw : 0 < s.w) : Json :=
  let c := TypedElaboration.flatten (blueprint s hw)
  let wires := c.sites.flatMap fun site => site.wires.map encodePosition
  let entries := [loadEntry s,storeEntry s] ++
    ((List.range s.k).flatMap fun d => [setAddressBitEntry s d 0,setAddressBitEntry s d 1])
  let wordsImage := (List.range (words s)).map (fun a => (a+1)%2^s.w)
  let a := words s-1
  let d := 2^s.w-1
  Json.mkObj [
    ("k",toJson s.k),("w",toJson s.w),("sites",toJson c.sites.length),
    ("exitCount",toJson c.exitCount),("wire",toJson wires),
    ("entries",toJson (entries.map encodePosition)),
    ("address",toJson a),("memory",toJson wordsImage),("register",toJson d),
    ("initial",toJson (retained s a wordsImage d))]

def main : IO Unit := do
  IO.println (toJson [
    exportShape ⟨0,2⟩ (by decide), exportShape ⟨1,2⟩ (by decide),
    exportShape ⟨1,3⟩ (by decide), exportShape ⟨2,2⟩ (by decide),
    exportShape ⟨3,1⟩ (by decide)]).compress
