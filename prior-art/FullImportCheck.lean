import FlatImport
import OneBarrelBoundaryAdapter

/-! Executable input-boundary check of the whole emitted bit-CPU table.
The compact format records implicit fixed shared-switch components and
literal cursor destinations. This is not a kernel reduction of the giant
data term, nor does it run a game or claim physical implementation. -/
namespace PriorArt.FullImportCheck
open Lean Certificate ScopedHierarchy FlatImport

structure Compact where
  siteCount : Nat
  exitCount : Nat
  wire : Array Int
  entries : Array Nat
  deriving FromJson

def rawValid (n : Nat) (w : Int) : Bool :=
  w == -2 || w == -3 || (w ≥ 0 && w.toNat < 2*n)

def rawPosition (w : Int) : Certificate.Position :=
  if w >= 0 then .inlet (w.toNat / 2) (w.toNat % 2)
  else if w = -2 then .exit 0 else .exit 1

def decode (d : Compact) : Circuit :=
  ⟨(List.range d.siteCount).map (fun i =>
      ⟨sl,[rawPosition d.wire[3*i]!,rawPosition d.wire[3*i+1]!,rawPosition d.wire[3*i+2]!]⟩),d.exitCount⟩

def check (d : Compact) : Bool :=
  d.siteCount > 0 && d.exitCount == 2 && d.wire.size == 3*d.siteCount &&
  d.wire.all (rawValid d.siteCount) &&
  d.entries.all (fun p => p < 2*d.siteCount) &&
  validSL (decode d)

theorem check_sound {d : Compact} (h : check d = true) :
    validSL (decode d) = true ∧ 0 < (decode d).sites.length := by
  simp only [check,Bool.and_eq_true,decide_eq_true_eq] at h
  have p := h.1.1.1.1.1
  exact ⟨h.2,by simpa [decode] using p⟩

theorem import_certificate {d : Compact} (h : check d = true) :
    ∃ b : TypedElaboration.Blueprint (2*(decode d).sites.length) (decode d).exitCount,
      TypedElaboration.flatten b = decode d :=
  ⟨importValid _ (check_sound h).2 (check_sound h).1,
    flatten_import _ _ _⟩

open HierarchicalReceipt Common OneBarrelReceiptAdapter

structure RawEvent where
  site : Nat
  inlet : Nat
  old : Nat
  outlet : Nat
  new : Nat
  next : Int
  deriving FromJson

structure GameReceipt where
  start : Int
  initial : Array Nat
  events : Array RawEvent
  finish : Int
  expected : Array Nat
  deriving FromJson

def RawEvent.decode (e : RawEvent) : Event :=
  ⟨e.site,e.inlet,e.old,e.outlet,e.new,rawPosition e.next⟩

def GameReceipt.initialConfig (r : GameReceipt) : Config :=
  ⟨rawPosition r.start,r.initial.toList⟩

def GameReceipt.finalConfig (r : GameReceipt) : Config :=
  ⟨rawPosition r.finish,r.expected.toList⟩

/-- Inlet at a declared PC, or actual HALT. Fault is not a checkpoint. -/
def checkpoint (d : Compact) (s : Config) : Bool :=
  match s.pos with
  | .inlet site p => d.entries.contains (2*site+p)
  | .exit p => p == 0

def replayCheck (d : Compact) (r : GameReceipt) : Bool :=
  let c := decode d
  check d && rawValid d.siteCount r.start && rawValid d.siteCount r.finish &&
    r.events.all (fun e => rawValid d.siteCount e.next) &&
    validState c r.initial.toList && validState c r.expected.toList &&
    checkpoint d r.initialConfig &&
    decide (nextBoundaryReplay c (checkpoint d) (r.events.toList.map RawEvent.decode)
      r.initialConfig = some r.finalConfig)

theorem replayCheck_sound {d : Compact} {r : GameReceipt} (h : replayCheck d r = true) :
    ∃ b : TypedElaboration.Blueprint (2*(decode d).sites.length) (decode d).exitCount,
      TypedElaboration.flatten b = decode d ∧
      FirstExit (advance (TypedElaboration.flatten b)) (fun s => checkpoint d s = true)
        r.initialConfig r.finalConfig (r.events.toList.map RawEvent.decode).length ∧
      TypedElaboration.hierarchyReplay b (r.events.toList.map RawEvent.decode) r.initialConfig =
        some r.finalConfig := by
  simp only [replayCheck,Bool.and_eq_true,decide_eq_true_eq] at h
  have hh := h.1.1.1.1.1.1.1
  obtain ⟨b,eq⟩ := import_certificate hh
  obtain ⟨replay,first⟩ := nextBoundary_sound h.2
  refine ⟨b,eq,by rw [eq]; exact first,?_⟩
  rw [← TypedElaboration.replay_flatten,eq]
  exact replay

/-- Accepted concrete external data directly entails native schedule
refinement, given any matching native initial state including arbitrary
admissible retained return stages. The native run preserves that state
rather than rebuilding helpers from logical bits at every checkpoint. -/
theorem replayCheck_native {d : Compact} {r : GameReceipt} {x : Native}
    (h : replayCheck d r = true) (same : FullMatches (decode d) r.initialConfig x)
    (schedule : Nat → Schedule) :
    let c := decode d
    let es := r.events.toList.map RawEvent.decode
    FirstExit (advance c) (fun s => checkpoint d s = true)
      r.initialConfig r.finalConfig es.length ∧
    ∃ y count, Metered c es schedule x y count ∧ FullMatches c r.finalConfig y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) schedule es.length x = some y ∧
      ((List.range c.sites.length).map count).sum +
        ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =
      (es.map (fun e => cost (e.inlet == 1))).sum +
        ((List.range c.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  obtain ⟨b,eq,_,_⟩ := replayCheck_sound h
  have shared : Shared (decode d) := by rw [←eq]; exact flatten_shared b
  simp only [replayCheck,Bool.and_eq_true,decide_eq_true_eq] at h
  obtain ⟨flat,first⟩ := nextBoundary_sound h.2
  obtain ⟨y,count,mhist,m⟩ := replay_metered shared flat same.1 schedule
  have len := (replay_length flat).trans same.2
  have total := sum_balance mhist (List.range (decode d).sites.length)
  rw [actual_budget flat] at total
  exact ⟨first,y,count,mhist,⟨m,len⟩,metered_run mhist,total⟩

#print axioms check_sound
#print axioms import_certificate
#print axioms replayCheck_sound
#print axioms replayCheck_native
end PriorArt.FullImportCheck

