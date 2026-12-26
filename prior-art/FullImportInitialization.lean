import FullImportCheck

/-! The validated external initial bit-array denotes an actual native
start from rest. No promise about unvalidated data is needed. In later
checkpoints, the existing replayCheck_native theorem still requires
the actual matched state, preserving nonzero unfinished helper stages. -/
namespace PriorArt.FullImportCheck
open Certificate HierarchicalReceipt Common OneBarrelReceiptAdapter

theorem shared_validState_prepare {c : Circuit} {s : Config}
    (shared : Shared c) (valid : validState c s.state = true) :
    FullMatches c s (prepare s) := by
  simp only [validState,Bool.and_eq_true,beq_iff_eq,List.all_eq_true] at valid
  refine ⟨initialize_matches s ?_,valid.1⟩
  intro i old lookup
  have hi := (List.getElem?_eq_some_iff.mp lookup).choose
  have hc : i < c.sites.length := by omega
  let site := c.sites[i]
  have hs : c.sites[i]? = some site := List.getElem?_eq_getElem hc
  have pair : (site,old) ∈ c.sites.zip s.state := by
    apply List.mem_of_getElem? (i := i)
    rw [List.zip_eq_zipWith,List.getElem?_zipWith,hs,lookup]
  have bound := valid.2 (site,old) pair
  change decide (old < site.component.stateCount) = true at bound
  rw [shared i site hs] at bound
  exact of_decide_eq_true bound

theorem replayCheck_prepare {d : Compact} {r : GameReceipt}
    (h : replayCheck d r = true) :
    FullMatches (decode d) r.initialConfig (prepare r.initialConfig) := by
  obtain ⟨b,eq,_,_⟩ := replayCheck_sound h
  have shared : Shared (decode d) := by rw [← eq]; exact flatten_shared b
  simp only [replayCheck,Bool.and_eq_true,decide_eq_true_eq] at h
  exact shared_validState_prepare shared h.1.1.1.2

/-- Start the accepted instruction with every helper at its declared
home position. For every admitted schedule this native execution is
the same checked positive traversal, with exact finite-board contact
count plus its final pending return debt. The proof uses initial rest
once, not a fresh initializer at each instruction boundary. -/
theorem replayCheck_native_from_rest {d : Compact} {r : GameReceipt}
    (h : replayCheck d r = true) (schedule : Nat → Schedule) :
    let c := decode d
    let es := r.events.toList.map RawEvent.decode
    let x := prepare r.initialConfig
    FirstExit (advance c) (fun s => checkpoint d s = true)
      r.initialConfig r.finalConfig es.length ∧
    ∃ y count, Metered c es schedule x y count ∧ FullMatches c r.finalConfig y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) schedule es.length x = some y ∧
      ((List.range c.sites.length).map count).sum +
        ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =
      (es.map (fun e => cost (e.inlet == 1))).sum := by
  dsimp only
  obtain ⟨first,y,count,hist,matched,run,total⟩ :=
    replayCheck_native h (replayCheck_prepare h) schedule
  have zero (sites : List Nat) :
      (sites.map (fun i => debt ((prepare r.initialConfig).stages i 0))).sum = 0 := by
    induction sites with
    | nil => rfl
    | cons i sites ih =>
      simp only [List.map_cons,List.sum_cons]
      change 0 + (sites.map (fun i => debt ((prepare r.initialConfig).stages i 0))).sum = 0
      omega
  rw [zero,Nat.add_zero] at total
  exact ⟨first,y,count,hist,matched,run,total⟩

#print axioms shared_validState_prepare
#print axioms replayCheck_prepare
#print axioms replayCheck_native_from_rest
end PriorArt.FullImportCheck
