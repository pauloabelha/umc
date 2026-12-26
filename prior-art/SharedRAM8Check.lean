import SerialGeneralNative
import FullImportInitialization

/-! Runtime-imported shared-register RAM certificates.  Acceptance checks
the actual 488-cell RAM subgraph against the previously proved generator,
the canonical initial data and exact LOAD/STORE logical frame, and the
whole literal positive traversal.  Soundness is kernel-checked, while
acceptance of the large concrete data is executable (not a kernel
reduction of the witness). This is a bounded representative certificate,
not a universal shared-caller theorem. -/
namespace MarbleCore.SharedRAM8Check
open Lean PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy
  TypedElaboration FlatImport OneBarrelReceiptAdapter
open RegisterCell RegisterBank
open SerialRAMGenerator (Shape)

structure Data where
  siteCount : Nat
  exitCount : Nat
  wire : Array Int
  ramBase : Nat
  Bsites : Array Nat
  readEntries : Array Nat
  writeEntries : Array Nat
  entries : Array Nat
  initial : Array Nat
  deriving FromJson

def rawPosition (p : Int) : Certificate.Position :=
  if p ≥ 0 then .inlet (p.toNat/2) (p.toNat%2) else .exit ((-2-p).toNat)

def rawValid (d : Data) (p : Int) : Bool :=
  if p ≥ 0 then p.toNat < 2*d.siteCount
  else p ≤ -2 && (-2-p).toNat < d.exitCount

def decode (d : Data) : Circuit :=
  ⟨(List.range d.siteCount).map fun i =>
    ⟨sl, [rawPosition d.wire[3*i]!,rawPosition d.wire[3*i+1]!,rawPosition d.wire[3*i+2]!]⟩,d.exitCount⟩

def shape : Shape := ⟨4,8⟩

def project (d : Data) : Certificate.Position → Certificate.Position
  | .exit e => .exit e
  | .inlet i p =>
    if i<7808 then .inlet (d.ramBase+i) p
    else
      let b := (i-7808)/16
      let op := 2*((i-7808)%16)+p
      let target := if op=3 then d.readEntries[b]! else
        d.writeEntries[2*b+(if op=19 then 0 else 1)]!
      .inlet (target/2) (target%2)

def ramEmbedding (d : Data) : Prop :=
    ((decode d).sites.drop d.ramBase).take 7808 =
      ((SerialRAMGenerator.layout shape).sites.take 7808).map
        (fun s => ⟨s.component,s.wires.map (project d)⟩)

instance (d : Data) : Decidable (ramEmbedding d) := by
  unfold ramEmbedding
  infer_instance

def memoryImage : List Nat := (List.range 16).map (·+1)

def encode (p : Certificate.Position) : Int :=
  match p with
  | .inlet s i => Int.ofNat (2*s+i)
  | .exit e => -2-Int.ofNat e

def interfaceCheck (d : Data) : Bool :=
  let entries := [SerialRAMGenerator.loadEntry shape,SerialRAMGenerator.storeEntry shape] ++
    ((List.range 4).flatMap fun j =>
      [SerialRAMGenerator.setAddressBitEntry shape j 0,SerialRAMGenerator.setAddressBitEntry shape j 1])
  d.entries.toList.map Int.ofNat == entries.map (fun p => encode (project d p)) &&
  d.readEntries.all (· < 2*d.siteCount) && d.writeEntries.all (· < 2*d.siteCount) &&
  128 ≤ d.ramBase &&
  (List.range 8).all (fun i =>
    (List.range 16).all (fun j =>
      (List.range 3).all (fun p =>
        let q := RegisterCell.routes[j]![p]!
        if q<32 then d.wire[3*(16*i+j)+p]! == Int.ofNat (32*i+q) else true)))

def initialSpec (d : Data) : Bool :=
  interfaceCheck d && d.Bsites.toList == (List.range 8).map (16*·) &&
  d.initial.toList.take 128 == readyStateBank (List.replicate 8 false) &&
  (d.initial.toList.drop d.ramBase).take 7808 ==
    (SerialRAMGenerator.retained shape 15 memoryImage 0).take 7808

def structureCheck (d : Data) : Bool :=
  (d.siteCount > 0) && d.exitCount == 100 && d.wire.size == 3*d.siteCount &&
  d.ramBase+7808 == d.siteCount && d.readEntries.size == 8 &&
  d.writeEntries.size == 16 && d.entries.size == 10 &&
  d.wire.all (rawValid d) && validSL (decode d) && initialSpec d &&
  decide (ramEmbedding d)

theorem structure_sound {d : Data} (h : structureCheck d = true) :
    ramEmbedding d ∧ validSL (decode d) = true ∧ 0 < (decode d).sites.length := by
  simp only [structureCheck,Bool.and_eq_true,decide_eq_true_eq] at h
  refine ⟨h.2,h.1.1.2,?_⟩
  have z := h.1.1.1.1.1.1.1.1.1.1
  simpa [decode] using z

structure Receipt where
  start : Int
  initial : Array Nat
  events : Array PriorArt.FullImportCheck.RawEvent
  finish : Int
  expected : Array Nat
  mode : Nat
  deriving FromJson

def initialConfig (r : Receipt) : Config := ⟨rawPosition r.start,r.initial.toList⟩
def finalConfig (r : Receipt) : Config := ⟨rawPosition r.finish,r.expected.toList⟩

def events (r : Receipt) : List Event :=
  r.events.toList.map fun e => ⟨e.site,e.inlet,e.old,e.outlet,e.new,rawPosition e.next⟩

