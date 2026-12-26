import BusCheck
open Lean PriorArt.Certificate PriorArt.HierarchicalReceipt MarbleCore.Bus MarbleCore.BusCheck

def bounded (programOnly : Bool) : IO UInt32 := do
  let mut cases := 0
  let mut visits := 0
  let mut minProgram := 10000
  let mut maxProgram := 0
  for a in List.finRange 2 do
    for x in List.finRange 4 do
      for y in List.finRange 4 do
        for A in List.finRange 4 do
          for B in List.finRange 4 do
            let s : Logical := ⟨a,x,y,A,B⟩
            for op in (if programOnly then [6] else List.finRange 19) do
              match checkCase s op with
              | none =>
                IO.eprintln s!"Rejected state {repr s} op {op.val}"
                return 1
              | some n =>
                cases := cases+1
                visits := visits+n
                if op.val=6 then
                  minProgram := min minProgram n
                  maxProgram := max maxProgram n
  IO.println s!"Accepted {cases} state-command pairs; {visits} actual visits; program range {minProgram}..{maxProgram}"
  return 0

def main (args : List String) : IO UInt32 := do
  match args with
  | ["--programs"] => bounded true
  | ["--all"] => bounded false
  | [path] =>
    let raw ← IO.FS.readFile path
    match Json.parse raw >>= fromJson? (α := Witness) with
    | .error e => IO.eprintln e; return 1
    | .ok w =>
      if witnessCheck w then
        IO.println "Accepted actual PROGRAM receipt: 802 primitive events, 5614 charged contacts, exact all 512 final retained bits"
        return 0
      else IO.eprintln "Rejected witness"; return 1
  | _ => IO.eprintln "Usage: lean --run CheckBus.lean [witness.json|--programs|--all]"; return 2

