import BickfordSchema
import CertificateExamples

/-!
# Concrete Bickford-basis replay of Pitt's unary-erasure example

The same three-state, binary source and three-cell input used in
PittRefinement.unaryOne_halt. Native event counts are not gear counts.
Also flatten this independently reconstructed Bickford cell into the
common finite certificate checker independently of the cyclic-list code.
-/
namespace PriorArt.BickfordExample

open PriorArt.BickfordRefinement
open PriorArt.BickfordSchema

def eraseUnary (q : Fin 3) (b : Bool) : Rule 3 :=
  match q.val,b with
  | 0,true => ⟨true,.right 0⟩
  | 0,false => ⟨false,.left 1⟩
  | 1,true => ⟨false,.left 1⟩
  | 1,false => ⟨false,.right 2⟩
  | _,_ => ⟨b,.halt⟩

def input : Tape 3 3 := ⟨.running 1 0,fun i => decide (i=1)⟩

def observe (target : BoardPhase 3 w) : Option (Control 3 w × List (Option Bool)) :=
  match target with
  | .ready b => some (b.control,(List.finRange w).map (readCell b))
  | .active _ _ _ => none

def replayExample (steps : Nat) : Option (Control 3 3 × List (Option Bool)) :=
  (Common.run (boardAdvance eraseUnary) steps (.ready (compile input))).bind observe

set_option maxRecDepth 30000 in
set_option maxHeartbeats 5000000 in
theorem unaryOne : replayExample 334 =
    some (.halted 1,[some false,some false,some false]) := by decide +kernel

set_option maxRecDepth 30000 in
set_option maxHeartbeats 5000000 in
theorem noExtraStep : replayExample 335 = none := by decide +kernel

def inputNarrow : Tape 3 2 := ⟨.running 1 0,fun i => decide (i=1)⟩

set_option maxRecDepth 30000 in
set_option maxHeartbeats 5000000 in
theorem narrowCapacity :
    (Common.run (boardAdvance eraseUnary) 74 (.ready (compile inputNarrow))).bind observe =
      some (.exhausted 1 (.right 0),[some false,some true]) := by decide +kernel

namespace Flat
open PriorArt.Certificate

/-- Four sites per ring station, ordered R B P Q. -/
def atIn (station part mouth : Nat) : Position := .inlet (4*station+part) mouth

def nextStation (station : Nat) : Nat := (station+1)%9

/-- Distinct exit rails: halt, three left destinations, three right
destinations; the eighth rail denotes an unused-port fault. -/
def exitId : Destination 3 → Nat
  | .halt => 0
  | .left q => 1+q.val
  | .right q => 4+q.val

def connectOutput (station : Nat) (rail : Bool) : Position :=
  match decodeDoor 3 station with
  | none => .exit 7
  | some d =>
    match wire eraseUnary d rail with
    | .finish out => .exit (exitId out)
    | .reenter d' => atIn (doorId d') 0 0

/-- Outlet order is mouth0/old0, mouth0/old1, mouth1/old0,
mouth1/old1. Each site owns its own retained bit. Every wire is static. -/
def stationSites (i : Nat) : List Site :=
  let j := nextStation i
  [⟨Examples.double, [atIn i 1 0,atIn i 2 0,atIn i 0 0,atIn j 0 1]⟩,
   ⟨Examples.double, [atIn j 0 0,atIn j 0 0,atIn i 3 0,atIn i 3 1]⟩,
   ⟨Examples.double, [atIn j 0 1,atIn i 1 1,.exit 7,.exit 7]⟩,
   ⟨Examples.double, [atIn i 1 1,connectOutput i true,atIn i 1 1,connectOutput i false]⟩]

def circuit : Circuit :=
  ⟨(List.range 9).flatMap stationSites,8⟩

def retained (b : Bool) : List Nat :=
  (List.range 9).flatMap (fun _ => [0,bitNat b,0,0])

def claim (q : Fin 3) (b : Bool) : Claim :=
  let r := eraseUnary q b
  ⟨⟨atIn q.val 0 0,retained b⟩,
   ⟨.exit (exitId r.next),retained r.write⟩,
   if r.write = !b then tau 3 else 2*tau 3⟩

def document : Document :=
  ⟨circuit,(List.finRange 3).flatMap (fun q => [claim q false,claim q true])⟩

set_option maxRecDepth 30000 in
set_option maxHeartbeats 5000000 in
theorem checked : checkDocument document = true := by decide +kernel

theorem allSix (cl : Claim) (h : cl ∈ document.claims) :
    Common.FirstExit (Certificate.advance document.circuit)
      (fun s => Certificate.ready s = true) cl.initial cl.expected cl.steps :=
  document_sound document checked cl h

/-- Cut the original station's new-bit read return path to a fault exit.
A genuine trace must now reject at least one of the six contracts. -/
def cutDocument : Document :=
  {document with circuit :=
    {circuit with sites :=
      circuit.sites.modify 3 (fun s => {s with wires := s.wires.set 1 (.exit 7)})}}

set_option maxRecDepth 30000 in
set_option maxHeartbeats 5000000 in
theorem cutRejected : checkDocument cutDocument = false := by decide +kernel

end Flat

#print axioms unaryOne
#print axioms noExtraStep
#print axioms narrowCapacity
#print axioms Flat.checked
#print axioms Flat.allSix
#print axioms Flat.cutRejected

end PriorArt.BickfordExample
