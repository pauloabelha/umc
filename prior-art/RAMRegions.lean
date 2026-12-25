import CheckedRegion

/-! Actual CPU local regions used by the RAM transaction. This checker
validates selected regions against their pre-existing, independently
proved local machines. Kernel implication yields framed local execution
for arbitrary local ready bits; no supplied trace is needed. -/
namespace MarbleCore.RAMRegions
open Lean PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection

structure Marker where
  base : Nat
  scan : Nat
  set : Nat
  restore : Nat
  clear : Option Nat
  deriving FromJson, Inhabited

structure Caller where
  id : Nat
  index : Nat
  entry : Nat
  next : Array Int
  deriving FromJson, Inhabited

structure Group where
  name : String
  entry : Nat
  returnInputs : Array Nat
  banks : Array (Array Marker)
  outputs : Array (Array (Array Nat))
  callers : Array Caller
  deriving FromJson, Inhabited

def getGroup (g : Array Group) (name : String) : Group :=
  (g.find? (fun x => x.name==name)).getD default

def oneOut (g : Group) (e : Nat) : Certificate.Position :=
  if e=0 then .exit 1 else if e=1 then rawPosition (Int.ofNat g.entry)
  else rawPosition g.callers[e-2]!.next[0]!

def twoOut (g : Group) (side : Nat) (e : Nat) : Certificate.Position :=
  if e=0 then .exit 1 else
    let i := (e-1)/3
    match (e-1)%3 with
    | 0 => rawPosition (Int.ofNat (g.banks[1-side]![i]!.clear.getD 0))
    | 1 => rawPosition (Int.ofNat (if side=0 then g.banks[1]![i]!.set else g.entry))
    | _ => rawPosition g.callers[i]!.next[1-side]!

def common (g : Group) (arity : Nat) : Bool :=
  g.callers.size>0 && g.banks.size==arity &&
  g.banks.all (fun b => b.size==g.callers.size) && g.returnInputs.size==arity &&
  (List.range g.callers.size).all (fun i => g.callers[i]!.index==i &&
    g.callers[i]!.next.size==arity && g.callers[i]!.entry==g.banks[0]![i]!.set)

def oneCheck (c : Circuit) (g : Group) : Bool :=
  let base := g.banks[0]![0]!.base
  let n := g.callers.size
  common g 1 &&
  (List.range n).all (fun i => let m := g.banks[0]![i]!;
    m.base==base+4*i && m.set==2*m.base+1 && m.scan==2*m.base+3 && m.clear.isNone) &&
  g.returnInputs[0]! == 2*(base+4*(n-1))+3 &&
  CheckedRegion.check (CallMarker.bank n) c base (oneOut g)

def twoCheck (c : Circuit) (g : Group) : Bool :=
  let n := g.callers.size
  common g 2 &&
  (List.range 2).all (fun v =>
    let base := g.banks[v]![0]!.base
    (List.range n).all (fun i => let m := g.banks[v]![i]!;
      m.base==base+6*i && m.set==2*m.base+5 && m.scan==2*m.base+3 && m.clear==some (2*m.base+9)) &&
    g.returnInputs[v]! == 2*(base+6*(n-1))+3 &&
    CheckedRegion.check (ReadMarker.bank n) c base (twoOut g v))

def ramExit (l : Layout) (q : Projection) (r e : Nat) : Certificate.Position :=
  rawPosition (project l q (SerialRAMGenerator.continuation shape r e))

def ramCellCheck (c : Circuit) (l : Layout) (q : Projection) (r : Nat) : Bool :=
  CheckedRegion.check RegisterCell.circuit c (l.ramBase+16*r) (ramExit l q r)

/-- Derive arbitrary local flag-digit external destinations by querying
the fixed table at a representative wire for each exit. The region
checker verifies ALL wires (including every other representative).
The B-specific outputs below are also tied to declared caller banks. -/
def flagExit (d : Compact) (k out : Nat) : Certificate.Position :=
  let table := RegisterFlagLogicData.routes.flatten
  match table.idxOf? (728+out) with
  | none => .exit 1
  | some p => rawPosition d.wire[3*(364*k)+p]!

def flagCheck (d : Compact) (c : Circuit) (groups : Array Group) (i : Nat) : Bool :=
  let k := 7-i
  let r := getGroup groups (s!"B{i}R")
  let w0 := getGroup groups (s!"B{i}W0")
  let w1 := getGroup groups (s!"B{i}W1")
  r.entry==2*(364*k)+357 && w0.entry==2*(364*k)+617 && w1.entry==2*(364*k)+673 &&
  flagExit d k 4 == rawPosition (Int.ofNat r.returnInputs[0]!) &&
  flagExit d k 5 == rawPosition (Int.ofNat r.returnInputs[1]!) &&
  flagExit d k 6 == rawPosition (Int.ofNat w0.returnInputs[0]!) &&
  flagExit d k 7 == rawPosition (Int.ofNat w1.returnInputs[0]!) &&
  CheckedRegion.check RegisterFlagLogic.circuit c (364*k) (flagExit d k)

def callerCheck (c : Circuit) (groups : Array Group) (i : Nat) : Bool :=
  twoCheck c (getGroup groups (s!"B{i}R")) &&
  oneCheck c (getGroup groups (s!"B{i}W0")) &&
  oneCheck c (getGroup groups (s!"B{i}W1"))

def SafeSite (k : Nat) : Prop := k<10976 ∨ 15904≤k

