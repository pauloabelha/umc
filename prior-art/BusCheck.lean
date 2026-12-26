import Bus

open Lean PriorArt.Certificate PriorArt.HierarchicalReceipt MarbleCore.Bus
open PriorArt.OneBarrelReceiptAdapter

namespace MarbleCore.BusCheck

structure RawEvent where
  site : Nat
  inlet : Nat
  old : Nat
  outlet : Nat
  new : Nat
  next : Nat
  deriving FromJson

def RawEvent.decode (e : RawEvent) : Event :=
  ⟨e.site,e.inlet,e.old,e.outlet,e.new,positionCode e.next⟩

structure Witness where
  start : Nat
  initial : Array Nat
  events : Array RawEvent
  finish : Nat
  expected : Array Nat
  deriving FromJson

def witnessCheck (w : Witness) : Bool :=
  let start : Logical := ⟨1,1,2,3,0⟩
  let initial : Config := ⟨positionCode w.start,w.initial.toList⟩
  let final : Config := ⟨positionCode w.finish,w.expected.toList⟩
  let es := w.events.toList.map RawEvent.decode
  decide (initial = beginState start 6) &&
  decide (final = finishState start 6) &&
  w.events.size == 802 &&
  accepted start 6 es &&
  (es.map fun e => cost (e.inlet == 1)).sum == 5614

/-- A runtime checker acceptance has a kernel-checked logical consequence. -/
theorem witnessCheck_sound {w : Witness} (h : witnessCheck w = true) :
    let start : Logical := ⟨1,1,2,3,0⟩
    let es := w.events.toList.map RawEvent.decode
    PriorArt.Common.FirstExit (advance (PriorArt.TypedElaboration.flatten blueprint))
      (fun z => ready z = true) (beginState start 6) (finishState start 6) 802 ∧
      (es.map fun e => cost (e.inlet == 1)).sum = 5614 := by
  simp only [witnessCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  have z := (accepted_sound h.1.2).1
  have len : (w.events.toList.map RawEvent.decode).length = 802 := by simp [h.1.1.2]
  rw [len] at z
  exact ⟨z,h.2⟩

def checkCase (s : Logical) (op : Fin 19) : Option Nat := do
  let (es,_) ← PriorArt.TreeRAM12.trace circuit 1000 (beginState s op)
  if accepted s op es && (es.map (fun e => cost (e.inlet == 1))).sum == 7*es.length
  then some es.length else none

theorem checkedCase_sound {s : Logical} {op : Fin 19} {n : Nat}
    (h : checkCase s op = some n) :
    ∃ es, accepted s op es = true ∧ es.length = n ∧
      (es.map (fun e => cost (e.inlet == 1))).sum = 7*n := by
  unfold checkCase at h
  cases r : PriorArt.TreeRAM12.trace circuit 1000 (beginState s op) with
  | none => simp [r] at h
  | some p =>
    rcases p with ⟨es,f⟩
    simp [r] at h
    exact ⟨es,h.1.1,h.2,by rw [←h.2]; exact h.1.2⟩

theorem witness_native {w : Witness}
    (h : witnessCheck w = true) {x : Native}
    (same : FullMatches (PriorArt.TypedElaboration.flatten blueprint)
      (beginState ⟨1,1,2,3,0⟩ 6) x)
    (d : Nat → Schedule) :
    let c := PriorArt.TypedElaboration.flatten blueprint
    let es := w.events.toList.map RawEvent.decode
    ∃ y contact, Metered c es d x y contact ∧
      FullMatches c (finishState ⟨1,1,2,3,0⟩ 6) y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) d 802 x = some y ∧
      ((List.range c.sites.length).map contact).sum +
        ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =
      5614 + ((List.range c.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  simp only [witnessCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  obtain ⟨_,y,ct,m,full,run,total⟩ := accepted_native h.1.2 same d
  have len : (w.events.toList.map RawEvent.decode).length = 802 := by simp [h.1.1.2]
  rw [len] at run
  rw [h.2] at total
  exact ⟨y,ct,m,full,run,total⟩

#print axioms witnessCheck_sound
#print axioms checkedCase_sound
#print axioms witness_native
end MarbleCore.BusCheck
