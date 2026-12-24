import SerialRAMGenerator

/-! Pure address-routing induction infrastructure. The heap positions
are names in the static binary network, not host-computed transitions
at execution time. -/
namespace MarbleCore.SerialRAMGenerator
open PriorArt Certificate
open RegisterCell

def heap (d p : Nat) : Nat := 2^d-1+p

theorem heap_depth (d p : Nat) (h : p < 2^d) :
    depth (heap d p) = d := by
  unfold depth
  apply (Nat.log2_eq_iff (by omega)).mpr
  have pos : 0 < 2^d := Nat.pow_pos (by decide)
  unfold heap
  rw [Nat.pow_succ]
  omega

theorem heap_child (d p b : Nat) :
    child (heap d p) b = heap (d+1) (2*p+b) := by
  have pos : 0 < 2^d := Nat.pow_pos (by decide)
  unfold child heap
  rw [Nat.pow_succ]
  omega

theorem heap_internal {k d p : Nat} (hd : d < k) (hp : p < 2^d) :
    heap d p < 2^k-1 := by
  have l : 2^(d+1) ≤ 2^k := Nat.pow_le_pow_right (by decide) (by omega)
  rw [Nat.pow_succ] at l
  have pos : 0 < 2^d := Nat.pow_pos (by decide)
  unfold heap
  omega

theorem prefix_child_bound {d p b : Nat} (hp : p < 2^d) (hb : b < 2) :
    2*p+b < 2^(d+1) := by rw [Nat.pow_succ]; omega

theorem node_bound (s : Shape) (ctx h : Nat) (hc : ctx < contexts s) (hh : h < nodes s) :
    node s ctx h < addrCells s := by
  have l := Nat.mul_le_mul_right (nodes s) (show ctx+1 ≤ contexts s by omega)
  rw [Nat.succ_mul] at l
  unfold node addrCells
  omega

theorem node_div (s : Shape) (ctx h : Nat) (hh : h < nodes s) :
    node s ctx h / nodes s = ctx := by
  unfold node
  rw [Nat.mul_comm ctx, Nat.mul_add_div (by omega),Nat.div_eq_of_lt hh,Nat.add_zero]

theorem node_mod (s : Shape) (ctx h : Nat) (hh : h < nodes s) :
    node s ctx h % nodes s = h := by
  unfold node
  rw [Nat.mul_comm ctx,Nat.mul_add_mod,Nat.mod_eq_of_lt hh]

/-- At an internal decoder level, the actual static wire selected by
the observed bit continues to the corresponding child. -/
theorem decoder_step (s : Shape) (ctx d p b : Nat)
    (hc : ctx < contexts s) (hd : d+1 < s.k)
    (hp : p < 2^d) (hb : b < 2) :
    continuation s (node s ctx (heap d p)) b =
      call (node s ctx (heap (d+1) (2*p+b))) .read := by
  have hh : heap d p < nodes s := heap_internal (by omega) hp
  have atNode := node_bound s ctx _ hc hh
  have childInternal : child (heap d p) b < nodes s := by
    rw [heap_child]
    exact heap_internal hd (prefix_child_bound hp hb)
  simp only [continuation,if_pos atNode,node_div s ctx _ hh,node_mod s ctx _ hh,if_pos hb]
  change (if child (heap d p) b < nodes s then
    call (node s ctx (child (heap d p) b)) .read else _) = _
  rw [if_pos childInternal,heap_child]

/-- The last address read routes across the actual wire to the selected
word/bit operation. Prefix is the accumulated prior address bits. -/
theorem decoder_finish (s : Shape) (ctx d p b : Nat)
    (hc : ctx < contexts s) (hd : d+1 = s.k)
    (hp : p < 2^d) (hb : b < 2) :
    continuation s (node s ctx (heap d p)) b =
      contextDestination s ctx (2*p+b) := by
  have hh : heap d p < nodes s := heap_internal (by omega) hp
  have atNode := node_bound s ctx _ hc hh
  have terminal : ¬ child (heap d p) b < nodes s := by
    rw [heap_child,hd]
    unfold heap nodes words
    omega
  simp only [continuation,if_pos atNode,node_div s ctx _ hh,node_mod s ctx _ hh,if_pos hb]
  change (if child (heap d p) b < nodes s then
    call (node s ctx (child (heap d p) b)) .read else _) = _
  rw [if_neg terminal]
  change contextDestination s ctx (child (heap d p) b - nodes s) = _
  rw [heap_child,hd]
  unfold heap nodes words
  congr 1
  omega

/-- The address bit at each actual replicated decoder cell depends only
on its physical depth. This is a statement about the retained list,
not a global-state query in the wire. -/
theorem decoder_bit (s : Shape) (a ctx d p : Nat) (memWords : List Nat) (extWord : Nat)
    (hc : ctx < contexts s) (hd : d < s.k) (hp : p < 2^d) :
    (logical s a memWords extWord)[node s ctx (heap d p)]? =
      some (bitAt a (s.k-1-d)) := by
  have hh : heap d p < nodes s := heap_internal hd hp
  have h := node_bound s ctx _ hc hh
  unfold logical
  rw [List.append_assoc,List.getElem?_append_left (by simpa using h),List.getElem?_map,
    List.getElem?_range h]
  simp [node_mod s ctx _ hh,heap_depth d p hp]

#print axioms heap_depth
#print axioms decoder_step
#print axioms decoder_finish
#print axioms decoder_bit
end MarbleCore.SerialRAMGenerator
