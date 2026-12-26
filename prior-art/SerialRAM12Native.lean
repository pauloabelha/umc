import SerialRAM12

namespace MarbleCore.SerialRAM12
open PriorArt Certificate HierarchicalReceipt Common OneBarrelReceiptAdapter
set_option maxRecDepth 30000
set_option maxHeartbeats 2000000

/-- The actual composed layout has a typed Blueprint with exactly the
same physical leaf identity and every one of the 576 wires. -/
def blueprint : TypedElaboration.Blueprint (2*layout.sites.length) layout.exitCount :=
  FlatImport.importValid layout (by rw [layout_count]; decide) layout_valid

theorem blueprint_exact : TypedElaboration.flatten blueprint = layout :=
  FlatImport.flatten_import _ _ _

/-- The accepted operation incurs exactly the declared potential from a
matched boundary, for every admissible native schedule. Actual pending
helper states persist through every subsequent bit/call. -/
theorem audit_native {s f : Config} {n : Nat} {cut : List CutWrite}
    (h : audit s f n cut = true)
    (v : Native) (same : FullMatches layout s v) (d : Nat → Schedule) :
    ∃ es next count,
      es.length = n ∧ transcript es = cut ∧
      Metered layout es d v next count ∧ FullMatches layout f next ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire layout) d n v = some next ∧
      ((List.range layout.sites.length).map count).sum +
        ((List.range layout.sites.length).map (fun i => debt (next.stages i 0))).sum =
      7*n + ((List.range layout.sites.length).map (fun i => debt (v.stages i 0))).sum := by
  obtain ⟨es,rep,_,len,cutEq,totalCost⟩ := audit_sound h
  have shared : Shared layout := by rw [← blueprint_exact]; exact flatten_shared blueprint
  obtain ⟨next,count,hist,matched⟩ := replay_metered shared rep same.1 d
  have allMatch : FullMatches layout f next := ⟨matched,(replay_length rep).trans same.2⟩
  have run := metered_run hist
  rw [len] at run
  have total := sum_balance hist (List.range layout.sites.length)
  rw [actual_budget rep] at total
  change _ = TreeRAM12.contacts es + _ at total
  rw [totalCost] at total
  exact ⟨es,next,count,len,cutEq,hist,allMatch,run,total⟩

/-- Sabotage the data-carrying LOAD boundary: all external register W1
entries are redirected to the same register's W0. Local bit data and
other routes are unchanged, so no observer can repair the lost value. -/
def mergeLoadBit (p : Position) : Position :=
  if p = call (extReg 0) .write1 then call (extReg 0) .write0
  else p

def mergedLayout : Circuit := ⟨
  layout.sites.map fun s => {s with wires := s.wires.map mergeLoadBit},layout.exitCount⟩

def mergedLoad : Option (List Event × Config) :=
  TreeRAM12.trace mergedLayout 200 (config loadEntry 0 1 0 0)

example :
    (mergedLoad.map Prod.snd) = some (config (.exit 0) 0 1 0 0) := by decide +kernel

example :
    (mergedLoad.map (transcript ∘ Prod.fst)) = some [⟨extReg 0,0⟩,⟨extReg 1,0⟩] := by decide +kernel

example :
    (mergedLoad.map Prod.snd) ≠ some (loadExpected 0 1 0 0) := by decide +kernel

def deleteExteriorWrite (es : List Event) : List Event :=
  match es with
  | [] => []
  | e::tail => if (boundaryWrite e).isSome then tail else e::deleteExteriorWrite tail

/-- The accepted trace cannot omit the actual first data-bearing
crossing and let the observer invent it. -/
example :
    (do
      let (es,_) ← TreeRAM12.trace layout 200 (config loadEntry 0 1 0 0)
      nextBoundaryReplay layout ready (deleteExteriorWrite es) (config loadEntry 0 1 0 0)) = none := by
  decide +kernel

#print axioms blueprint_exact
#print axioms audit_native
end MarbleCore.SerialRAM12
