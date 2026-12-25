import SharedRAM8Check

/-! Arbitrary ready start certificate interface on the fixed shared RAM8
graph. This checks all actual replicas, physical B bits and ready flags,
and exact selected-word LOAD/STORE frame. It does not assert existence
or a timing bound for every possible input; accepted receipts prove
actual traversal for their supplied state. -/
namespace MarbleCore.SharedRAM8Ready
open Lean PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy
  TypedElaboration FlatImport OneBarrelReceiptAdapter
open RegisterCell RegisterBank SharedRAM8Check

structure Logical where
  address : Nat
  memory : List Nat
  b : Nat
  deriving Repr

def word (s : Array Nat) (base : Nat) : Nat :=
  ((List.range 8).map fun i => 2^i*s[base+16*i]!).sum

def logical (d : Data) (s : Array Nat) : Logical :=
  let addr := ((List.range 4).map fun j => 2^(3-j)*s[d.ramBase+16*(2^j-1)]!).sum
  let mem := (List.range 16).map fun a => word s (d.ramBase+16*(360+8*a))
  ⟨addr,mem,word s 0⟩

def ready (d : Data) (l : Logical) : List Nat :=
  readyStateBank ((List.range 8).map (SerialRAMGenerator.bitAt l.b)) ++
  ((d.initial.toList.drop 128).take (d.ramBase-128)) ++
  (SerialRAMGenerator.retained shape l.address l.memory l.b).take 7808

def result (l : Logical) (mode : Nat) : Logical :=
  if mode=0 then { l with b := l.memory[l.address]! }
  else { l with memory := l.memory.set l.address l.b }

def spec (d : Data) (r : SharedRAM8Check.Receipt) : Bool :=
  let l := logical d r.initial
  r.mode < 2 && r.start == Int.ofNat d.entries[r.mode]! &&
  r.finish == -2-Int.ofNat r.mode &&
  l.address < 16 && l.b < 256 && l.memory.all (· < 256) &&
  r.initial.toList == ready d l &&
  r.expected.toList == ready d (result l r.mode) &&
  validState (decode d) r.initial.toList &&
  validState (decode d) r.expected.toList &&
  r.events.all (fun e => rawValid d e.next)

def checkReady (d : Data) (r : SharedRAM8Check.Receipt) : Bool :=
  structureCheck d && spec d r &&
  decide (nextBoundaryReplay (decode d) exitBoundary (events r) (initialConfig r) = some (finalConfig r))

theorem ready_sound {d : Data} {r : SharedRAM8Check.Receipt} (h : checkReady d r = true) :
    ramEmbedding d ∧ (initialConfig r).state = ready d (logical d r.initial) ∧
    (finalConfig r).state = ready d (result (logical d r.initial) r.mode) ∧
    ∃ b : Blueprint (2*(decode d).sites.length) (decode d).exitCount,
      flatten b = decode d ∧
      FirstExit (advance (flatten b)) (fun s => exitBoundary s = true)
        (initialConfig r) (finalConfig r) (events r).length := by
  simp only [checkReady,Bool.and_eq_true,decide_eq_true_eq] at h
  obtain ⟨emb,valid,pos⟩ := structure_sound h.1.1
  have sp := h.1.2
  simp only [spec,Bool.and_eq_true,beq_iff_eq] at sp
  refine ⟨emb,sp.1.1.1.1.2,sp.1.1.1.2,importValid _ pos valid,flatten_import _ _ _,?_⟩
  rw [flatten_import]
  exact (nextBoundary_sound h.2).2

theorem ready_native {d : Data} {r : SharedRAM8Check.Receipt} {x : Native}
    (h : checkReady d r = true) (same : FullMatches (decode d) (initialConfig r) x)
    (schedule : Nat → Schedule) :
    ∃ y contact, Metered (decode d) (events r) schedule x y contact ∧
      FullMatches (decode d) (finalConfig r) y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire (decode d))
        schedule (events r).length x = some y ∧
      ((List.range (decode d).sites.length).map contact).sum +
        ((List.range (decode d).sites.length).map (fun i => debt (y.stages i 0))).sum =
      ((events r).map (fun e => cost (e.inlet == 1))).sum +
        ((List.range (decode d).sites.length).map (fun i => debt (x.stages i 0))).sum := by
  obtain ⟨_,_,_,b,eq,_⟩ := ready_sound h
  have shared : Shared (decode d) := by rw [←eq]; exact flatten_shared b
  simp only [checkReady,Bool.and_eq_true,decide_eq_true_eq] at h
  have rr := (nextBoundary_sound h.2).1
  obtain ⟨y,ct,mhist,m⟩ := replay_metered shared rr same.1 schedule
  have len := (replay_length rr).trans same.2
  have total := sum_balance mhist (List.range (decode d).sites.length)
  rw [actual_budget rr] at total
  exact ⟨y,ct,mhist,⟨m,len⟩,metered_run mhist,total⟩

#print axioms ready_sound
#print axioms ready_native
end MarbleCore.SharedRAM8Ready
