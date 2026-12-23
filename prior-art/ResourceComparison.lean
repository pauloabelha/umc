import BickfordExample
import Basis
import Substitution
import Footprint
import UMCObservable

/-!
# Resource comparison in a common primitive basis

Counts are counts of switch sites or switch crossings, not wire hops,
ball releases, stored-state bits at a checkpoint, or physical joules.
The literal expansion is not a globally optimized compiler.
-/
namespace PriorArt.ResourceComparison

open PriorArt.BickfordRefinement PriorArt.BickfordSchema
open PriorArt.BickfordExample

/-- The accounting observer categorizes one native event based solely on
its pre-event physical position. It does not affect the step. -/
def isCrossing : BoardPhase n w → Bool
  | .active _ (.active c) _ =>
    match c.port with | .exit _ => false | _ => true
  | _ => false

/-- Run the actual native executor and separately accumulate switch
crossings and explicit wire/dispatch events. -/
def countRun (table : Fin n → Bool → Rule n) : Nat → BoardPhase n w →
    Option (BoardPhase n w × Nat × Nat)
  | 0,s => some (s,0,0)
  | k+1,s => do
    let next ← boardAdvance table s
    let (f,crossings,wires) ← countRun table k next
    return (f,crossings+(isCrossing s).toNat,wires+(!isCrossing s).toNat)

/-- Erasing the accounting annotation yields exactly the native trace. -/
theorem countRun_erases (table : Fin n → Bool → Rule n) (k : Nat)
    (s : BoardPhase n w) :
    (countRun table k s).map Prod.fst = Common.run (boardAdvance table) k s := by
  induction k generalizing s with
  | zero => rfl
  | succ k ih =>
    cases h : boardAdvance table s with
    | none => simp [countRun,Common.run,h]
    | some next =>
      have tail := ih next
      cases e : countRun table k next with
      | none => simp [e] at tail; simp [countRun,Common.run,h,e,←tail]
      | some result => simp [countRun,Common.run,h,e,←tail]

def countedUnary (k : Nat) :
    Option ((Control 3 3 × List (Option Bool)) × Nat × Nat) :=
  do
    let (f,crossings,wires) ← countRun eraseUnary k (.ready (compile input))
    let outcome ← observe f
    return (outcome,crossings,wires)

set_option maxRecDepth 30000 in
set_option maxHeartbeats 5000000 in
theorem native_counts :
    countedUnary 334 = some ((.halted 1,[some false,some false,some false]),315,19) :=
  by decide +kernel

/-- Context substitution in arbitrary fixed wiring, not merely one
isolated crossing. The verified two-site local contract is obtained
from Substitution.Example.pair_contract. -/
theorem pair_context_iff {Site E : Type} [DecidableEq Site]
    (wire : Site → Basis.Mouth × Bool → Network.Position Site Basis.Mouth E)
    (a f : Substitution.Boundary Site Basis.Mouth E Bool) :
    (∃ k, Common.run (Network.advance ⟨fun _ => Substitution.Example.pairSpec,wire⟩) k a = some f) ↔
    (∃ k, Common.run (Substitution.advance (fun _ => Substitution.Example.pair) wire) k
      (.boundary a) = some (.boundary f)) :=
  Substitution.context_iff _ _ _ 2 (fun _ => Substitution.Example.pair_contract) a f

theorem native_sites (a : Tape n w) (i : Fin w) :
    4 * ((compile a).rings i).length = 12*n :=
  site_count a i

/-- Literal substitution: two S/L sites for each actual double switch,
no reuse of a substituted site by another original switch. -/
def pairSites (n : Nat) : Nat := 2*(12*n)

theorem substituted_sites (a : Tape n w) (i : Fin w) :
    2 * (4 * ((compile a).rings i).length) = 24*n := by
  rw [site_count]
  omega

theorem footprint_comparison (n : Nat) (positive : 0 < n) :
    20*n+1 < pairSites n := by
  unfold pairSites
  omega

namespace Flat
open PriorArt.Certificate

/-- A double-switch output wire is routed to a public LINE entrance of
the corresponding half of the replacement pair. Its BRANCH entrance
is internal, fed only by the other half's LINE output. -/
def liftPosition : Position → Position
  | .inlet site mouth => .inlet (2*site+mouth) 1
  | .exit rail => .exit rail

/-- Pair's first half (A) branches after a call to B, and conversely.
Every original output wire is retained with its correct port renaming. -/
def expandSite (i : Nat) (s : Site) : List Site :=
  [⟨Examples.sl, [liftPosition (s.wires[2]?.getD (.exit 7)),
                  liftPosition (s.wires[3]?.getD (.exit 7)),
                  .inlet (2*i+1) 0]⟩,
   ⟨Examples.sl, [liftPosition (s.wires[0]?.getD (.exit 7)),
                  liftPosition (s.wires[1]?.getD (.exit 7)),
                  .inlet (2*i) 0]⟩]

def expandFrom : Nat → List Site → List Site
  | _, [] => []
  | i, s::rest => expandSite i s ++ expandFrom (i+1) rest

theorem expand_count (i : Nat) (sites : List Site) :
    (expandFrom i sites).length = 2 * sites.length := by
  induction sites generalizing i with
  | nil => rfl
  | cons s rest ih => simp [expandFrom,expandSite,ih]; omega

