import SerialTransferWord

namespace MarbleCore.SerialRAMGenerator
open PriorArt Certificate HierarchicalReceipt Common

theorem nextBits_ne (s : Shape) (a i r : Nat) (op : Transfer) (bits : List Bool)
    (other : r ≠ destination s a i op) :
    (nextBits s a i op bits)[r]? = bits[r]? :=
  List.getElem?_set_ne (Ne.symm other)

theorem spec_length (s : Shape) (a n i : Nat) (op : Transfer) (bits : List Bool) :
    (transferSpec s a op n i bits).bits.length = bits.length := by
  induction n generalizing i bits with
  | zero => rfl
  | succ n ih => simp [transferSpec,ih,nextBits]

/-- The only altered logical cells are the declared consecutive
destination bits. The physical ready-bank frame was already proved
by the literal local-call lift. -/
theorem spec_frame (s : Shape) (a n i r : Nat) (op : Transfer) (bits : List Bool)
    (other : ∀ j, i ≤ j → j < i+n → r ≠ destination s a j op) :
    (transferSpec s a op n i bits).bits[r]? = bits[r]? := by
  induction n generalizing i bits with
  | zero => rfl
  | succ n ih =>
    simp only [transferSpec]
    rw [ih (i+1) _ (fun j lo hi => other j (by omega) (by omega))]
    exact nextBits_ne s a i r op bits (other i (by omega) (by omega))

theorem spec_source_unchanged (s : Shape) (a n i j : Nat) (op : Transfer) (bits : List Bool)
    (ha : a < words s) (hi : i+n ≤ s.w) (hj : j < s.w) :
    (transferSpec s a op n i bits).bits[source s a j op]? = bits[source s a j op]? := by
  apply spec_frame
  intro k lo hk
  exact source_dest_disjoint s a j k op ha hj (by omega)

/-- Each actual target bit receives the corresponding original source
bit (not a mutable alias or value from an intermediate destination). -/
theorem spec_written (s : Shape) (a n i j : Nat) (op : Transfer) (bits : List Bool)
    (ha : a < words s) (hi : i+n ≤ s.w) (hj : i ≤ j) (hlt : j < i+n)
    (size : bits.length = allCells s) :
    (transferSpec s a op n i bits).bits[destination s a j op]? =
      bits[source s a j op]? := by
  induction n generalizing i bits with
  | zero => omega
  | succ n ih =>
    have iw : i < s.w := by omega
    have jw : j < s.w := by omega
    simp only [transferSpec]
    by_cases same : j=i
    · subst j
      have frame : ∀ j, i+1 ≤ j → j < i+1+n →
          destination s a i op ≠ destination s a j op := by
        intro j lo _
        intro eq
        have h := dest_injective s a i j op eq
        omega
      rw [spec_frame s a n (i+1) (destination s a i op) op _ frame]
      unfold nextBits
      rw [List.getElem?_set_self (by rw [size]; exact dest_bound s a i op ha iw)]
      exact (getBit_actual bits (source s a i op) (by rw [size]; exact source_bound s a i op ha iw)).symm
    · rw [ih (i+1) _ (by omega) (by omega) (by omega) (by simp [nextBits,size])]
      exact nextBits_ne s a i (source s a j op) op bits (source_dest_disjoint s a j i op ha jw iw)

theorem untouched_error (s : Shape) (a i j : Nat) (op : Transfer) (bits : List Bool)
    (ha : a < words s) (hi : i < s.w) (hj : j < s.w) (ne : j ≠ i) :
    bitError s a j op (nextBits s a i op bits) = bitError s a j op bits := by
  have nd : destination s a j op ≠ destination s a i op :=
    fun eq => ne (dest_injective s a j i op eq)
  have ns := source_dest_disjoint s a j i op ha hj hi
  unfold bitError getBit
  rw [nextBits_ne s a i _ op bits nd,nextBits_ne s a i _ op bits ns]

/-- Hamming count is computed from the ORIGINAL two words, not from
a changing intermediate destination. -/
theorem spec_hamming (s : Shape) (a n i : Nat) (op : Transfer) (bits : List Bool)
    (ha : a < words s) (hi : i+n ≤ s.w) :
    (transferSpec s a op n i bits).changed =
      ((List.range' i n).map (fun j => bitError s a j op bits)).sum := by
  induction n generalizing i bits with
  | zero => rfl
  | succ n ih =>
    simp only [transferSpec,List.range'_succ,List.map_cons,List.sum_cons]
    rw [ih (i+1) _ (by omega)]
    have eq : ((List.range' (i+1) n).map (fun j => bitError s a j op (nextBits s a i op bits))) =
        ((List.range' (i+1) n).map (fun j => bitError s a j op bits)) := by
      apply List.map_congr_left
      intro j mem
      obtain ⟨idx,hidx,eq⟩ := List.mem_range'.mp mem
      simp only [Nat.one_mul] at eq
      exact untouched_error s a i j op bits ha (by omega) (by omega) (by omega)
    rw [eq]

def hammingWord (s : Shape) (a : Nat) (op : Transfer) (bits : List Bool) : Nat :=
  ((List.range s.w).map fun j => bitError s a j op bits).sum

/-- Complete end-to-end parametric serial word transfer, including exact
Hamming-dependent count and original-source bit equality. No new cell or
state is allocated during traversal. -/
theorem whole_transfer_frame (s : Shape) (a : Nat) (op : Transfer) (bits : List Bool)
    (ar : AddressReady s a bits) (ha : a < words s) (positive : 0 < s.w) :
    let spec := transferSpec s a op s.w 0 bits
    ∃ es, replay (layout s) es (cfg (transferEntry s 0 op) bits) =
      some (cfg (transferEnd op) spec.bits) ∧
      es.length = s.w*(12*s.k+20)+10*hammingWord s a op bits ∧
      TreeRAM12.contacts es = 7*(s.w*(12*s.k+20)+10*hammingWord s a op bits) ∧
      AddressReady s a spec.bits ∧
      (∀ j, j < s.w → spec.bits[destination s a j op]? = bits[source s a j op]?) ∧
      (∀ r, (∀ j, j < s.w → r ≠ destination s a j op) → spec.bits[r]? = bits[r]?) := by
  dsimp only
  obtain ⟨es,rr,len,cost,frame⟩ := whole_transfer s a bits op ar ha positive
  have he : (transferSpec s a op s.w 0 bits).changed = hammingWord s a op bits := by
    rw [spec_hamming s a s.w 0 op bits ha (by simp),← List.range_eq_range',hammingWord]
  rw [he] at len cost
  exact ⟨es,rr,len,cost,frame,
    (fun j hj => spec_written s a s.w 0 j op bits ha (by simp) (by omega) (by omega) ar.1),
    fun r h => spec_frame s a s.w 0 r op bits (fun j _ hj => h j (by omega))⟩

#print axioms spec_frame
#print axioms spec_source_unchanged
#print axioms spec_written
#print axioms spec_hamming
#print axioms whole_transfer_frame
end MarbleCore.SerialRAMGenerator
