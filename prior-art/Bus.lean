import RegisterALUWordBridge
import SerialRAM12
import BusData

/-! Two-word, two-bit RAM on the same physical Reg-backed word used by
ADD. The old serial RAM's exterior D cells are absent: their input
ports are mapped to actual B bit read/write caller-return banks.
Program entry 6 uses real command caller markers to continue LOAD,
ADD0, STORE and the second LOAD (readback) through one fixed graph.
-/
namespace MarbleCore.Bus
open PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy
  TypedElaboration FlatImport OneBarrelReceiptAdapter
open MarbleCore.RegisterALUWord (wordCircuit)
open MarbleCore.RegisterBank (readyStateBank)

def positionCode (p : Nat) : Position :=
  if p < 1024 then .inlet (p/2) (p%2) else .exit (p-1024)

def circuit : Circuit :=
  ⟨BusData.routes.map (fun r => ⟨sl,r.map positionCode⟩),24⟩

set_option maxRecDepth 30000
set_option maxHeartbeats 0

theorem circuit_count : circuit.sites.length = 512 := by decide
theorem circuit_validSL : validSL circuit = true := by decide

/-- The command/transfer markers redirect only actual public ALU
returns. All 216 original internal S/L switches and wires remain. -/
def aluProject : Position → Position
  | .inlet i p => .inlet i p
  | .exit e => positionCode (BusData.aluExitProjection[e]?.getD 1046)

theorem alu_embeds :
    circuit.sites.take 216 =
      (wordCircuit 2).sites.map (fun s => ⟨s.component,s.wires.map aluProject⟩) := by
  decide +kernel

/-- The exact serial-memory region is preserved. The two old exterior
D cells (site160..191) are *not* instantiated: references to their
actual operation input ports are wired to corresponding A/B-word B
caller channels. This map is static and does not inspect any store. -/
def ramProject : Position → Position
  | .inlet i p =>
    if i < 160 then .inlet (216+i) p else
      let which := (i-160)/16
      let raw := 2*((i-160)%16)+p
      let op := if raw = 3 then 0 else if raw = 19 then 1 else 2
      positionCode (BusData.ramPortProjection[3*which+op]?.getD 1046)
  | .exit e => positionCode (BusData.ramExitProjection[e]?.getD 1046)

theorem ram_embeds :
    (circuit.sites.drop 216).take 160 =
      (SerialRAM12.layout.sites.take 160).map (fun s => ⟨s.component,s.wires.map ramProject⟩) := by
  decide +kernel

theorem marker_count : (circuit.sites.drop 376).length = 136 := by decide

def internalBlueprint : Blueprint 1024 24 :=
  importValid circuit (by decide) circuit_validSL

theorem entry_len : BusData.entries.length = 19 := by decide

theorem entries_bounded : BusData.entries.all (fun p => p < 1024) = true := by decide

def entryMap (p : Fin 19) : Fin 1024 :=
  let h : p.val < BusData.entries.length := by rw [entry_len]; exact p.isLt
  ⟨BusData.entries[p.val]'h,of_decide_eq_true
    ((List.all_eq_true.mp entries_bounded) _ (List.getElem_mem h))⟩

def blueprint : Blueprint 19 24 := .wrap internalBlueprint entryMap Sum.inr

def entry (p : Fin 19) : Position := positionCode (entryMap p).val

theorem flatten_exact : flatten blueprint = circuit := by
  rw [blueprint,RegisterCell.wrap_entry_only]
  exact flatten_import circuit (by decide) circuit_validSL

theorem count_exact : count blueprint = 512 := imported_count 512 24 (by decide) _

theorem enter_exact (p : Fin 19) :
    encodeEntry (enter blueprint p) = entry p := by
  have eq := (balancedExpose 512 (by decide)).input_eq (entryMap p)
  change Position.inlet (enter (balancedExpose 512 (by decide)).blueprint (entryMap p)).1.val
    (enter (balancedExpose 512 (by decide)).blueprint (entryMap p)).2.val = _
  rw [eq.1,eq.2]
  simp [entry,positionCode,(entryMap p).isLt]

/-- Logical view used only to state/check boundary values. A/B encode
in the original arithmetic word, address/memory in the actual first
ten serial RAM cells, and the outer markers always in their ready bank. -/
structure Logical where
  addr : Fin 2
  word0 : Fin 4
  word1 : Fin 4
  a : Fin 4
  b : Fin 4
  deriving DecidableEq, Repr

def operand (x : Fin 4) : RegisterALUWord.Operand :=
  fun i => (x.val / (2^i))%2 == 1

def ramBits (s : Logical) : List Bool :=
  (SerialRAM12.logical s.addr s.word0 s.word1 0).take 10

def retained (s : Logical) : List Nat :=
  RegisterALUWord.load 2 (operand s.a) (operand s.b) ++
    readyStateBank (ramBits s) ++ BusData.initialTemplate.drop 376

theorem retained_length (s : Logical) : (retained s).length = 512 := by
  unfold retained
  have h : (ramBits s).length = 10 := by
    simp [ramBits,SerialRAM12.logical,SerialRAM12.word]
  simp only [List.length_append,RegisterALUWord.load_count,RegisterBank.readyStateBank_length,h]
  decide

def selected (s : Logical) : Fin 4 := SerialRAM12.selected s.addr s.word0 s.word1

def store (s : Logical) (v : Fin 4) : Logical :=
  ⟨s.addr, if s.addr.val = 0 then v else s.word0,
    if s.addr.val = 1 then v else s.word1, s.a, s.b⟩

def addVal (a b : Fin 4) (c : Nat) : Fin 4 := ⟨(a.val+b.val+c)%4,by omega⟩
def addCarry (a b : Fin 4) (c : Nat) : Nat := (a.val+b.val+c)/4

