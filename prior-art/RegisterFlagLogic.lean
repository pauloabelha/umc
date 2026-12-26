import RegisterBlueprint
import RegisterFlagLogicData
import RippleSeries

/-! Arithmetic and bitwise logic on the *same* two RegCell stores exposed through
ordinary external read/write operations. Caller-return banks preserve
which continuation to follow when multiple callers share an entry.

The A/B stores occupy the original 16-switch cell each; the remaining
332 switches are actual marker and duplicate-return components. The
ALU uses the physical read/write paths, not a copy of the values.
-/
set_option maxRecDepth 60000
set_option maxHeartbeats 0

namespace MarbleCore.RegisterFlagLogic
open PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy
  TypedElaboration FlatImport OneBarrelReceiptAdapter
open MarbleCore.RegisterCell (readyState capture capture_replays senseCount lineCount wrap_entry_only)

inductive Op where
  | ar | aw0 | aw1 | br | bw0 | bw1 | add0 | add1 | and | or | xor | sub0 | sub1 | cmp0 | cmp1 | eq0 | eq1 | shl0 | shl1 | shr0 | shr1
  deriving DecidableEq, Repr

def opCode : Op → Fin 21
  | .ar => 0
  | .aw0 => 1
  | .aw1 => 2
  | .br => 3
  | .bw0 => 4
  | .bw1 => 5
  | .add0 => 6
  | .add1 => 7
  | .and => 8
  | .or => 9
  | .xor => 10
  | .sub0 => 11
  | .sub1 => 12
  | .cmp0 => 13
  | .cmp1 => 14
  | .eq0 => 15
  | .eq1 => 16
  | .shl0 => 17
  | .shl1 => 18
  | .shr0 => 19
  | .shr1 => 20

def positionCode (p : Nat) : Position :=
  if p < 728 then .inlet (p/2) (p%2) else .exit (p-728)

def circuit : Circuit :=
  ⟨RegisterFlagLogicData.routes.map (fun r => ⟨sl,r.map positionCode⟩),24⟩

theorem circuit_size : circuit.sites.length = 364 := by decide
theorem circuit_admissible : validSL circuit = true := by decide

/-- For each original RegCell wire, preserve its literal internal
destination, or redirect only an external boundary exit to its declared
caller-return continuation. Thus A/B are indeed the original
components, not an abstract duplicate register. -/
def embeddedWire (which : Bool) (s : Fin 16) (p : Fin 3) : Option Nat := do
  let r ← MarbleCore.RegisterCell.routes[s.val]?
  let d ← r[p.val]?
  if d < 32 then some (32*which.toNat+d) else
    let v ← RegisterFlagLogicData.continuation[which.toNat]?
    v[d-32]?

theorem preserves_register_wires (which : Bool) (s : Fin 16) (p : Fin 3) :
    RegisterFlagLogicData.routes[16*which.toNat+s.val]?.bind (fun r => r[p.val]?) =
      embeddedWire which s p := by
  cases which <;>
    revert s p <;> decide +kernel

def internalBlueprint : Blueprint 728 24 :=
  importValid circuit (by decide) circuit_admissible

def entryMap (p : Fin 21) : Fin 728 :=
  if p.val = 0 then 69 else
  if p.val = 1 then 19 else
  if p.val = 2 then 27 else
  if p.val = 3 then 357 else
  if p.val = 4 then 617 else
  if p.val = 5 then 673 else
  if p.val = 6 then 81 else
  if p.val = 7 then 93 else
  if p.val = 8 then 105 else
  if p.val = 9 then 117 else
  if p.val = 10 then 129 else
  if p.val = 11 then 141 else
  if p.val = 12 then 153 else
  if p.val = 13 then 165 else
  if p.val = 14 then 177 else
  if p.val = 15 then 189 else
  if p.val = 16 then 201 else
  if p.val = 17 then 441 else
  if p.val = 18 then 453 else
  if p.val = 19 then 465 else 477

def blueprint : Blueprint 21 24 :=
  .wrap internalBlueprint entryMap Sum.inr

theorem flatten_exact : flatten blueprint = circuit := by
  rw [blueprint,wrap_entry_only]
  exact flatten_import circuit (by decide) circuit_admissible

theorem count_exact : count blueprint = 364 := imported_count 364 24 (by decide) _

theorem entry_data (p : Fin 21) :
    RegisterFlagLogicData.entries[p.val]? = some (entryMap p).val := by
  revert p
  decide +kernel

def entry (op : Op) : Position := positionCode (entryMap (opCode op)).val

theorem enter_exact (op : Op) :
    encodeEntry (enter blueprint (opCode op)) = entry op := by
  have eq := (balancedExpose 364 (by decide)).input_eq (entryMap (opCode op))
  change Position.inlet
      (enter (balancedExpose 364 (by decide)).blueprint (entryMap (opCode op))).1.val
      (enter (balancedExpose 364 (by decide)).blueprint (entryMap (opCode op))).2.val = _
  rw [eq.1,eq.2]
  cases op <;> decide

