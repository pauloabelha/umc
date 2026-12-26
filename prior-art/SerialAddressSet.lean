import SerialAddressChain

namespace MarbleCore.SerialRAMGenerator
open PriorArt Certificate HierarchicalReceipt Common OneBarrelReceiptAdapter
open RegisterCell

def setterSpec (s : Shape) (d : Nat) (v : Bool) :
    Nat → Nat → List Bool → List Bool
  | 0,_,bits => bits
  | n+1,j,bits => setterSpec s d v n (j+1) (bits.set (replica s d j) v)

theorem setter_len (s : Shape) (d n j : Nat) (v : Bool) (bits : List Bool) :
    (setterSpec s d v n j bits).length = bits.length := by
  induction n generalizing j bits with
  | zero => rfl
  | succ n ih => simp [setterSpec,ih]

/-- The actual SET write chain touches exactly the physical replicas of
one address level, in ordinal order. Old field bits must agree before
the operation, then each local W0/W1 writes the requested new value. -/
theorem setter_walk (s : Shape) (d j n : Nat) (old v : Bool) (bits : List Bool)
    (hd : d < s.k) (length : j+n = levelCount s d) (positive : 0 < n)
    (size : bits.length = allCells s)
    (allOld : ∀ i, j ≤ i → i < levelCount s d → bits[replica s d i]? = some old) :
    ∃ es, replay (layout s) es (cfg (call (replica s d j) (writeValue v.toNat)) bits) =
      some (cfg (.exit (2+2*d+v.toNat)) (setterSpec s d v n j bits)) ∧
      es.length = n*writeCalls old v ∧ TreeRAM12.contacts es = 7*n*writeCalls old v := by
  induction n generalizing j bits with
  | zero => omega
  | succ n ih =>
    have hj : j < levelCount s d := by omega
    obtain ⟨es,first,len,cost⟩ := write_exact s bits _ old v size (allOld j (by omega) hj)
    rw [setter_wire s d j v hd hj] at first
    cases n with
    | zero =>
      have last : ¬ j+1 < levelCount s d := by omega
      rw [if_neg last] at first
      exact ⟨es,first,by simpa using len,by simpa using cost⟩
    | succ n =>
      have more : j+1 < levelCount s d := by omega
      rw [if_pos more] at first
      have restOld : ∀ i, j+1 ≤ i → i < levelCount s d →
          (bits.set (replica s d j) v)[replica s d i]? = some old := by
        intro i lo hi
        have ne : replica s d j ≠ replica s d i := by
          intro eq
          have q := replica_unique s d j i hd hj hi eq
          omega
        rw [List.getElem?_set_ne ne]
        exact allOld i (by omega) hi
      obtain ⟨tail,hr,tl,tc⟩ :=
        ih (j+1) (bits.set (replica s d j) v) (by omega) (by omega) (by simp [size]) restOld
      refine ⟨es++tail,?_,?_,?_⟩
      · rw [replay_append,first]; exact hr
      · simp only [List.length_append,len,tl,Nat.succ_mul]; omega
      · rw [SerialRAM12.contacts_append,cost,tc]
        simp only [Nat.mul_add,Nat.add_mul,Nat.mul_one]
        omega

theorem setter_frame (s : Shape) (d n j r : Nat) (v : Bool) (bits : List Bool)
    (outside : ∀ i, j ≤ i → i < j+n → r ≠ replica s d i) :
    (setterSpec s d v n j bits)[r]? = bits[r]? := by
  induction n generalizing j bits with
  | zero => rfl
  | succ n ih =>
    simp only [setterSpec]
    rw [ih (j+1) _ (fun i lo hi => outside i (by omega) (by omega))]
    exact List.getElem?_set_ne (Ne.symm (outside j (by omega) (by omega)))

theorem setter_written (s : Shape) (d n j i : Nat) (v : Bool) (bits : List Bool)
    (hd : d < s.k) (inside : j+n ≤ levelCount s d)
    (lo : j ≤ i) (hi : i < j+n) (size : bits.length = allCells s) :
    (setterSpec s d v n j bits)[replica s d i]? = some v := by
  induction n generalizing j bits with
  | zero => omega
  | succ n ih =>
    simp only [setterSpec]
    by_cases same : i=j
    · subst i
      have frame : ∀ i, j+1 ≤ i → i < j+1+n → replica s d j ≠ replica s d i := by
        intro i ilo ihi eq
        have q := replica_unique s d j i hd (by omega) (by omega) eq
        omega
      rw [setter_frame s d n (j+1) _ v _ frame]
      apply List.getElem?_set_self
      rw [size]
      have r := replica_bound s d j hd (by omega)
      unfold allCells
      omega
    · exact ih (j+1) _ (by omega) (by omega) (by omega) (by simp [size])

theorem node_to_replica (s : Shape) (ctx d p : Nat) (hc : ctx < contexts s)
    (hp : p < 2^d) :
    let j := 2^d*ctx+p
    j < levelCount s d ∧ replica s d j = node s ctx (heap d p) := by
  dsimp only
  have l := Nat.mul_le_mul_right (2^d) (show ctx+1 ≤ contexts s by omega)
  rw [Nat.succ_mul] at l
  refine ⟨?_,?_⟩
  · unfold levelCount
    rw [Nat.mul_comm (2^d) ctx]
    omega
  · unfold replica
    rw [Nat.mul_add_div (Nat.pow_pos (by decide)),Nat.div_eq_of_lt hp,Nat.add_zero,
      Nat.mul_add_mod,Nat.mod_eq_of_lt hp]

