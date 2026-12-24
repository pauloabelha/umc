import RegisterALUWordAccess

namespace MarbleCore.RegisterALUWord
open PriorArt Certificate Common RippleSeries RippleMeter TypedElaboration FlatImport ScopedHierarchy

theorem add_entry_valid (n out : Nat) (outPos : 2 ≤ out) (carry : Bool) :
    typedPosValid (108*n) out (entryAdd n carry) = true := by
  cases n with
  | zero =>
    simp only [entryAdd,typedPosValid,decide_eq_true_eq]
    have hb := Bool.toNat_lt carry
    omega
  | succ n =>
    cases carry <;> simp [entryAdd,shiftPos,RegisterALU.entry,addOp,RegisterALU.entryMap,
      RegisterALU.opCode,RegisterALU.positionCode,typedPosValid] <;> omega

theorem typedPos_mono {n n' o : Nat} (h : n ≤ n') {p : Position}
    (ok : typedPosValid n o p = true) : typedPosValid n' o p = true := by
  cases p with
  | exit e => exact ok
  | inlet i p =>
    simp only [typedPosValid,Bool.and_eq_true,decide_eq_true_eq] at ok ⊢
    exact ⟨by omega,ok.2⟩

theorem connect_valid (n total e : Nat) (bound : n+1 ≤ total) (he : e < 11) :
    typedPosValid (108*(n+1)) (3+8*total) (connect n e) = true := by
  unfold connect
  split
  · simp [externalExit,typedPosValid]; omega
  · split
    · exact typedPos_mono (by omega)
        (add_entry_valid n (3+8*total) (by omega) (e == 9))
    · simp [typedPosValid] <;> omega

theorem shifted_valid (n total : Nat) (bound : n+1 ≤ total) (p : Position)
    (h : typedPosValid 108 11 p = true) :
    typedPosValid (108*(n+1)) (3+8*total) (shiftPos (108*n) (connect n) p) = true := by
  cases p with
  | inlet i p =>
    simp only [typedPosValid,Bool.and_eq_true,decide_eq_true_eq] at h
    simp only [shiftPos,typedPosValid,Bool.and_eq_true,decide_eq_true_eq]
    exact ⟨by omega,h.2⟩
  | exit e =>
    simp only [typedPosValid,decide_eq_true_eq] at h
    exact connect_valid n total e bound h

def siteOK (n o : Nat) (s : Site) : Bool :=
  decide (s.component = sl) && s.wires.length == 3 &&
    s.wires.all (typedPosValid n o)

theorem site_mono (n n' o : Nat) (s : Site) (le : n ≤ n')
    (h : siteOK n o s = true) : siteOK n' o s = true := by
  simp only [siteOK,Bool.and_eq_true,List.all_eq_true] at h ⊢
  exact ⟨h.1,fun p hp => typedPos_mono le (h.2 p hp)⟩

theorem low_sites_valid (n total : Nat) (bound : n+1 ≤ total) :
    (RegisterALU.circuit.sites.map (shifted (108*n) (connect n))).all
      (siteOK (108*(n+1)) (3+8*total)) = true := by
  apply List.all_eq_true.mpr
  intro s hs
  obtain ⟨v,hv,rfl⟩ := List.mem_map.mp hs
  have k := List.all_eq_true.mp RegisterALU.circuit_admissible _ hv
  simp only [Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq,List.all_eq_true,
    RegisterALU.circuit_size] at k
  simp only [siteOK,shifted,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq,List.length_map,List.all_eq_true]
  refine ⟨k.1,?_⟩
  intro p hp
  obtain ⟨q,hq,rfl⟩ := List.mem_map.mp hp
  exact shifted_valid n total bound q (k.2 q hq)

theorem wordAux_valid (total n : Nat) (bound : n ≤ total) :
    validSL (wordAux total n) = true := by
  induction n with
  | zero => rfl
  | succ n ih =>
    have h := ih (by omega)
    unfold validSL at h
    rw [wordAux_size,wordAux_exits] at h
    change (wordAux total n).sites.all (siteOK (108*n) (3+8*total)) = true at h
    change _ = true
    unfold validSL
    rw [wordAux_size,wordAux_exits]
    change (wordAux total (n+1)).sites.all (siteOK (108*(n+1)) (3+8*total)) = true
    rw [wordAux,attach,List.all_append,Bool.and_eq_true]
    rw [wordAux_size]
    refine ⟨List.all_eq_true.mpr ?_, low_sites_valid n total bound⟩
    intro s hs
    exact site_mono _ _ _ _ (by omega) (List.all_eq_true.mp h _ hs)

theorem word_valid (w : Nat) : validSL (wordCircuit w) = true :=
  wordAux_valid w w (by omega)

