import TreeRAM12

namespace PriorArt.TreeRAM12
open Certificate HierarchicalReceipt Common OneBarrelReceiptAdapter

def wordWeight (v : Fin 4) : Nat := v.val % 2 + v.val / 2

def readCalls (a : Fin 2) (x y : Fin 4) : Nat :=
  24 + 4*(a.val + wordWeight (selector a x y))
def lowCalls (a : Fin 2) : Nat := 18 + 4*a.val
def highCalls (a : Fin 2) : Nat := 28 + 4*a.val
def addressCalls : Nat := 30

/-- Observe only the actual output wire at the RAM cut. A local bit seen
inside the component is not an externally available return value. -/
def cut (es : List Event) : List Nat :=
  es.filterMap fun e => match e.next with
    | .exit p => some p
    | .inlet _ _ => none

def contacts (es : List Event) : Nat :=
  (es.map (fun e => cost (e.inlet == 1))).sum

def meterCheck (c : Circuit) (s f : Config) (n : Nat) (transcript : List Nat) : Bool :=
  match trace c 200 s with
  | none => false
  | some (es,z) =>
    decide (z = f) && decide (es.length = n) &&
    decide (cut es = transcript) && decide (contacts es = 7*n)

set_option maxRecDepth 10000 in
theorem read_meter_checked :
    ∀ (a : Fin 2) (x y : Fin 4),
      meterCheck circuit (config readEntry a x y) (readExpected a x y)
        (readCalls a x y) [(selector a x y).val] = true := by decide

set_option maxRecDepth 10000 in
theorem low_meter_checked :
    ∀ (a : Fin 2) (x y : Fin 4),
      meterCheck circuit (config toggleLowEntry a x y) (lowExpected a x y)
        (lowCalls a) [4] = true := by decide

set_option maxRecDepth 10000 in
theorem high_meter_checked :
    ∀ (a : Fin 2) (x y : Fin 4),
      meterCheck circuit (config toggleHighEntry a x y) (highExpected a x y)
        (highCalls a) [4] = true := by decide

set_option maxRecDepth 10000 in
theorem address_meter_checked :
    ∀ (a : Fin 2) (x y : Fin 4),
      meterCheck circuit (config toggleAddressEntry a x y) (addressExpected a x y)
        addressCalls [4] = true := by decide

theorem meter_sound {c : Circuit} {s f : Config} {n : Nat} {transcript : List Nat}
    (h : certify c s f = true)
    (m : meterCheck c s f n transcript = true) :
    ∃ es, replay c es s = some f ∧
      FirstExit (advance c) (fun z => ready z = true) s f n ∧
      es.length = n ∧ cut es = transcript ∧ contacts es = 7*n := by
  unfold certify at h
  unfold meterCheck at m
  cases ht : trace c 200 s with
  | none => simp [ht] at m
  | some p =>
    rcases p with ⟨es,z⟩
    simp [ht] at h m
    obtain ⟨replay,first⟩ := nextBoundary_sound h.2
    refine ⟨es,replay,?_,m.1.1.2,m.1.2,m.2⟩
    rw [←m.1.1.2]
    exact first

/-- Blueprint derived from the exact wire table, with no new transition. -/
def blueprint : TypedElaboration.Blueprint (2*circuit.sites.length) circuit.exitCount :=
  FlatImport.importValid circuit (by decide) (by decide)

theorem blueprint_exact : TypedElaboration.flatten blueprint = circuit :=
  FlatImport.flatten_import circuit _ _

theorem read_metered (a : Fin 2) (x y : Fin 4) :
    ∃ es, replay circuit es (config readEntry a x y) = some (readExpected a x y) ∧
      FirstExit (advance circuit) (fun z => ready z = true)
        (config readEntry a x y) (readExpected a x y) (readCalls a x y) ∧
      es.length = readCalls a x y ∧ cut es = [(selector a x y).val] ∧
      contacts es = 7*readCalls a x y :=
  meter_sound (reads_checked a x y) (read_meter_checked a x y)

/-- The native model can start from any matched state, not just an
initializer. The pending helper debt remains in the native state. -/
theorem read_native (a : Fin 2) (x y : Fin 4) (v : Native)
    (matchv : FullMatches circuit (config readEntry a x y) v) (d : Nat → Schedule) :
    ∃ es next count,
      cut es = [(selector a x y).val] ∧ es.length = readCalls a x y ∧
      Metered circuit es d v next count ∧ FullMatches circuit (readExpected a x y) next ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire circuit) d
        (readCalls a x y) v = some next ∧
      ((List.range circuit.sites.length).map count).sum +
        ((List.range circuit.sites.length).map (fun i => debt (next.stages i 0))).sum =
      7*readCalls a x y + ((List.range circuit.sites.length).map (fun i => debt (v.stages i 0))).sum := by
  obtain ⟨es,rep,_first,len,cutEq,totalCost⟩ := read_metered a x y
  have shared : Shared circuit := sharedCheck_sound (by decide)
  obtain ⟨next,count,hist,matched⟩ := replay_metered shared rep matchv.1 d
  have allMatch : FullMatches circuit (readExpected a x y) next :=
    ⟨matched,(replay_length rep).trans matchv.2⟩
  have run := metered_run hist
  rw [len] at run
  have total := sum_balance hist (List.range circuit.sites.length)
  rw [actual_budget rep] at total
  change _ = contacts es + _ at total
  rw [totalCost] at total
  exact ⟨es,next,count,cutEq,len,hist,allMatch,run,total⟩

/-- Negative control: merge all four read outlets into zero. The rest
of the mechanism is literally unchanged. -/
def eraseWord (p : Position) : Position :=
  match p with
  | .exit n => .exit (if n < 4 then 0 else n)
  | _ => p

def mergedCut : Circuit :=
  ⟨circuit.sites.map fun s => {s with wires := s.wires.map eraseWord},5⟩

def observedCut (c : Circuit) (s : Config) : Option (List Nat) :=
  (trace c 200 s).map (cut ∘ Prod.fst)

example : observedCut circuit (config readEntry 0 0 0) = some [0] := by decide
example : observedCut circuit (config readEntry 0 1 0) = some [1] := by decide
example : observedCut mergedCut (config readEntry 0 0 0) = some [0] := by decide
example : observedCut mergedCut (config readEntry 0 1 0) = some [0] := by decide
example : certify mergedCut (config readEntry 0 1 0) (readExpected 0 1 0) = false := by decide

def erasedEvent (c : Circuit) (s : Config) : Option Config := do
  let (es,_) ← trace c 200 s
  nextBoundaryReplay c ready es.dropLast s

example : erasedEvent circuit (config readEntry 0 1 0) = none := by decide

#print axioms read_metered
#print axioms blueprint_exact
#print axioms read_native
end PriorArt.TreeRAM12
