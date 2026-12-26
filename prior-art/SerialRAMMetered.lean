import SerialRAMProof

namespace MarbleCore.SerialRAM12
open PriorArt Certificate HierarchicalReceipt Common OneBarrelReceiptAdapter

inductive Command where
  | load | store | setAddress (v : Fin 2)

def start (op : Command) (a : Fin 2) (x y d : Fin 4) : Config :=
  match op with
  | .load => config loadEntry a x y d
  | .store => config storeEntry a x y d
  | .setAddress v => config (setAddressEntry v.val) a x y d

def finish (op : Command) (a : Fin 2) (x y d : Fin 4) : Config :=
  match op with
  | .load => loadExpected a x y d
  | .store => storeExpected a x y d
  | .setAddress v => addressExpected v x y d

def callBudget (op : Command) (a : Fin 2) (x y d : Fin 4) : Nat :=
  match op with
  | .load | .store => transferCalls a x y d
  | .setAddress v => addressCalls a v

def expectedCut (op : Command) (a : Fin 2) (x y d : Fin 4) : List CutWrite :=
  match op with
  | .load => loadCut a x y
  | .store => storeCut a d
  | .setAddress _ => []

theorem command_honest (op : Command) (a : Fin 2) (x y d : Fin 4) :
    ∃ es, replay layout es (start op a x y d) = some (finish op a x y d) ∧
      FirstExit (advance layout) (fun z => ready z = true)
        (start op a x y d) (finish op a x y d) (callBudget op a x y d) ∧
      es.length = callBudget op a x y d ∧ transcript es = expectedCut op a x y d ∧
      TreeRAM12.contacts es = 7*callBudget op a x y d := by
  cases op with
  | load => exact load_honest a x y d
  | store => exact store_honest a x y d
  | setAddress v => exact address_honest a v x y d

/-- Full checked serialized word transfer on the actual imported
hierarchy and every schedule, with no intervening helper resets. -/
theorem command_native (op : Command) (a : Fin 2) (x y d : Fin 4)
    {v : Native} (same : FullMatches layout (start op a x y d) v)
    (schedule : Nat → Schedule) :
    ∃ es yNative count,
      TypedElaboration.hierarchyReplay blueprint es (start op a x y d) =
        some (finish op a x y d) ∧
      es.length = callBudget op a x y d ∧ transcript es = expectedCut op a x y d ∧
      Metered layout es schedule v yNative count ∧ FullMatches layout (finish op a x y d) yNative ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire layout) schedule
        (callBudget op a x y d) v = some yNative ∧
      ((List.range layout.sites.length).map count).sum +
        ((List.range layout.sites.length).map (fun i => debt (yNative.stages i 0))).sum =
      7*callBudget op a x y d +
        ((List.range layout.sites.length).map (fun i => debt (v.stages i 0))).sum := by
  obtain ⟨es,rep,_,len,cut,totalCost⟩ := command_honest op a x y d
  have shared : Shared layout := by rw [← blueprint_exact]; exact flatten_shared blueprint
  obtain ⟨next,count,hist,matched⟩ := replay_metered shared rep same.1 schedule
  have run := metered_run hist
  rw [len] at run
  have total := sum_balance hist (List.range layout.sites.length)
  rw [actual_budget rep] at total
  change _ = TreeRAM12.contacts es + _ at total
  rw [totalCost] at total
  have hier : TypedElaboration.hierarchyReplay blueprint es (start op a x y d) = some (finish op a x y d) := by
    rw [← TypedElaboration.replay_flatten,blueprint_exact]
    exact rep
  exact ⟨es,next,count,hier,len,cut,hist,⟨matched,(replay_length rep).trans same.2⟩,run,total⟩

#print axioms command_honest
#print axioms command_native
end MarbleCore.SerialRAM12
