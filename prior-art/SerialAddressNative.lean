import SerialAddressSet

namespace MarbleCore.SerialRAMGenerator
open PriorArt Certificate HierarchicalReceipt Common OneBarrelReceiptAdapter

/-- Actual typed hierarchy and native SETADDR. Carries the existing
helper debt across this address change and produces a new AddressReady
boundary, rather than reinitializing cached address state. The
subsequent word_native theorem can use that same resulting native state. -/
theorem set_address_native (s : Shape) (a d : Nat) (v : Bool) (bits : List Bool)
    (positive : 0 < s.w) (hd : d < s.k) (ha : a < words s) (ar : AddressReady s a bits)
    {x : Native} (same : FullMatches (layout s) (cfg (setAddressBitEntry s d v.toNat) bits) x)
    (schedule : Nat → Schedule) :
    let final := setterSpec s d v (levelCount s d) 0 bits
    let finish := cfg (.exit (2+2*d+v.toNat)) final
    let calls := levelCount s d * writeCalls (bitAt a (s.k-1-d)) v
    ∃ es y count,
      TypedElaboration.hierarchyReplay (blueprint s positive) es
        (cfg (setAddressBitEntry s d v.toNat) bits) = some finish ∧
      FirstExit (Certificate.advance (layout s)) (fun z => ready z = true)
        (cfg (setAddressBitEntry s d v.toNat) bits) finish calls ∧
      es.length = calls ∧
      AddressReady s (setAddress s a d v) final ∧ setAddress s a d v < words s ∧
      (∀ r, (∀ i, i < levelCount s d → r ≠ replica s d i) → final[r]? = bits[r]?) ∧
      Metered (layout s) es schedule x y count ∧ FullMatches (layout s) finish y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire (layout s)) schedule calls x = some y ∧
      ((List.range (layout s).sites.length).map count).sum +
        ((List.range (layout s).sites.length).map (fun i => debt (y.stages i 0))).sum =
      7*calls + ((List.range (layout s).sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  obtain ⟨es,rep,len,charged,frame,valid,_⟩ := set_address_honest s a d v bits positive hd ha ar
  have shared : Shared (layout s) := by rw [← blueprint_exact s positive]; exact flatten_shared _
  obtain ⟨y,count,hist,m⟩ := replay_metered shared rep same.1 schedule
  have run := metered_run hist
  rw [len] at run
  have total := sum_balance hist (List.range (layout s).sites.length)
  rw [actual_budget rep] at total
  change _ = TreeRAM12.contacts es + _ at total
  rw [charged,Nat.mul_assoc] at total
  have hier : TypedElaboration.hierarchyReplay (blueprint s positive) es
      (cfg (setAddressBitEntry s d v.toNat) bits) =
      some (cfg (.exit (2+2*d+v.toNat)) (setterSpec s d v (levelCount s d) 0 bits)) := by
    rw [← TypedElaboration.replay_flatten,blueprint_exact]; exact rep
  have lp : 0 < es.length := by
    rw [len]
    apply Nat.mul_pos
    · unfold levelCount contexts
      exact Nat.mul_pos (by omega) (Nat.pow_pos (by decide))
    · unfold writeCalls; split <;> decide
  have first := positive_terminal_first rep lp rfl
  rw [len] at first
  refine ⟨es,y,count,hier,first,len,frame,valid,?_,hist,
    ⟨m,(replay_length rep).trans same.2⟩,run,total⟩
  intro r out
  exact setter_frame s d _ 0 r v bits (fun i _ hi => out i (by omega))

#print axioms set_address_native
end MarbleCore.SerialRAMGenerator
