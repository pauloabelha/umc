import SerialGeneralAdmissible

namespace MarbleCore.SerialRAMGenerator
open PriorArt Certificate HierarchicalReceipt Common OneBarrelReceiptAdapter

/-- Positive successful trace ending at a true terminal cannot have
an earlier terminal: a terminal has no next primitive transition. -/
theorem positive_terminal_first {c : Circuit} {s f : Config} {es : List Event}
    (rep : replay c es s = some f) (pos : 0 < es.length) (done : ready f = true) :
    FirstExit (Certificate.advance c) (fun z => ready z = true) s f es.length := by
  have path := replay_sound rep
  refine ⟨pos,path,done,?_⟩
  intro i ipos lt
  obtain ⟨t,ht⟩ := run_prefix path (by omega : i ≤ es.length)
  refine ⟨t,ht,?_⟩
  intro stop
  have noMove : Certificate.advance c t = none := by
    rcases t with ⟨p,store⟩
    cases p with
    | exit _ => rfl
    | inlet _ _ => simp [ready] at stop
  have eq : es.length = i+(es.length-i-1+1) := by omega
  rw [eq,run_append,ht] at path
  have noRun := terminal_stops (step := Certificate.advance c) noMove (es.length-i-1)
  simp [noRun] at path

/-- Full parametric LOAD/STORE theorem: actual typed hierarchical
execution, exact word-copy state frame, and actual native one-barrel
execution for every admissible asynchronous delay/priority stream. -/
theorem word_native (s : Shape) (a : Nat) (op : Transfer) (bits : List Bool)
    (ar : AddressReady s a bits) (ha : a < words s) (positive : 0 < s.w)
    {x : Native} (same : FullMatches (layout s) (cfg (transferEntry s 0 op) bits) x)
    (schedule : Nat → Schedule) :
    let spec := transferSpec s a op s.w 0 bits
    let finish := cfg (transferEnd op) spec.bits
    let calls := s.w*(12*s.k+20)+10*hammingWord s a op bits
    ∃ es y count,
      TypedElaboration.hierarchyReplay (blueprint s positive) es
        (cfg (transferEntry s 0 op) bits) = some finish ∧
      FirstExit (Certificate.advance (layout s)) (fun z => ready z = true)
        (cfg (transferEntry s 0 op) bits) finish calls ∧
      es.length = calls ∧
      (∀ j, j < s.w → spec.bits[destination s a j op]? = bits[source s a j op]?) ∧
      (∀ r, (∀ j, j < s.w → r ≠ destination s a j op) → spec.bits[r]? = bits[r]?) ∧
      AddressReady s a spec.bits ∧
      Metered (layout s) es schedule x y count ∧ FullMatches (layout s) finish y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire (layout s)) schedule calls x = some y ∧
      ((List.range (layout s).sites.length).map count).sum +
        ((List.range (layout s).sites.length).map (fun i => debt (y.stages i 0))).sum =
      7*calls + ((List.range (layout s).sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  obtain ⟨es,rep,len,charged,frame,writes,untouched⟩ :=
    whole_transfer_frame s a op bits ar ha positive
  have shared : Shared (layout s) := by
    rw [← blueprint_exact s positive]; exact flatten_shared _
  obtain ⟨y,count,hist,m⟩ := replay_metered shared rep same.1 schedule
  have run := metered_run hist
  rw [len] at run
  have total := sum_balance hist (List.range (layout s).sites.length)
  rw [actual_budget rep] at total
  change _ = TreeRAM12.contacts es + _ at total
  rw [charged] at total
  have hier : TypedElaboration.hierarchyReplay (blueprint s positive) es
      (cfg (transferEntry s 0 op) bits) =
      some (cfg (transferEnd op) (transferSpec s a op s.w 0 bits).bits) := by
    rw [← TypedElaboration.replay_flatten,blueprint_exact]
    exact rep
  have lp : 0 < es.length := by
    rw [len]
    have h : 0 < 12*s.k+20 := by omega
    have hh := Nat.mul_pos positive h
    omega
  have done : ready (cfg (transferEnd op) (transferSpec s a op s.w 0 bits).bits) = true := by
    cases op <;> rfl
  have first := positive_terminal_first rep lp done
  rw [len] at first
  exact ⟨es,y,count,hier,first,len,writes,untouched,frame,hist,
    ⟨m,(replay_length rep).trans same.2⟩,run,total⟩

#print axioms positive_terminal_first
#print axioms word_native
end MarbleCore.SerialRAMGenerator