def getBit (v : Fin 4) (i : Nat) : Nat := if i = 0 then v.val%2 else v.val/2

def setBit (v : Fin 4) (i : Nat) (b : Fin 2) : Fin 4 :=
  if i = 0 then ⟨2*(v.val/2)+b.val,by have := v.isLt; have := b.isLt; omega⟩
  else ⟨v.val%2+2*b.val,by have := v.isLt; have := b.isLt; omega⟩

/-- All public operation specifications. Program6 is one physical
traversal: load selected word, ADD0 modulo 4, store to same address,
load it back. Overflow is discarded intentionally by this program,
although ordinary ADD preserves both distinct carry returns. -/
def specification (s : Logical) (op : Fin 19) : Logical × Nat :=
  let p := op.val
  if p=0 then ({s with b:=selected s},0)
  else if p=1 then (store s s.b,1)
  else if p=2 then ({s with addr:=0},2)
  else if p=3 then ({s with addr:=1},3)
  else if p=4 then ({s with b:=addVal s.a s.b 0},4+addCarry s.a s.b 0)
  else if p=5 then ({s with b:=addVal s.a s.b 1},4+addCarry s.a s.b 1)
  else if p=6 then
    let z := addVal s.a (selected s) 0
    ({(store s z) with b:=z},23)
  else
    let k := (p-7)/6
    let i := 1-k
    let op := (p-7)%6
    let ex := 6+8*k
    if op=0 then (s,ex+getBit s.a i)
    else if op=1 then ({s with a:=setBit s.a i 0},ex+2)
    else if op=2 then ({s with a:=setBit s.a i 1},ex+3)
    else if op=3 then (s,ex+4+getBit s.b i)
    else if op=4 then ({s with b:=setBit s.b i 0},ex+6)
    else ({s with b:=setBit s.b i 1},ex+7)

def beginState (s : Logical) (op : Fin 19) : Config := ⟨entry op,retained s⟩
def finishState (s : Logical) (op : Fin 19) : Config :=
  let (t,o) := specification s op
  ⟨.exit o,retained t⟩

/-- A certificate can be checked from an arbitrary untrusted receipt.
No operation specification supplies a primitive transition. -/
def accepted (s : Logical) (op : Fin 19) (es : List Event) : Bool :=
  decide (nextBoundaryReplay circuit ready es (beginState s op) = some (finishState s op))

theorem accepted_sound {s : Logical} {op : Fin 19} {es : List Event}
    (h : accepted s op es = true) :
    FirstExit (advance (flatten blueprint)) (fun z => ready z = true)
      (beginState s op) (finishState s op) es.length ∧
    hierarchyReplay blueprint es (beginState s op) = some (finishState s op) := by
  rw [flatten_exact]
  obtain ⟨rr,first⟩ := nextBoundary_sound (of_decide_eq_true h)
  refine ⟨first,?_⟩
  rw [←replay_flatten,flatten_exact]
  exact rr

theorem accepted_native {s : Logical} {op : Fin 19} {es : List Event} {x : Native}
    (h : accepted s op es = true)
    (same : FullMatches (flatten blueprint) (beginState s op) x)
    (d : Nat → Schedule) :
    let c := flatten blueprint
    FirstExit (advance c) (fun z => ready z = true) (beginState s op) (finishState s op) es.length ∧
    ∃ y contact, Metered c es d x y contact ∧ FullMatches c (finishState s op) y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) d es.length x = some y ∧
      ((List.range c.sites.length).map contact).sum +
        ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =
      (es.map (fun e => cost (e.inlet == 1))).sum +
        ((List.range c.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  obtain ⟨first,hr⟩ := accepted_sound h
  have rr : replay (flatten blueprint) es (beginState s op) = some (finishState s op) :=
    (replay_flatten blueprint es _).trans hr
  obtain ⟨y,ct,mhist,m⟩ := replay_metered (flatten_shared blueprint) rr same.1 d
  have len := (replay_length rr).trans same.2
  have total := sum_balance mhist (List.range (flatten blueprint).sites.length)
  rw [actual_budget rr] at total
  exact ⟨first,y,ct,mhist,⟨m,len⟩,metered_run mhist,total⟩

/-- Accepted literal traces suffice directly, without re-running the
checker, useful for checked chunked certificates. -/
theorem literal_native {s : Logical} {op : Fin 19} {es : List Event} {x : Native}
    (rr : replay circuit es (beginState s op) = some (finishState s op))
    (positive : 0 < es.length)
    (same : FullMatches (flatten blueprint) (beginState s op) x)
    (d : Nat → Schedule) :
    let c := flatten blueprint
    FirstExit (advance c) (fun z => ready z = true) (beginState s op) (finishState s op) es.length ∧
    ∃ y contact, Metered c es d x y contact ∧ FullMatches c (finishState s op) y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) d es.length x = some y ∧
      ((List.range c.sites.length).map contact).sum +
        ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =
      (es.map (fun e => cost (e.inlet == 1))).sum +
        ((List.range c.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  rw [←flatten_exact] at rr
  have first := RippleSeries.run_first positive (replay_sound rr) (by
    unfold finishState
    rfl)
  obtain ⟨y,ct,mhist,m⟩ := replay_metered (flatten_shared blueprint) rr same.1 d
  have len := (replay_length rr).trans same.2
  have total := sum_balance mhist (List.range (flatten blueprint).sites.length)
  rw [actual_budget rr] at total
  exact ⟨first,y,ct,mhist,⟨m,len⟩,metered_run mhist,total⟩

#print axioms alu_embeds
#print axioms ram_embeds
#print axioms flatten_exact
#print axioms enter_exact
#print axioms accepted_sound
#print axioms accepted_native
#print axioms literal_native
end MarbleCore.Bus
