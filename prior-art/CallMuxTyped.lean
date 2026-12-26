import CallMux
import RegisterALUWordNative

namespace MarbleCore.CallMux
open PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy RippleSeries RippleMeter
  TypedElaboration FlatImport OneBarrelReceiptAdapter
open MarbleCore.CallMarker
open MarbleCore.RegisterALUWord (siteOK site_mono typedPos_mono)

theorem scan_valid (n o : Nat) (op : 0<o) :
    typedPosValid (4*n) o (scanEntry n) = true := by
  cases n <;> simp [scanEntry,typedPosValid] <;> omega

theorem marker_connect_valid (n total : Nat) (bound : n<total) (e : Nat) :
    typedPosValid (4*(n+1)) (total+2) (CallMarker.connect total n e) = true := by
  cases e with
  | zero => simp [CallMarker.connect,typedPosValid]; omega
  | succ e =>
    cases e with
    | zero => simp [CallMarker.connect,typedPosValid]
    | succ e =>
      exact typedPos_mono (by omega) (scan_valid n (total+2) (by omega))

theorem bank_exit (total n : Nat) : (bankAux total n).exitCount=total+2 := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

theorem valid_shift_sites (lo : Circuit) (k n o : Nat)
    (h : validSL lo=true) (nk : k+lo.sites.length≤n) (f : Nat → Position)
    (ok : ∀ e, e<lo.exitCount → typedPosValid n o (f e)=true) :
    (lo.sites.map (shifted k f)).all (siteOK n o)=true := by
  apply List.all_eq_true.mpr
  intro s hs
  obtain ⟨v,hv,rfl⟩ := List.mem_map.mp hs
  have q := List.all_eq_true.mp h _ hv
  simp only [Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq,List.all_eq_true] at q
  simp only [siteOK,shifted,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq,List.length_map,List.all_eq_true]
  refine ⟨q.1,?_⟩
  intro p hp
  obtain ⟨x,hx,rfl⟩ := List.mem_map.mp hp
  have u := q.2 x hx
  cases x with
  | inlet i p =>
    simp only [shiftPos,typedPosValid,Bool.and_eq_true,decide_eq_true_eq] at u ⊢
    exact ⟨by omega,u.2⟩
  | exit e =>
    exact ok e (by simpa [typedPosValid] using u)

theorem bank_valid (total n : Nat) (bound : n≤total) : validSL (bankAux total n)=true := by
  induction n with
  | zero => rfl
  | succ n ih =>
    have h := ih (by omega)
    unfold validSL at h ⊢
    rw [bank_length,bank_exit] at h ⊢
    change (bankAux total n).sites.all (siteOK (4*n) (total+2))=true at h
    change (bankAux total (n+1)).sites.all (siteOK (4*(n+1)) (total+2))=true
    rw [bankAux,attach,List.all_append,Bool.and_eq_true,bank_length]
    refine ⟨List.all_eq_true.mpr ?_,valid_shift_sites marker (4*n) (4*(n+1)) (total+2)
      marker_valid (by rw [CallMarker.size]; omega) _ (fun e _ => marker_connect_valid n total (by omega) e)⟩
    intro s hs
    exact site_mono _ _ _ _ (by omega) (List.all_eq_true.mp h s hs)

theorem before_valid (n : Nat) (b : Bool) : validSL (before n b)=true := by
  have h := bank_valid n n (Nat.le_refl _)
  unfold validSL at h ⊢
  rw [bank_length,bank_exit] at h
  rw [before_size]
  have be : (before n b).exitCount=n+2 := bank_exit n n
  rw [be]
  change (bankAux n n).sites.all (siteOK (4*n) (n+2))=true at h
  change (before n b).sites.all (siteOK (4*n+16) (n+2))=true
  rw [before,attach,List.all_append,Bool.and_eq_true]
  change _ ∧ (RegisterCell.circuit.sites.map (shifted (bankAux n n).sites.length (returnWire n b))).all _=true
  rw [bank_length]
  refine ⟨List.all_eq_true.mpr ?_,valid_shift_sites RegisterCell.circuit (4*n) (4*n+16) (n+2)
      RegisterCell.circuit_admissible (by rw [RegisterCell.circuit_size]; omega) _ ?_⟩
  · intro s hs
    exact site_mono _ _ _ _ (by omega) (List.all_eq_true.mp h s hs)
  · intro e _
    unfold returnWire
    split
    · exact typedPos_mono (by omega) (scan_valid n (n+2) (by omega))
    · simp [typedPosValid]

theorem request_valid (n : Nat) (b : Bool) : typedPosValid (4*n+16) (n+2) (request n b)=true := by
  cases b <;> simp [request,shiftPos,writeOp,RegisterCell.entry,RegisterCell.entryMap,RegisterCell.opCode,
    RegisterCell.positionCode,typedPosValid] <;> omega