def expandState (old : List Nat) : List Nat := old.flatMap (fun b => [b,b])

def expandConfig (old : Config) : Config := ⟨liftPosition old.pos,expandState old.state⟩

def expandClaim (cl : Claim) : Claim :=
  ⟨expandConfig cl.initial,expandConfig cl.expected,2*cl.steps⟩

def translated : Document :=
  let old := BickfordExample.Flat.document
  ⟨⟨expandFrom 0 old.circuit.sites,old.circuit.exitCount⟩,
    old.claims.map expandClaim⟩

theorem translated_site_count : translated.circuit.sites.length = 72 := by decide +kernel

set_option maxRecDepth 30000 in
set_option maxHeartbeats 8000000 in
theorem translated_checked : checkDocument translated = true := by decide +kernel

theorem translated_allSix (cl : Claim) (mem : cl ∈ translated.claims) :
    Common.FirstExit (Certificate.advance translated.circuit)
      (fun s => Certificate.ready s = true) cl.initial cl.expected cl.steps :=
  document_sound translated translated_checked cl mem

/-- Break internal LINE wire in first replacement. This destroys one
primitive pair traversal and cannot satisfy the certificate. -/
def translated_cut : Document :=
  {translated with circuit :=
    {translated.circuit with sites :=
      translated.circuit.sites.modify 0 (fun s => {s with wires := s.wires.set 2 (.exit 7)})}}

set_option maxRecDepth 30000 in
set_option maxHeartbeats 8000000 in
theorem translated_cut_rejected : checkDocument translated_cut = false := by decide +kernel

/-- Rebase one complete, already checked standalone cell. Its ordinary
left/right exit is wired to the adjacent cell's read inlet for the next
state; at boundaries the requested output remains a separate capacity
exit. This is a concrete board of the independently reconstructed
Bickford cell, not a recovered historical Bickford netlist. -/
def boardWire (width cell : Nat) : Position → Position
  | .inlet site mouth => .inlet (36*cell+site) mouth
  | .exit rail =>
    if 1 ≤ rail && rail ≤ 3 && 0 < cell then
      .inlet (36*(cell-1)+4*(rail-1)) 0
    else if 4 ≤ rail && rail ≤ 6 && cell+1 < width then
      .inlet (36*(cell+1)+4*(rail-4)) 0
    else .exit (8*cell+rail)

def nativeBoard (width : Nat) : Circuit :=
  let localSites := BickfordExample.Flat.circuit.sites
  ⟨(List.range width).flatMap (fun cell =>
    localSites.map (fun s => {s with wires := s.wires.map (boardWire width cell)})),
    8*width⟩

def boardRetained (width : Nat) (tape : Nat → Bool) : List Nat :=
  (List.range width).flatMap (fun cell => BickfordExample.Flat.retained (tape cell))

def nativeBoardUnary : Document :=
  ⟨nativeBoard 3, [⟨⟨.inlet 36 0,boardRetained 3 (fun x => x==1)⟩,
    ⟨.exit 8,boardRetained 3 (fun _ => false)⟩,315⟩]⟩

set_option maxRecDepth 100000 in
set_option maxHeartbeats 20000000 in
theorem nativeBoard_checked : checkDocument nativeBoardUnary = true := by decide +kernel

def translatedBoardUnary : Document :=
  ⟨⟨expandFrom 0 nativeBoardUnary.circuit.sites,nativeBoardUnary.circuit.exitCount⟩,
    nativeBoardUnary.claims.map expandClaim⟩

theorem boardCounts :
    nativeBoardUnary.circuit.sites.length = 108 ∧
      translatedBoardUnary.circuit.sites.length = 216 := by decide +kernel

set_option maxRecDepth 100000 in
set_option maxHeartbeats 40000000 in
theorem translatedBoard_checked : checkDocument translatedBoardUnary = true := by decide +kernel

theorem translatedBoard_contract (cl : Claim) (mem : cl ∈ translatedBoardUnary.claims) :
    Common.FirstExit (Certificate.advance translatedBoardUnary.circuit)
      (fun s => Certificate.ready s = true) cl.initial cl.expected cl.steps :=
  document_sound translatedBoardUnary translatedBoard_checked cl mem

end Flat

/-- Concrete equal-source comparison. Bickford's literal double-switch
expansion uses two primitive sites and two crossings per source
double switch. UMC's Direct raw run uses native S/L sites already. -/
theorem literal_unary_comparison :
    3*pairSites 3 = 216 ∧ 3*(20*3+1) = 183 ∧
    2*315 = 630 ∧ 405 < 630 := by decide

#print axioms countRun_erases
#print axioms native_counts
#print axioms pair_context_iff
#print axioms substituted_sites
#print axioms footprint_comparison
#print axioms Flat.expand_count
#print axioms Flat.translated_site_count
#print axioms Flat.translated_checked
#print axioms Flat.translated_allSix
#print axioms Flat.translated_cut_rejected
#print axioms Flat.nativeBoard_checked
#print axioms Flat.boardCounts
#print axioms Flat.translatedBoard_checked
#print axioms Flat.translatedBoard_contract
#print axioms literal_unary_comparison
end PriorArt.ResourceComparison