def safeBankCheck (m : Group) : Bool :=
  m.banks.all (fun bank => 15904≤bank[0]!.base)

def areaCheck (l : Layout) (groups : Array Group) : Bool :=
  l.ramBase+7808≤10976 &&
  (List.range 8).all (fun i => safeBankCheck (getGroup groups (s!"B{i}R")) &&
    safeBankCheck (getGroup groups (s!"B{i}W0")) && safeBankCheck (getGroup groups (s!"B{i}W1"))) &&
  safeBankCheck (getGroup groups "LOAD") && safeBankCheck (getGroup groups "STORE")

theorem ram_area {l : Layout} {groups : Array Group} (h : areaCheck l groups=true)
    (r k : Nat) (hr : r<488) (hk : l.ramBase+16*r≤k ∧ k<l.ramBase+16*r+16) :
    SafeSite k := by
  simp only [areaCheck,Bool.and_eq_true,decide_eq_true_eq] at h
  exact Or.inl (by have z:=h.1.1.1; omega)

theorem flag_area (i k : Nat) (hi : i<8)
    (hk : 364*(7-i)≤k ∧ k<364*(7-i)+364) : SafeSite k := by
  exact Or.inl (by omega)

theorem bank_area {m : Group} (h : safeBankCheck m=true) (side k : Nat)
    (hs : side<m.banks.size) (hk : m.banks[side]![0]!.base≤k) : SafeSite k := by
  unfold safeBankCheck at h
  have a := Array.all_eq_true.mp h side hs
  have eq : m.banks[side]! = m.banks[side] := by
    exact getElem!_pos m.banks side hs
  rw [eq] at hk
  have z := of_decide_eq_true a
  exact Or.inr (by omega)


/-- All RAM-local blocks used by transfer transactions, including the two
outer caller banks, checked against the actual CPU graph, not test output. -/
def allRegions (d : Compact) (l : Layout) (q : Projection) (groups : Array Group) : Bool :=
  let c := decode d
  regionCheck d l q &&
  (List.range 488).all (ramCellCheck c l q) &&
  (List.range 8).all (flagCheck d c groups) &&
  (List.range 8).all (callerCheck c groups) &&
  oneCheck c (getGroup groups "LOAD") && oneCheck c (getGroup groups "STORE") && areaCheck l groups

theorem ram_cells_sound {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (h : allRegions d l q groups=true) (r : Nat) (hr : r<488) :
    CheckedRegion.check RegisterCell.circuit (decode d) (l.ramBase+16*r) (ramExit l q r) = true := by
  simp only [allRegions,Bool.and_eq_true] at h
  exact List.all_eq_true.mp h.1.1.1.1.1.2 r (List.mem_range.mpr hr)

theorem flag_sound {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (h : allRegions d l q groups=true) (i : Nat) (hi : i<8) :
    CheckedRegion.check RegisterFlagLogic.circuit (decode d) (364*(7-i)) (flagExit d (7-i)) = true := by
  simp only [allRegions,Bool.and_eq_true] at h
  have f := List.all_eq_true.mp h.1.1.1.1.2 i (List.mem_range.mpr hi)
  simp only [flagCheck,Bool.and_eq_true] at f
  exact f.2

theorem caller_sound {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (h : allRegions d l q groups=true) (i : Nat) (hi : i<8) :
    twoCheck (decode d) (getGroup groups (s!"B{i}R"))=true ∧
      oneCheck (decode d) (getGroup groups (s!"B{i}W0"))=true ∧
      oneCheck (decode d) (getGroup groups (s!"B{i}W1"))=true := by
  simp only [allRegions,Bool.and_eq_true] at h
  have z := List.all_eq_true.mp h.1.1.1.2 i (List.mem_range.mpr hi)
  simpa [callerCheck,Bool.and_eq_true,and_assoc] using z

theorem area_sound {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (h : allRegions d l q groups=true) : areaCheck l groups=true := by
  simp only [allRegions,Bool.and_eq_true] at h
  exact h.2

#print axioms ram_cells_sound
#print axioms flag_sound
#print axioms caller_sound
end MarbleCore.RAMRegions

namespace MarbleCore.RAMRegions

open MarbleCore.Marbly8Checked

theorem safe_b_groups {l : Layout} {groups : Array Group} (h : areaCheck l groups=true)
    (i : Nat) (hi : i<8) :
    safeBankCheck (getGroup groups (s!"B{i}R"))=true ∧
    safeBankCheck (getGroup groups (s!"B{i}W0"))=true ∧
    safeBankCheck (getGroup groups (s!"B{i}W1"))=true := by
  simp only [areaCheck,Bool.and_eq_true] at h
  have a:=List.all_eq_true.mp h.1.1.2 i (List.mem_range.mpr hi)
  simpa [Bool.and_eq_true,and_assoc] using a

theorem one_size {c : PriorArt.Certificate.Circuit} {m : Group} (h : oneCheck c m=true) :
    m.banks.size=1 := by
  simp only [oneCheck,Bool.and_eq_true] at h
  have a:=h.1.1.1
  simp only [common,Bool.and_eq_true,beq_iff_eq] at a
  exact a.1.1.1.2

theorem two_size {c : PriorArt.Certificate.Circuit} {m : Group} (h : twoCheck c m=true) :
    m.banks.size=2 := by
  simp only [twoCheck,Bool.and_eq_true] at h
  have a:=h.1
  simp only [common,Bool.and_eq_true,beq_iff_eq] at a
  exact a.1.1.1.2

end MarbleCore.RAMRegions