def wordInternal (w : Nat) (positive : 0 < w) :
    Blueprint (2*(wordCircuit w).sites.length) (wordCircuit w).exitCount :=
  importValid (wordCircuit w) (by change 0 < (wordAux w w).sites.length; rw [wordAux_size]; omega) (word_valid w)

/-- Public ADD0/ADD1 first; then six R/W operations per physical bit
in high-to-low order. The entry arithmetic computes a constant
construction-time port address, not a transition while running. -/
def publicCursor (w : Nat) (p : Fin (2+6*w)) : Nat :=
  if p.val < 2 then 216*(w-1)+(if p.val = 0 then 81 else 93)
  else
    let k := (p.val-2)/6
    let op : Fin 8 := ⟨(p.val-2)%6,by omega⟩
    216*k+(RegisterALU.entryMap op).val

def publicMap (w : Nat) (positive : 0 < w) (p : Fin (2+6*w)) :
    Fin (2*(wordCircuit w).sites.length) :=
  ⟨publicCursor w p,by
    change publicCursor w p < 2*(wordAux w w).sites.length
    rw [wordAux_size]
    unfold publicCursor
    split
    · split <;> omega
    · have hp := p.isLt
      have q : (p.val-2)/6 < w := by omega
      have hh := (RegisterALU.entryMap ⟨(p.val-2)%6,by omega⟩).isLt
      dsimp only
      omega⟩

def wordBlueprint (w : Nat) (positive : 0 < w) :
    Blueprint (2+6*w) (wordCircuit w).exitCount :=
  .wrap (wordInternal w positive) (publicMap w positive) Sum.inr

theorem word_flatten (w : Nat) (positive : 0 < w) :
    flatten (wordBlueprint w positive) = wordCircuit w := by
  rw [wordBlueprint,RegisterCell.wrap_entry_only]
  exact flatten_import _ _ _

theorem word_count (w : Nat) (positive : 0 < w) :
    count (wordBlueprint w positive) = 108*w := by
  change count (wordInternal w positive) = _
  rw [wordInternal,importValid,imported_count]
  exact wordAux_size w w

theorem public_enter (w : Nat) (positive : 0 < w) (p : Fin (2+6*w)) :
    encodeEntry (enter (wordBlueprint w positive) p) =
      .inlet (publicCursor w p / 2) (publicCursor w p % 2) := by
  have eq := (balancedExpose (wordCircuit w).sites.length
    (by change 0 < (wordAux w w).sites.length; rw [wordAux_size]; omega)).input_eq (publicMap w positive p)
  change Position.inlet (enter (balancedExpose (wordCircuit w).sites.length
      (by change 0 < (wordAux w w).sites.length; rw [wordAux_size]; omega)).blueprint
      (publicMap w positive p)).1.val
    (enter (balancedExpose (wordCircuit w).sites.length
      (by change 0 < (wordAux w w).sites.length; rw [wordAux_size]; omega)).blueprint
      (publicMap w positive p)).2.val = _
  rw [eq.1,eq.2]
  rfl

/-- The first two public ports physically reach the ADD carry-in rails. -/
theorem public_add (n : Nat) (c : Bool) :
    encodeEntry (enter (wordBlueprint (n+1) (by omega))
      ⟨c.toNat,by have := Bool.toNat_lt c; omega⟩) = entryAdd (n+1) c := by
  rw [public_enter]
  have e0 : RegisterALU.entry .add0 = .inlet 40 1 := by decide
  have e1 : RegisterALU.entry .add1 = .inlet 46 1 := by decide
  cases c <;> simp [publicCursor,entryAdd,shiftPos,addOp,e0,e1] <;> omega

/-- Every named per-bit external R/W port physically reaches that
same bit's corresponding operation entry. -/
theorem public_access (w k : Nat) (hk : k < w) (op : Cell)
    (externalOp : (RegisterALU.opCode op).val < 6) :
    encodeEntry (enter (wordBlueprint w (by omega))
      ⟨2+6*k+(RegisterALU.opCode op).val,by omega⟩) = externalEntry k op := by
  rw [public_enter]
  have hdiv : (2+6*k+(RegisterALU.opCode op).val-2)/6 = k := by omega
  have hmod : (2+6*k+(RegisterALU.opCode op).val-2)%6 = (RegisterALU.opCode op).val := by omega
  simp only [publicCursor,show ¬ 2+6*k+(RegisterALU.opCode op).val < 2 by omega,if_false,hdiv,hmod,Fin.eta]
  cases op <;>
    simp [externalEntry,shiftPos,RegisterALU.entry,RegisterALU.entryMap,RegisterALU.opCode,RegisterALU.positionCode] at externalOp ⊢ <;>
    omega

#print axioms wordAux_valid
#print axioms word_flatten
#print axioms word_count
#print axioms public_enter
#print axioms public_add
#print axioms public_access
end MarbleCore.RegisterALUWord
