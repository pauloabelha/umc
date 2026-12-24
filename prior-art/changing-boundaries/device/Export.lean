import BoundaryLocal
import Flag

open PriorArt.BoundaryLocal

def symbol : Option Bool → Nat
  | none => 0
  | some b => b.toNat + 1

def code : Memory 2 → Nat
  | .tile x y => symbol x + 4 * symbol y
  | .control h => 4 * h.q.val + 2 * h.read.toNat + h.phase.toNat

def side (b : Bool) := if b then "R" else "L"
def opName : Request → String
  | .push b => s!"push{b.toNat}"
  | .pop => "pop"
  | .reset => "reset"
def response : Reply → String
  | .pushed => "pushed"
  | .popped none => "empty"
  | .popped (some b) => s!"bit{b.toNat}"
  | .restored => "restored"
def input : Port → String
  | .gate i => s!"gate{i.toNat}"
  | .landed d r => side d ++ response r
  | .outward op => opName op
  | .inward r => response r
def output : Wire → String
  | .launch d op => side d ++ opName op
  | .farther op => opName op
  | .nearer r => response r
  | .again i => s!"gate{i.toNat}"
  | .exit => "z"

def emit (role : String) (p : Port) (old : Memory 2) : Option (Wire × Memory 2) → IO Unit
  | none => throw (IO.userError "unexpected empty row")
  | some (w,b) => IO.println s!"{role} {input p} {code old} {code b} {output w}"

def replies : List Reply := [.pushed,.popped none,.popped (some false),.popped (some true),.restored]
def bits := [false,true]
def symbols : List (Option Bool) := [none,some false,some true]

def main : IO Unit := do
  let ops : List Request := [.push false,.push true,.pop,.reset]
  for seed in symbols do
    for live in symbols do
      for p in ops.map Port.outward ++ replies.map Port.inward do
        emit "tile" p (.tile live seed) (tileVisit live seed p)
  for q in ([0,1] : List (Fin 2)) do
    for b in bits do
      for phase in bits do
        let h : Head 2 := ⟨q,b,phase⟩
        for p in bits.map Port.gate ++ bits.flatMap (fun d => replies.map (Port.landed d)) do
          emit "hub" p (.control h) (hubVisit (Cocke.Examples.writer true) ⟨0,false,false⟩ h p)
  for i in [0:10] do
    let (a,b,c) := Direct.flagGraph.read 1024 i
    let x := (Direct.flag false).read 1024 i
    IO.println s!"flag {x.toNat} {a} {b} {c}"
