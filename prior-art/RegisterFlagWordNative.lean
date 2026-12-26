import RegisterFlagWordTyped
import RippleNative

namespace MarbleCore.RegisterFlagWord
open PriorArt Certificate Common HierarchicalReceipt RippleSeries RippleMeter
  TypedElaboration OneBarrelReceiptAdapter

theorem right_half_cost (n : Nat) (a b : Operand) (c : Bool) :
    2*rightHalf n a b c = rightCost n a b c := by
  induction n generalizing a b c with
  | zero => rfl
  | succ n ih =>
    have h := ih (shift a) (shift b) c
    simp only [rightHalf,rightCost,RegisterFlagLogic.visits]
    omega

theorem right_first (n : Nat) (a b : Operand) (c : Bool) :
    FirstExit (advance (wordCircuit (n+1))) (fun s => ready s = true)
      ⟨entryRight (n+1) c,load (n+1) a b⟩
      ⟨.exit (13+(rightFlag (n+1) b c).toNat),load (n+1) a (rightResult (n+1) b c)⟩
      (rightCost (n+1) a b c) := by
  apply run_first _ (RegisterALUWord.meter_runs (right_meter (n+1) (n+1) a b c)) rfl
  simp only [rightCost]
  generalize rightFlag n (shift b) c = f
  cases f <;> cases hb : b 0 <;>
    simp [rightOp,RegisterFlagLogic.visits,RegisterFlagLogic.perKind] <;> omega

/-- Independent native execution of an actual metered circuit history.
    No projected-state reset occurs, and debt is taken from all helpers. -/
theorem native_from_meter (w : Nat) (positive : 0 < w) (s f : Config)
    (steps half : Nat) (h : meter (wordCircuit w) steps s = some ⟨f,half,half⟩)
    (charge : 2*half+12*half = 7*steps)
    {x : Native} (same : FullMatches (wordCircuit w) s x) (schedule : Nat → Schedule) :
    let graph := wordCircuit w
    ∃ es y contacts, replay graph es s = some f ∧ Metered graph es schedule x y contacts ∧
      es.length = steps ∧ FullMatches graph f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire graph) schedule steps x = some y ∧
      ((List.range graph.sites.length).map contacts).sum +
        ((List.range graph.sites.length).map (fun i => debt (y.stages i 0))).sum =
      7*steps + ((List.range graph.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  have sh := flatten_shared (wordInternal w positive)
  rw [word_flatten] at sh
  obtain ⟨es,replayed,len,charged⟩ := RippleNative.meter_events sh h
  change (es.map (fun e => cost (e.inlet == 1))).sum = 2*half+12*half at charged
  rw [charge] at charged
  obtain ⟨y,contacts,hist,matched⟩ := replay_metered sh replayed same.1 schedule
  have full : FullMatches (wordCircuit w) f y :=
    ⟨matched,(replay_length replayed).trans same.2⟩
  have total := sum_balance hist (List.range (wordCircuit w).sites.length)
  rw [actual_budget replayed,charged] at total
  have executed := metered_run hist
  rw [len] at executed
  exact ⟨es,y,contacts,replayed,hist,len,full,executed,total⟩

theorem word_native (n : Nat) (m : Mode) (a b : Operand) (c : Bool)
    {x : Native} (same : FullMatches (wordCircuit (n+1))
      ⟨entryWord (n+1) m c,load (n+1) a b⟩ x)
    (schedule : Nat → Schedule) :
    let graph := wordCircuit (n+1)
    let s : Config := ⟨entryWord (n+1) m c,load (n+1) a b⟩
    let f : Config := ⟨.exit (terminal m (finalFlag (n+1) m a b c)),load (n+1) a (resultOperand (n+1) m a b c)⟩
    let steps := wordCost (n+1) m a b c
    FirstExit (advance graph) (fun s => ready s = true) s f steps ∧
    ∃ es y contacts, replay graph es s = some f ∧ Metered graph es schedule x y contacts ∧
      es.length = steps ∧ FullMatches graph f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire graph) schedule steps x = some y ∧
      ((List.range graph.sites.length).map contacts).sum +
        ((List.range graph.sites.length).map (fun i => debt (y.stages i 0))).sum =
      7*steps + ((List.range graph.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  exact ⟨word_first n m a b c,native_from_meter (n+1) (by omega) _ _ _ _
    (word_meter (n+1) (n+1) m a b c) (room_cost (n+1) m a b c) same schedule⟩

theorem right_native (n : Nat) (a b : Operand) (c : Bool)
    {x : Native} (same : FullMatches (wordCircuit (n+1))
      ⟨entryRight (n+1) c,load (n+1) a b⟩ x)
    (schedule : Nat → Schedule) :
    let graph := wordCircuit (n+1)
    let s : Config := ⟨entryRight (n+1) c,load (n+1) a b⟩
    let f : Config := ⟨.exit (13+(rightFlag (n+1) b c).toNat),load (n+1) a (rightResult (n+1) b c)⟩
    let steps := rightCost (n+1) a b c
    FirstExit (advance graph) (fun s => ready s = true) s f steps ∧
    ∃ es y contacts, replay graph es s = some f ∧ Metered graph es schedule x y contacts ∧
      es.length = steps ∧ FullMatches graph f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire graph) schedule steps x = some y ∧
      ((List.range graph.sites.length).map contacts).sum +
        ((List.range graph.sites.length).map (fun i => debt (y.stages i 0))).sum =
      7*steps + ((List.range graph.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  have charge : 2*rightHalf (n+1) a b c+12*rightHalf (n+1) a b c =
      7*rightCost (n+1) a b c := by
    have h := right_half_cost (n+1) a b c
    omega
  exact ⟨right_first n a b c,native_from_meter (n+1) (by omega) _ _ _ _
    (right_meter (n+1) (n+1) a b c) charge same schedule⟩

#print axioms right_first
#print axioms native_from_meter
#print axioms word_native
#print axioms right_native
end MarbleCore.RegisterFlagWord
