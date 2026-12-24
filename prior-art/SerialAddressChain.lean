import SerialGeneralNative

namespace MarbleCore.SerialRAMGenerator
open PriorArt Certificate
open RegisterCell

def levelCount (s : Shape) (d : Nat) : Nat := contexts s * 2^d

def replica (s : Shape) (d j : Nat) : Nat :=
  node s (j/2^d) (heap d (j%2^d))

theorem level_parts (s : Shape) (d j : Nat) (hj : j < levelCount s d) :
    j/2^d < contexts s ∧ j%2^d < 2^d :=
  ⟨(Nat.div_lt_iff_lt_mul (Nat.pow_pos (by decide : 0<2))).mpr hj,
   Nat.mod_lt _ (Nat.pow_pos (by decide))⟩

theorem replica_bound (s : Shape) (d j : Nat) (hd : d < s.k)
    (hj : j < levelCount s d) : replica s d j < addrCells s := by
  have parts := level_parts s d j hj
  exact node_bound s _ _ parts.1 (heap_internal hd parts.2)

theorem replica_unique (s : Shape) (d j j' : Nat) (hd : d < s.k)
    (hj : j < levelCount s d) (hj' : j' < levelCount s d)
    (eq : replica s d j = replica s d j') : j = j' := by
  have h := heap_internal hd (level_parts s d j hj).2
  have h' := heap_internal hd (level_parts s d j' hj').2
  have c : j/2^d = j'/2^d := by
    have q := congrArg (fun x => x/nodes s) eq
    change node s (j/2^d) (heap d (j%2^d))/nodes s = _ at q
    rw [node_div s _ _ h] at q
    change j/2^d = node s (j'/2^d) (heap d (j'%2^d))/nodes s at q
    rw [node_div s _ _ h'] at q
    exact q
  have p : j%2^d = j'%2^d := by
    have q := congrArg (fun x => x%nodes s) eq
    change node s (j/2^d) (heap d (j%2^d))%nodes s =
      node s (j'/2^d) (heap d (j'%2^d))%nodes s at q
    rw [node_mod s _ _ h,node_mod s _ _ h'] at q
    unfold heap at q; omega
  have x := Nat.mod_add_div j (2^d)
  have y := Nat.mod_add_div j' (2^d)
  rw [c,p] at x
  omega

theorem replica_value {s : Shape} {a : Nat} {bits : List Bool}
    (ar : AddressReady s a bits) (d j : Nat) (hd : d < s.k)
    (hj : j < levelCount s d) :
    bits[replica s d j]? = some (bitAt a (s.k-1-d)) := by
  have parts := level_parts s d j hj
  exact ar.2 _ _ _ parts.1 hd parts.2

theorem replica_first (s : Shape) (d : Nat) :
    replica s d 0 = node s 0 (firstAtDepth d) := by simp [replica,heap,firstAtDepth]

/-- Every physical setter W0/W1 completion follows the next replica of
this exact level, with no skipped or reinitialized address copy. -/
theorem setter_wire (s : Shape) (d j : Nat) (v : Bool) (hd : d < s.k)
    (hj : j < levelCount s d) :
    continuation s (replica s d j) (2+v.toNat) =
      if j+1 < levelCount s d then call (replica s d (j+1)) (writeValue v.toNat)
      else .exit (2+2*d+v.toNat) := by
  let P := 2^d
  let ctx := j/P
  let p := j%P
  have PP : 0 < P := Nat.pow_pos (by decide)
  have hc : ctx < contexts s := (level_parts s d j hj).1
  have hp : p < P := (level_parts s d j hj).2
  have hh := heap_internal hd hp
  have hnode := node_bound s ctx (heap d p) hc hh
  have eqj : j = P*ctx+p := by
    have z := Nat.mod_add_div j P
    change j%P+P*(j/P)=j at z
    change j=P*(j/P)+j%P
    omega
  have hb : ¬ 2+v.toNat < 2 := by omega
  change continuation s (node s ctx (heap d p)) (2+v.toNat) = _
  simp only [continuation,if_pos hnode,node_div s ctx _ hh,node_mod s ctx _ hh,if_neg hb]
  unfold nextAddressWrite
  rw [heap_depth d p hp]
  have vb : 2+v.toNat-2 = v.toNat := by omega
  rw [vb]
  by_cases inLevel : p+1 < P
  · have hL : heap d p + 1 < firstAtDepth (d+1) := by
      unfold heap firstAtDepth
      rw [Nat.pow_succ]
      change P-1+p+1 < P*2-1
      omega
    have jnext : j+1 = P*ctx+(p+1) := by rw [eqj,Nat.add_assoc]
    have div : (j+1)/P = ctx := by rw [jnext,Nat.mul_add_div PP,Nat.div_eq_of_lt inLevel,Nat.add_zero]
    have mod : (j+1)%P = p+1 := by rw [jnext,Nat.mul_add_mod,Nat.mod_eq_of_lt inLevel]
    have remain : j+1 < levelCount s d := by
      have l := Nat.mul_le_mul_right P (show ctx+1 ≤ contexts s by omega)
      rw [Nat.succ_mul] at l
      rw [jnext]
      change P*ctx+(p+1) < contexts s*P
      rw [Nat.mul_comm P ctx]
      omega
    rw [if_pos hL,if_pos remain]
    unfold replica
    change call (node s ctx (heap d p+1)) _ =
      call (node s ((j+1)/P) (heap d ((j+1)%P))) _
    rw [div,mod]
    unfold heap
    rw [Nat.add_assoc]
  · have pp : p+1=P := by omega
    have hL : ¬ heap d p + 1 < firstAtDepth (d+1) := by
      unfold heap firstAtDepth
      rw [Nat.pow_succ]
      change ¬ P-1+p+1 < P*2-1
      omega
    have jnext : j+1 = P*(ctx+1) := by
      rw [eqj,Nat.add_assoc,pp,Nat.mul_succ]
    have div : (j+1)/P = ctx+1 := by rw [jnext,Nat.mul_div_cancel_left _ PP]
    have mod : (j+1)%P = 0 := by rw [jnext,Nat.mul_mod_right]
    rw [if_neg hL]
    by_cases more : ctx+1 < contexts s
    · have remain : j+1 < levelCount s d := (Nat.div_lt_iff_lt_mul PP).mp (by rw [div]; exact more)
      rw [if_pos more,if_pos remain]
      unfold replica
      change call (node s (ctx+1) (firstAtDepth d)) _ =
          call (node s ((j+1)/P) (heap d ((j+1)%P))) _
      rw [div,mod]
      simp [firstAtDepth,heap]
    · have done : ¬ j+1 < levelCount s d := by
        intro remain
        have x := (Nat.div_lt_iff_lt_mul PP).mpr remain
        rw [div] at x
        exact more x
      rw [if_neg more,if_neg done]

#print axioms replica_bound
#print axioms replica_unique
#print axioms setter_wire
end MarbleCore.SerialRAMGenerator