def pairReady (a b : Bool) : List Nat :=
  readyState a ++ readyState b ++ RegisterFlagLogicData.markerReady

theorem pairReady_size (a b : Bool) : (pairReady a b).length = 364 := by
  cases a <;> cases b <;> decide

def resultBit (a b c : Bool) : Bool := (a != b) != c
def carryBit (a b c : Bool) : Bool := decide (1 < a.toNat+b.toNat+c.toNat)

theorem arithmetic_bit (a b c : Bool) :
    a.toNat+b.toNat+c.toNat = (resultBit a b c).toNat+2*(carryBit a b c).toNat := by
  cases a <;> cases b <;> cases c <;> decide

/-- Subtraction is in-place B − A − borrow; a negative low-digit
    value is represented by its mod-2 bit and a positive outgoing borrow. -/
def borrowBit (a b c : Bool) : Bool := decide (b.toNat < a.toNat+c.toNat)
def differenceBit (a b c : Bool) : Bool := (a != b) != c

theorem subtraction_bit (a b c : Bool) :
    b.toNat+2*(borrowBit a b c).toNat =
      a.toNat+c.toNat+(differenceBit a b c).toNat := by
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
  | .and => (a,a && b,10)
  | .or => (a,a || b,11)
  | .xor => (a,a != b,12)
  | .sub0 => (a,differenceBit a b false,13+(borrowBit a b false).toNat)
  | .sub1 => (a,differenceBit a b true,13+(borrowBit a b true).toNat)

  | .cmp0 => (a,b,15+(borrowBit a b false).toNat)
  | .cmp1 => (a,b,15+(borrowBit a b true).toNat)
  | .eq0 => (a,b,17)
  | .eq1 => (a,b,17+(a == b).toNat)
  | .shl0 => (a,false,19+b.toNat)
  | .shl1 => (a,true,19+b.toNat)
  | .shr0 => (a,false,21+b.toNat)
  | .shr1 => (a,true,21+b.toNat)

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
  | .add0 => if a then 69 else 24
  | .add1 => if a then 30 else 75
  | .and => if a then 36 else if b then 53 else 48
  | .or => if a then (if b then 54 else 59) else 42
  | .xor => if a then 103 else 48
  | .sub0 => if a then 119 else 54
  | .sub1 => if a then 60 else 125

  | .cmp0 => if a then 108 else 66
  | .cmp1 => if a then 72 else 114
  | .eq0 => 78
  | .eq1 => if a then 138 else 132
  | .shl0 => if b then 93 else 60
  | .shl1 => if b then 66 else 99
  | .shr0 => if b then 109 else 72
  | .shr1 => if b then 78 else 115

def visits (a b : Bool) (op : Op) : Nat := 2*perKind a b op
def chargedContacts (a b : Bool) (op : Op) : Nat := 14*perKind a b op

def audit (a b : Bool) (op : Op) : Bool :=
  let initial := beginState a b op
  let final := finishState a b op
  match capture circuit (visits a b op) initial with
    | none => false
    | some (es,f) =>
      decide (f = final) &&
      decide (senseCount es = perKind a b op) &&
      decide (lineCount es = perKind a b op) &&
      decide ((es.map (fun e => cost (e.inlet == 1))).sum = chargedContacts a b op)

theorem audited (a b : Bool) (op : Op) : audit a b op = true := by
  cases a <;> cases b <;> cases op <;> decide +kernel

/-- The entire shared-state arithmetic cell implements every external
port and ADD, SUB, comparison, shifts and bitwise calls. Every physical register pair, all ten auxiliaries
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
  cases z : capture circuit (visits a b op) (beginState a b op) with
  | none => simp [audit,z] at h
  | some v =>
    rcases v with ⟨es,f⟩
    simp only [audit,z,Bool.and_eq_true,decide_eq_true_eq] at h
    have rr := capture_replays z
    have eq := h.1.1.1
    subst f
    have run := replay_sound rr.1
    rw [rr.2] at run
    have positive : 0 < visits a b op := by cases a <;> cases b <;> cases op <;> decide
    have finished : ready (finishState a b op) = true := by cases op <;> rfl
    have first := PriorArt.RippleSeries.run_first positive run finished
    exact ⟨first,es,rr.1,rr.2,h.1.1.2,h.1.2,h.2⟩

/-- Arbitrarily switch between external read/write and all arithmetic/logic operations without any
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
#print axioms subtraction_bit
#print axioms audited
#print axioms honesty
#print axioms two_calls
#print axioms native_honesty
end MarbleCore.RegisterFlagLogic
