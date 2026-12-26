import RegisterBlueprint
import RegisterALUData

/-! Arithmetic on the *same* two RegCell stores exposed through
ordinary external read/write operations. Caller-return banks preserve
which continuation to follow when multiple callers share an entry.

The A/B stores occupy the original 16-switch cell each; the remaining
76 switches are actual marker and duplicate-return components. The
ALU uses the physical read/write paths, not a copy of the values.
-/
namespace MarbleCore.RegisterALU
open PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy
  TypedElaboration FlatImport OneBarrelReceiptAdapter
open MarbleCore.RegisterCell (readyState capture capture_replays senseCount lineCount wrap_entry_only)

inductive Op where
  | ar | aw0 | aw1 | br | bw0 | bw1 | add0 | add1
  deriving DecidableEq, Repr

def opCode : Op → Fin 8
  | .ar => 0
  | .aw0 => 1
  | .aw1 => 2
  | .br => 3
  | .bw0 => 4
  | .bw1 => 5
  | .add0 => 6
  | .add1 => 7

def positionCode (p : Nat) : Position :=
  if p < 216 then .inlet (p/2) (p%2) else .exit (p-216)

def circuit : Circuit :=
  ⟨RegisterALUData.routes.map (fun r => ⟨sl,r.map positionCode⟩),11⟩

theorem circuit_size : circuit.sites.length = 108 := by decide
theorem circuit_admissible : validSL circuit = true := by decide

/-- For each original RegCell wire, preserve its literal internal
destination, or redirect only an external boundary exit to its declared
caller-return continuation. Thus A/B are indeed the original
components, not an abstract duplicate register. -/
def embeddedWire (which : Bool) (s : Fin 16) (p : Fin 3) : Option Nat := do
  let r ← MarbleCore.RegisterCell.routes[s.val]?
  let d ← r[p.val]?
  if d < 32 then some (32*which.toNat+d) else
    let v ← RegisterALUData.continuation[which.toNat]?
    v[d-32]?

theorem preserves_register_wires (which : Bool) (s : Fin 16) (p : Fin 3) :
    RegisterALUData.routes[16*which.toNat+s.val]?.bind (fun r => r[p.val]?) =
      embeddedWire which s p := by
  cases which <;>
    revert s p <;> decide +kernel

def internalBlueprint : Blueprint 216 11 :=
  importValid circuit (by decide) circuit_admissible

def entryMap (p : Fin 8) : Fin 216 :=
  if p.val = 0 then 69 else if p.val = 1 then 19 else if p.val = 2 then 27
  else if p.val = 3 then 141 else if p.val = 4 then 185 else if p.val = 5 then 201
  else if p.val = 6 then 81 else 93

def blueprint : Blueprint 8 11 :=
  .wrap internalBlueprint entryMap Sum.inr

theorem flatten_exact : flatten blueprint = circuit := by
  rw [blueprint,wrap_entry_only]
  exact flatten_import circuit (by decide) circuit_admissible

theorem count_exact : count blueprint = 108 := imported_count 108 11 (by decide) _

theorem entry_data (p : Fin 8) :
    RegisterALUData.entries[p.val]? = some (entryMap p).val := by
  revert p
  decide +kernel

def entry (op : Op) : Position := positionCode (entryMap (opCode op)).val

theorem enter_exact (op : Op) :
    encodeEntry (enter blueprint (opCode op)) = entry op := by
  have eq := (balancedExpose 108 (by decide)).input_eq (entryMap (opCode op))
  change Position.inlet
      (enter (balancedExpose 108 (by decide)).blueprint (entryMap (opCode op))).1.val
      (enter (balancedExpose 108 (by decide)).blueprint (entryMap (opCode op))).2.val = _
  rw [eq.1,eq.2]
  cases op <;> decide

def pairReady (a b : Bool) : List Nat :=
  readyState a ++ readyState b ++ RegisterALUData.markerReady

theorem pairReady_size (a b : Bool) : (pairReady a b).length = 108 := by
  cases a <;> cases b <;> decide

def resultBit (a b c : Bool) : Bool := (a != b) != c
def carryBit (a b c : Bool) : Bool := decide (1 < a.toNat+b.toNat+c.toNat)

theorem arithmetic_bit (a b c : Bool) :
    a.toNat+b.toNat+c.toNat = (resultBit a b c).toNat+2*(carryBit a b c).toNat := by
  cases a <;> cases b <;> cases c <;> decide

/-- This spec is comparison only, never consulted by eventStep. -/
def result (a b : Bool) : Op → Bool × Bool × Nat
  | .ar => (a,b,a.toNat)
  | .aw0 => (false,b,2)
  | .aw1 => (true,b,3)
  | .br => (a,b,4+b.toNat)
  | .bw0 => (a,false,6)
  | .bw1 => (a,true,7)
  | .add0 => (a,resultBit a b false,8+(carryBit a b false).toNat)
  | .add1 => (a,resultBit a b true,8+(carryBit a b true).toNat)

