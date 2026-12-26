import SerialDecoderProof

namespace MarbleCore.SerialRAMGenerator
open PriorArt Certificate HierarchicalReceipt Common
open RegisterCell

/-- Only the decoder replica prefix and full bank size are constrained.
Other words/register bits may vary during a real LOAD/STORE. -/
def AddressReady (s : Shape) (a : Nat) (bits : List Bool) : Prop :=
  bits.length = allCells s ∧
  ∀ ctx d p, ctx < contexts s → d < s.k → p < 2^d →
    bits[node s ctx (heap d p)]? = some (bitAt a (s.k-1-d))

theorem address_ready (s : Shape) (a : Nat) (memWords : List Nat) (extWord : Nat) :
    AddressReady s a (logical s a memWords extWord) :=
  ⟨logical_length s a memWords extWord,
   fun ctx d p hc hd hp => decoder_bit s a ctx d p memWords extWord hc hd hp⟩

theorem address_frame {s : Shape} {a : Nat} {bits : List Bool}
    (h : AddressReady s a bits) {r : Nat} (other : addrCells s ≤ r) (b : Bool) :
    AddressReady s a (bits.set r b) := by
  refine ⟨by simp [h.1],?_⟩
  intro ctx d p hc hd hp
  have idx := node_bound s ctx _ hc (heap_internal hd hp)
  rw [List.getElem?_set_ne (by omega : r ≠ node s ctx (heap d p))]
  exact h.2 ctx d p hc hd hp

theorem decoder_walk_general (s : Shape) (a ctx d p n : Nat) (bits : List Bool)
    (ar : AddressReady s a bits)
    (hc : ctx < contexts s) (length : d+n = s.k) (positive : n > 0) (hp : p < 2^d) :
    ∃ es, replay (layout s) es (cfg (call (node s ctx (heap d p)) .read) bits) =
      some (cfg (contextDestination s ctx (foldRemaining a n p)) bits) ∧
      es.length = 12*n ∧ TreeRAM12.contacts es = 84*n := by
  induction n generalizing d p with
  | zero => omega
  | succ n ih =>
    have hd : d < s.k := by omega
    obtain ⟨es,first,len,cost⟩ :=
      read_exact s bits _ _ ar.1 (ar.2 ctx d p hc hd hp)
    have idx : s.k-1-d = n := by omega
    rw [idx] at first
    let b := (bitAt a n).toNat
    have hb : b < 2 := by unfold b; cases bitAt a n <;> decide
    change replay _ es _ = some (cfg (continuation s (node s ctx (heap d p)) b) _) at first
    have childBound := prefix_child_bound hp hb
    cases n with
    | zero =>
      rw [decoder_finish s ctx d p b hc (by omega) hp hb] at first
      exact ⟨es,first,by simpa using len,by simpa using cost⟩
    | succ n =>
      rw [decoder_step s ctx d p b hc (by omega) hp hb] at first
      obtain ⟨tail,hr,tl,tc⟩ := ih (d+1) (2*p+b) (by omega) (by omega) childBound
      refine ⟨es++tail,?_,?_,?_⟩
      · rw [replay_append,first]; exact hr
      · simp only [List.length_append,len,tl,Nat.mul_succ]; omega
      · rw [SerialRAM12.contacts_append,cost,tc,Nat.mul_succ]; omega

theorem decoder_general (s : Shape) (a ctx : Nat) (bits : List Bool)
    (ar : AddressReady s a bits) (wordsBound : a < words s) (hc : ctx < contexts s) :
    ∃ es, replay (layout s) es (cfg (decoderEntry s ctx) bits) =
      some (cfg (contextDestination s ctx a) bits) ∧
      es.length = 12*s.k ∧ TreeRAM12.contacts es = 84*s.k := by
  by_cases zero : s.k = 0
  · have ae : a = 0 := by simp [words,zero] at wordsBound; omega
    subst a
    exact ⟨[],by simp [decoderEntry,nodes,words,zero,replay],
      by simp [zero],by simp [zero,TreeRAM12.contacts]⟩
  · have pos : 0 < s.k := by omega
    obtain ⟨es,rr,len,cost⟩ :=
      decoder_walk_general s a ctx 0 0 s.k bits ar hc (by simp) pos (by decide)
    have npos : nodes s ≠ 0 := by
      have q : 2^0 < 2^s.k := Nat.pow_lt_pow_right (by decide) pos
      simp [nodes,words]; omega
    have fc : foldRemaining a s.k 0 = a := by
      change a < 2^s.k at wordsBound
      rw [fold_correct,Nat.mul_zero,Nat.zero_add,Nat.mod_eq_of_lt wordsBound]
    simp only [decoderEntry,if_neg npos]
    rw [fc] at rr
    exact ⟨es,rr,len,cost⟩

#print axioms address_frame
#print axioms decoder_general
end MarbleCore.SerialRAMGenerator