theorem other_depth_nonreplica (s : Shape) (ctx d p level j : Nat)
    (_hc : ctx < contexts s) (hd : d < s.k) (hp : p < 2^d)
    (hl : level < s.k) (hj : j < levelCount s level) (different : d ≠ level) :
    node s ctx (heap d p) ≠ replica s level j := by
  intro eq
  have x := heap_internal hd hp
  have parts := level_parts s level j hj
  have y := heap_internal hl parts.2
  have h := congrArg (fun r => r%nodes s) eq
  change node s ctx (heap d p)%nodes s =
    node s (j/2^level) (heap level (j%2^level))%nodes s at h
  rw [node_mod s ctx _ x,node_mod s _ _ y] at h
  have h' := congrArg depth h
  rw [heap_depth d p hp,heap_depth level _ parts.2] at h'
  exact different h'

/-- Specify the logical address update by toggling the identified bit
only when its previous value differs. This formula is an observer
specification; the hardware writes the actual requested W0/W1 route. -/
def setAddress (s : Shape) (a d : Nat) (v : Bool) : Nat :=
  if bitAt a (s.k-1-d) = v then a else a ^^^ 2^(s.k-1-d)

theorem bit_test (a i : Nat) : bitAt a i = a.testBit i := by
  rw [Nat.testBit_eq_decide_div_mod_eq]
  by_cases h : a / 2^i % 2 = 1 <;> simp [bitAt,h]

theorem address_bound (s : Shape) (a d : Nat) (v : Bool) (ha : a < words s)
    (hd : d < s.k) : setAddress s a d v < words s := by
  unfold setAddress
  split
  · exact ha
  · apply Nat.xor_lt_two_pow ha
    exact Nat.pow_lt_pow_right (by decide) (by omega)

theorem address_changed_bit (s : Shape) (a d : Nat) (v : Bool) :
    bitAt (setAddress s a d v) (s.k-1-d) = v := by
  unfold setAddress
  split
  · assumption
  · rename_i diff
    rw [bit_test,Nat.testBit_xor,Nat.testBit_two_pow]
    simp only [decide_true]
    rw [← bit_test]
    cases h : bitAt a (s.k-1-d) <;> cases v <;> simp_all

theorem address_other_bit (s : Shape) (a d e : Nat) (v : Bool)
    (hd : d < s.k) (he : e < s.k) (ne : e ≠ d) :
    bitAt (setAddress s a d v) (s.k-1-e) = bitAt a (s.k-1-e) := by
  unfold setAddress
  split
  · rfl
  · rw [bit_test,Nat.testBit_xor,Nat.testBit_two_pow]
    have other : s.k-1-d ≠ s.k-1-e := by omega
    simp [other,← bit_test]

/-- SETADDR at any valid depth makes the entire decoder ready for the
new actual address, and preserves every memory and exterior-register
bit (as well as the other address levels). -/
theorem address_ready_after (s : Shape) (a d : Nat) (v : Bool) (bits : List Bool)
    (ar : AddressReady s a bits) (hd : d < s.k) :
    AddressReady s (setAddress s a d v) (setterSpec s d v (levelCount s d) 0 bits) := by
  refine ⟨by rw [setter_len,ar.1],?_⟩
  intro ctx e p hc he hp
  by_cases same : e=d
  · subst e
    obtain ⟨bound,eq⟩ := node_to_replica s ctx d p hc hp
    rw [←eq,address_changed_bit]
    exact setter_written s d _ 0 _ v bits hd (by simp) (by omega) (by omega) ar.1
  · rw [address_other_bit s a d e v hd he same]
    have rest : ∀ j, 0 ≤ j → j < 0+levelCount s d → node s ctx (heap e p) ≠ replica s d j :=
      fun j _ h => other_depth_nonreplica s ctx e p d j hc he hp hd (by omega) same
    rw [setter_frame s d _ 0 _ v bits rest]
    exact ar.2 ctx e p hc he hp

/-- Parametric dynamic address update. Exactly 3w*2^d actual cell writes,
each eight or eighteen switch calls depending on the old/new bit.
No data register/memory or other address level is altered. -/
theorem set_address_honest (s : Shape) (a d : Nat) (v : Bool) (bits : List Bool)
    (positive : 0 < s.w) (hd : d < s.k) (ha : a < words s) (ar : AddressReady s a bits) :
    let old := bitAt a (s.k-1-d)
    let final := setterSpec s d v (levelCount s d) 0 bits
    ∃ es, replay (layout s) es (cfg (setAddressBitEntry s d v.toNat) bits) =
      some (cfg (.exit (2+2*d+v.toNat)) final) ∧
      es.length = levelCount s d * writeCalls old v ∧
      TreeRAM12.contacts es = 7*levelCount s d*writeCalls old v ∧
      AddressReady s (setAddress s a d v) final ∧ setAddress s a d v < words s ∧
      (∀ r, addrCells s ≤ r → final[r]? = bits[r]?) := by
  dsimp only
  have countPos : 0 < levelCount s d := by
    unfold levelCount contexts
    apply Nat.mul_pos (by omega) (Nat.pow_pos (by decide))
  obtain ⟨es,rr,len,cost⟩ := setter_walk s d 0 (levelCount s d)
    (bitAt a (s.k-1-d)) v bits hd (by simp) countPos ar.1
    (fun i _ hi => replica_value ar d i hd hi)
  rw [replica_first] at rr
  refine ⟨es,rr,len,cost,address_ready_after s a d v bits ar hd,address_bound s a d v ha hd,?_⟩
  intro r outside
  apply setter_frame
  intro i _ hi
  have b := replica_bound s d i hd (by omega)
  omega

#print axioms setter_walk
#print axioms address_ready_after
#print axioms set_address_honest
end MarbleCore.SerialRAMGenerator