def beginState (a b : Bool) (op : Op) : Config :=
  ⟨entry op,pairReady a b⟩
def finishState (a b : Bool) (op : Op) : Config :=
  let (a',b',out) := result a b op
  ⟨.exit out,pairReady a' b'⟩

/-- Caller-return overhead is explicit, not treated as a hidden
register read. This circuit has equal S/L counts for each case. -/
def perKind (a b : Bool) : Op → Nat
  | .ar => 18
  | .aw0 => if a then 9 else 4
  | .aw1 => if a then 4 else 9
  | .br => 18
  | .bw0 => if b then 13 else 8
  | .bw1 => if b then 8 else 13
  | .add0 => if a then 65 else 24
  | .add1 => if a then 30 else 71

def visits (a b : Bool) (op : Op) : Nat := 2*perKind a b op
def chargedContacts (a b : Bool) (op : Op) : Nat := 14*perKind a b op

def audit (a b : Bool) (op : Op) : Bool :=
  let initial := beginState a b op
  let final := finishState a b op
  check circuit ⟨initial,final,visits a b op⟩ &&
    match capture circuit (visits a b op) initial with
    | none => false
    | some (es,f) =>
      decide (f = final) &&
      decide (senseCount es = perKind a b op) &&
      decide (lineCount es = perKind a b op) &&
      decide ((es.map (fun e => cost (e.inlet == 1))).sum = chargedContacts a b op)

set_option maxRecDepth 30000
set_option maxHeartbeats 0
theorem audited (a b : Bool) (op : Op) : audit a b op = true := by
  cases a <;> cases b <;> cases op <;> decide +kernel

/-- The entire shared-state arithmetic cell implements every external
port and ADD call. Every physical register pair, all ten auxiliaries
per data cell, and every caller marker are in their stated boundary
state on exit. -/
theorem honesty (a b : Bool) (op : Op) :
    FirstExit (advance (flatten blueprint)) (fun s => ready s = true)
      (beginState a b op) (finishState a b op) (visits a b op) ∧
    ∃ es, replay (flatten blueprint) es (beginState a b op) = some (finishState a b op) ∧
      es.length = visits a b op ∧
      senseCount es = perKind a b op ∧ lineCount es = perKind a b op ∧
      (es.map (fun e => cost (e.inlet == 1))).sum = chargedContacts a b op := by
  rw [flatten_exact]
  have h := audited a b op
  simp only [audit,Bool.and_eq_true] at h
  have first := check_sound h.1
  cases z : capture circuit (visits a b op) (beginState a b op) with
  | none => simp [z] at h
  | some v =>
    rcases v with ⟨es,f⟩
    simp only [z,Bool.and_eq_true,decide_eq_true_eq] at h
    have rr := capture_replays z
    have eq := h.2.1.1.1
    subst f
    exact ⟨first,es,rr.1,rr.2,h.2.1.1.2,h.2.1.2,h.2.2⟩

/-- Arbitrarily switch between external read/write and ADD without any
retained-state reset. Only the declared external control entry is
selected once a previous operation has completed. -/
theorem two_calls (a b : Bool) (op next : Op) :
    let (a',b',_) := result a b op
    run (advance (flatten blueprint)) (visits a b op) (beginState a b op) =
      some (finishState a b op) ∧
    run (advance (flatten blueprint)) (visits a' b' next)
      ⟨entry next,(finishState a b op).state⟩ =
      some (finishState a' b' next) := by
  dsimp only
  exact ⟨(honesty a b op).1.result, (honesty _ _ next).1.result⟩

theorem native_honesty (a b : Bool) (op : Op) {x : Native}
    (same : FullMatches (flatten blueprint) (beginState a b op) x)
    (schedule : Nat → Schedule) :
    let c := flatten blueprint
    ∃ es y contact, Metered c es schedule x y contact ∧
      es.length = visits a b op ∧ FullMatches c (finishState a b op) y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) schedule es.length x = some y ∧
      ((List.range c.sites.length).map contact).sum +
        ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =
      chargedContacts a b op +
        ((List.range c.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  obtain ⟨_,es,rr,len,_,_,charged⟩ := honesty a b op
  obtain ⟨y,cnt,hist,m⟩ := replay_metered (flatten_shared blueprint) rr same.1 schedule
  have hlen := (replay_length rr).trans same.2
  have total := sum_balance hist (List.range (flatten blueprint).sites.length)
  rw [actual_budget rr,charged] at total
  exact ⟨es,y,cnt,hist,len,⟨m,hlen⟩,metered_run hist,total⟩

#print axioms preserves_register_wires
#print axioms flatten_exact
#print axioms enter_exact
#print axioms arithmetic_bit
#print axioms audited
#print axioms honesty
#print axioms two_calls
#print axioms native_honesty
end MarbleCore.RegisterALU