def exitBoundary (s : Config) : Bool :=
  match s.pos with | .exit _ => true | _ => false

/-- Actual public LOAD/STORE spec for the declared canonical start.
Both use the same B bits; no shadow copy in the RAM region. -/
def expectedState (d : Data) (mode : Nat) : List Nat :=
  let base := if mode=0 then 0 else d.ramBase+16*(360+8*15)
  let val := if mode=0 then 16 else 0
  (d.initial.toList.take base) ++
    readyStateBank ((List.range 8).map (SerialRAMGenerator.bitAt val)) ++
    d.initial.toList.drop (base+128)

def specCheck (d : Data) (r : Receipt) : Bool :=
  r.mode < 2 && r.start == Int.ofNat d.entries[r.mode]! &&
  r.finish == -2-Int.ofNat r.mode && r.initial == d.initial &&
  r.expected.toList == expectedState d r.mode &&
  validState (decode d) r.initial.toList && validState (decode d) r.expected.toList &&
  r.events.all (fun e => rawValid d e.next)

def check (d : Data) (r : Receipt) : Bool :=
  structureCheck d && specCheck d r &&
  decide (nextBoundaryReplay (decode d) exitBoundary (events r) (initialConfig r) = some (finalConfig r))

theorem accepted_sound {d : Data} {r : Receipt} (h : check d r = true) :
    ramEmbedding d ∧ (finalConfig r).state = expectedState d r.mode ∧
    ∃ b : Blueprint (2*(decode d).sites.length) (decode d).exitCount,
      flatten b = decode d ∧
      FirstExit (advance (flatten b)) (fun s => exitBoundary s = true)
        (initialConfig r) (finalConfig r) (events r).length := by
  simp only [check,Bool.and_eq_true,decide_eq_true_eq] at h
  obtain ⟨emb,valid,pos⟩ := structure_sound h.1.1
  have sp := h.1.2
  simp only [specCheck,Bool.and_eq_true,beq_iff_eq] at sp
  have first := (nextBoundary_sound h.2).2
  refine ⟨emb,sp.1.1.1.2,importValid _ pos valid,flatten_import _ _ _,?_⟩
  rw [flatten_import]
  exact first

theorem accepted_native {d : Data} {r : Receipt} {x : Native}
    (h : check d r = true) (same : FullMatches (decode d) (initialConfig r) x)
    (schedule : Nat → Schedule) :
    ∃ y contact, Metered (decode d) (events r) schedule x y contact ∧
      FullMatches (decode d) (finalConfig r) y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire (decode d))
        schedule (events r).length x = some y ∧
      ((List.range (decode d).sites.length).map contact).sum +
        ((List.range (decode d).sites.length).map (fun i => debt (y.stages i 0))).sum =
      ((events r).map (fun e => cost (e.inlet == 1))).sum +
        ((List.range (decode d).sites.length).map (fun i => debt (x.stages i 0))).sum := by
  obtain ⟨_,_,b,eq,_⟩ := accepted_sound h
  have shared : Shared (decode d) := by rw [←eq]; exact flatten_shared b
  simp only [check,Bool.and_eq_true,decide_eq_true_eq] at h
  have rr := (nextBoundary_sound h.2).1
  obtain ⟨y,ct,mhist,m⟩ := replay_metered shared rr same.1 schedule
  have len := (replay_length rr).trans same.2
  have total := sum_balance mhist (List.range (decode d).sites.length)
  rw [actual_budget rr] at total
  exact ⟨y,ct,mhist,⟨m,len⟩,metered_run mhist,total⟩

theorem accepted_prepare {d : Data} {r : Receipt} (h : check d r = true) :
    FullMatches (decode d) (initialConfig r) (prepare (initialConfig r)) := by
  obtain ⟨_,_,b,eq,_⟩ := accepted_sound h
  have shared : Shared (decode d) := by rw [←eq]; exact flatten_shared b
  simp only [check,Bool.and_eq_true,decide_eq_true_eq] at h
  have sp := h.1.2
  simp only [specCheck,Bool.and_eq_true] at sp
  exact PriorArt.FullImportCheck.shared_validState_prepare shared sp.1.1.2

theorem accepted_from_rest {d : Data} {r : Receipt} (h : check d r = true)
    (schedule : Nat → Schedule) :
    ∃ y contact, Metered (decode d) (events r) schedule (prepare (initialConfig r)) y contact ∧
      FullMatches (decode d) (finalConfig r) y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire (decode d))
        schedule (events r).length (prepare (initialConfig r)) = some y ∧
      ((List.range (decode d).sites.length).map contact).sum +
        ((List.range (decode d).sites.length).map (fun i => debt (y.stages i 0))).sum =
      ((events r).map (fun e => cost (e.inlet == 1))).sum := by
  obtain ⟨y,ct,m,full,run,total⟩ := accepted_native h (accepted_prepare h) schedule
  have zero (sites : List Nat) :
      (sites.map (fun i => debt ((prepare (initialConfig r)).stages i 0))).sum = 0 := by
    induction sites with
    | nil => rfl
    | cons _ _ ih =>
      simp only [List.map_cons,List.sum_cons]
      change 0 + _ = 0
      omega
  rw [zero,Nat.add_zero] at total
  exact ⟨y,ct,m,full,run,total⟩

#print axioms structure_sound
#print axioms accepted_sound
#print axioms accepted_native
#print axioms accepted_from_rest
end MarbleCore.SharedRAM8Check
