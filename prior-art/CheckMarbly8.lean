import Marbly8Checked
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked

def readJson (path : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile path) >>= fromJson? (α:=α) with
  | .error e => throw (IO.userError e)
  | .ok d => return d

def main (args : List String) : IO UInt32 := do
  match args with
  | [c,l,r] =>
    let d ← readJson c Compact
    let layout ← readJson l Layout
    let rec ← readJson r GameReceipt
    if !observedSpec d layout rec then IO.eprintln "Rejected ISA reference/canonical observation"; return 1
    IO.println s!"Accepted independent ISA observation from {rec.start} to {rec.finish}"
    if !replayCheck d rec then IO.eprintln "Rejected primitive checkpoint"; return 2
    IO.println s!"Accepted {rec.events.size} actual crossings, full ready state and first exit"
    return 0
  | [c,l,r,"chain"] =>
    let d ← readJson c Compact
    let layout ← readJson l Layout
    let rs ← readJson r (Array GameReceipt)
    if !fibonacciEndpoints d layout rs.toList then IO.eprintln "Rejected declared Fibonacci ROM/initial/final endpoints"; return 1
    if !fibonacciCheck d layout rs.toList then IO.eprintln "Rejected connected Fibonacci ISA/primitive chain"; return 2
    let mut i := 0
    for a in rs do
      i := i+1
      IO.println s!"Accepted instruction {i}: {a.events.size} leaf crossings, full canonical state"
    IO.println s!"Full connected named Fibonacci chain accepted ({rs.size} instructions), input zero, result B=89, mem[13]=89, actual HALT"
    return 0
  | _ => IO.eprintln "Usage: CheckMarbly8 circuit.json layout.json receipt.json [chain]"; return 4