theorem circuit_valid (n : Nat) (b : Bool) : validSL (circuit n b)=true := by
  have h := before_valid n b
  unfold validSL at h ⊢
  rw [before_size] at h
  have be : (before n b).exitCount=n+2 := bank_exit n n
  rw [be] at h
  rw [CallMux.size]
  apply List.all_eq_true.mpr
  intro s hs
  obtain ⟨v,hv,rfl⟩ := List.mem_map.mp hs
  have q := List.all_eq_true.mp h _ hv
  simp only [Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq,List.all_eq_true] at q
  simp only [Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq,List.length_map,List.all_eq_true]
  refine ⟨q.1,?_⟩
  intro p hp
  obtain ⟨x,hx,rfl⟩ := List.mem_map.mp hp
  have u := q.2 x hx
  cases x with
  | inlet i j => exact u
  | exit e =>
    change typedPosValid (4*n+16) (n+2) (outerWire n b e)=true
    unfold outerWire
    split
    · exact request_valid n b
    · exact u

def blueprint (n : Nat) (b : Bool) : Blueprint n (n+2) :=
  let c := circuit n b
  .wrap (importValid c (by change 0 < (circuit n b).sites.length; rw [CallMux.size]; omega) (circuit_valid n b))
    (fun i => ⟨8*i.val+1,by simp [c,CallMux.size]; have := i.isLt; omega⟩) Sum.inr

theorem flatten_exact (n : Nat) (b : Bool) : flatten (blueprint n b)=circuit n b := by
  rw [blueprint,RegisterCell.wrap_entry_only]
  exact flatten_import _ _ _

theorem half_count (n i : Nat) (old b : Bool) : count n i old b=2*half n i old b := by
  simp [count,half,RegisterCell.visits]; omega

theorem call_receipt (n i : Nat) (old b : Bool) (h : i<n) :
    ∃ es, replay (circuit n b) es (start n i old)=some (finish n i b) ∧
      es.length=count n i old b ∧ RegisterCell.senseCount es=half n i old b ∧
      RegisterCell.lineCount es=half n i old b ∧
      (es.map fun e => cost (e.inlet == 1)).sum=14*half n i old b := by
  have met := call_meter n i old b h
  obtain ⟨es,cap⟩ := MarbleCore.RegisterALUWord.capture_complete (MarbleCore.RegisterALUWord.meter_runs met)
  obtain ⟨rr,len⟩ := RegisterCell.capture_replays cap
  have mr := MarbleCore.RegisterALUWord.meter_replay rr
  rw [len] at mr
  have eq := Option.some.inj (met.symm.trans mr)
  simp only [Result.mk.injEq,true_and] at eq
  refine ⟨es,rr,len,eq.1.symm,eq.2.symm,?_⟩
  rw [MarbleCore.RegisterALUWord.contacts_sum,len,half_count,←eq.2]
  omega

theorem call_native (n i : Nat) (old b : Bool) (h : i<n) (x : Native)
    (same : FullMatches (circuit n b) (start n i old) x) (schedule : Nat → Schedule) :
    ∃ es y contacts, Metered (circuit n b) es schedule x y contacts ∧ es.length=count n i old b ∧
      FullMatches (circuit n b) (finish n i b) y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire (circuit n b)) schedule es.length x = some y ∧
      ((List.range (circuit n b).sites.length).map contacts).sum +
        ((List.range (circuit n b).sites.length).map (fun i => debt (y.stages i 0))).sum =
      14*half n i old b + ((List.range (circuit n b).sites.length).map (fun i => debt (x.stages i 0))).sum := by
  obtain ⟨es,rr,len,_,_,charge⟩ := call_receipt n i old b h
  have shared := flatten_shared (blueprint n b)
  rw [flatten_exact] at shared
  obtain ⟨y,contacts,hist,m⟩ := replay_metered shared rr same.1 schedule
  have hlen := (replay_length rr).trans same.2
  have total := sum_balance hist (List.range (circuit n b).sites.length)
  rw [actual_budget rr,charge] at total
  exact ⟨es,y,contacts,hist,len,⟨m,hlen⟩,metered_run hist,total⟩

theorem enter_exact (n : Nat) (b : Bool) (i : Fin n) :
    encodeEntry (enter (blueprint n b) i)=callerEntry i.val := by
  let c := circuit n b
  let p : Fin (2*c.sites.length) := ⟨8*i.val+1,by simp [c,CallMux.size]; have := i.isLt; omega⟩
  have pos : 0<c.sites.length := by simp [c,CallMux.size]
  have h := (balancedExpose c.sites.length pos).input_eq p
  change Position.inlet
    (enter (balancedExpose c.sites.length pos).blueprint p).1.val
    (enter (balancedExpose c.sites.length pos).blueprint p).2.val = _
  rw [h.1,h.2]
  simp [p,callerEntry]
  omega

#print axioms enter_exact
#print axioms circuit_valid
#print axioms flatten_exact
#print axioms call_receipt
#print axioms call_native
end MarbleCore.CallMux
