import RegisterFlagWord

set_option maxRecDepth 60000
set_option maxHeartbeats 0
namespace MarbleCore.RegisterFlagWord
open PriorArt Certificate Common RippleSeries RippleMeter TypedElaboration FlatImport ScopedHierarchy

theorem arith_entry_valid (n out : Nat) (outPos : 13 ≤ out) (m : Mode) (carry : Bool) :
    typedPosValid (364*n) out (entryWord n m carry) = true := by
  cases n with
  | zero =>
    cases m <;> cases carry <;>
      simp [entryWord,terminal,typedPosValid] <;> omega
  | succ n =>
    cases m <;> cases carry <;> simp [entryWord,shiftPos,RegisterFlagLogic.entry,arithOp,RegisterFlagLogic.entryMap,
      RegisterFlagLogic.opCode,RegisterFlagLogic.positionCode,typedPosValid] <;> omega

theorem typedPos_mono {n n' o : Nat} (h : n ≤ n') {p : Position}
    (ok : typedPosValid n o p = true) : typedPosValid n' o p = true := by
  cases p with
  | exit e => exact ok
  | inlet i p =>
    simp only [typedPosValid,Bool.and_eq_true,decide_eq_true_eq] at ok ⊢
    exact ⟨by omega,ok.2⟩

theorem connect_valid (n total e : Nat) (bound : n+1 ≤ total) :
    typedPosValid (364*(n+1)) (16+8*total) (connect n e) = true := by
  unfold connect
  split
  · simp [externalExit,typedPosValid]; omega
  · split
    · exact typedPos_mono (by omega)
        (arith_entry_valid n _ (by omega) .add (e == 9))
    · split
      · exact typedPos_mono (by omega)
          (arith_entry_valid n _ (by omega) .and false)
      · split
        · exact typedPos_mono (by omega)
            (arith_entry_valid n _ (by omega) .or false)
        · split
          · exact typedPos_mono (by omega)
              (arith_entry_valid n _ (by omega) .xor false)
          · split
            · exact typedPos_mono (by omega)
                (arith_entry_valid n _ (by omega) .sub (e == 14))
            · split
              · exact typedPos_mono (by omega)
                  (arith_entry_valid n _ (by omega) .cmp (e == 16))
              · split
                · exact typedPos_mono (by omega)
                    (arith_entry_valid n _ (by omega) .eq (e == 18))
                · split
                  · exact typedPos_mono (by omega)
                      (arith_entry_valid n _ (by omega) .shl (e == 20))
                  · split <;> simp [typedPosValid] <;> omega

theorem rightConnect_valid (n total e : Nat)
    (h : e < 16+8*total) :
    typedPosValid (364*(n+1)) (16+8*total) (rightConnect n e) = true := by
  unfold rightConnect
  split
  · simp [shiftPos,RegisterFlagLogic.entry,RegisterFlagLogic.opCode,RegisterFlagLogic.entryMap,
      RegisterFlagLogic.positionCode,typedPosValid] <;> omega
  · split
    · simp [shiftPos,RegisterFlagLogic.entry,RegisterFlagLogic.opCode,RegisterFlagLogic.entryMap,
        RegisterFlagLogic.positionCode,typedPosValid] <;> omega
    · simpa [typedPosValid] using h

theorem right_shifted_valid (n total : Nat) (p : Position)
    (h : typedPosValid (364*n) (16+8*total) p = true) :
    typedPosValid (364*(n+1)) (16+8*total) (shiftPos 0 (rightConnect n) p) = true := by
  cases p with
  | inlet i p => simpa [shiftPos] using typedPos_mono (by omega : 364*n ≤ 364*(n+1)) h
  | exit e => exact rightConnect_valid n total e (by simpa [typedPosValid] using h)

theorem shifted_valid (n total : Nat) (bound : n+1 ≤ total) (p : Position)
    (h : typedPosValid 364 24 p = true) :
    typedPosValid (364*(n+1)) (16+8*total) (shiftPos (364*n) (connect n) p) = true := by
  cases p with
  | inlet i p =>
    simp only [typedPosValid,Bool.and_eq_true,decide_eq_true_eq] at h
    simp only [shiftPos,typedPosValid,Bool.and_eq_true,decide_eq_true_eq]
    exact ⟨by omega,h.2⟩
  | exit e => exact connect_valid n total e bound

def siteOK (n o : Nat) (s : Site) : Bool :=
  decide (s.component = sl) && s.wires.length == 3 &&
    s.wires.all (typedPosValid n o)

theorem site_mono (n n' o : Nat) (s : Site) (le : n ≤ n')
    (h : siteOK n o s = true) : siteOK n' o s = true := by
  simp only [siteOK,Bool.and_eq_true,List.all_eq_true] at h ⊢
  exact ⟨h.1,fun p hp => typedPos_mono le (h.2 p hp)⟩

theorem low_sites_valid (n total : Nat) (bound : n+1 ≤ total) :
    (RegisterFlagLogic.circuit.sites.map (shifted (364*n) (connect n))).all
      (siteOK (364*(n+1)) (16+8*total)) = true := by
  apply List.all_eq_true.mpr
  intro s hs
  obtain ⟨v,hv,rfl⟩ := List.mem_map.mp hs
  have k := List.all_eq_true.mp RegisterFlagLogic.circuit_admissible _ hv
  simp only [Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq,List.all_eq_true,
    RegisterFlagLogic.circuit_size] at k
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
    change (wordAux total n).sites.all (siteOK (364*n) (16+8*total)) = true at h
    unfold validSL
    rw [wordAux_size,wordAux_exits]
    change (wordAux total (n+1)).sites.all (siteOK (364*(n+1)) (16+8*total)) = true
    rw [wordAux,BidirectionalSeries.attachBoth,attach,List.all_append,Bool.and_eq_true]
    rw [BidirectionalSeries.remap_size,wordAux_size]
    refine ⟨?_, low_sites_valid n total bound⟩
    change ((wordAux total n).sites.map (shifted 0 (rightConnect n))).all _ = true
    apply List.all_eq_true.mpr
    intro s hs
    obtain ⟨v,hv,rfl⟩ := List.mem_map.mp hs
    have k := List.all_eq_true.mp h _ hv
    simp only [siteOK,shifted,Bool.and_eq_true,List.length_map,List.all_eq_true] at k ⊢
    refine ⟨k.1,?_⟩
    intro p hp
    obtain ⟨q,hq,rfl⟩ := List.mem_map.mp hp
    exact right_shifted_valid n total q (k.2 q hq)

theorem word_valid (w : Nat) : validSL (wordCircuit w) = true :=
  wordAux_valid w w (by omega)

def wordInternal (w : Nat) (positive : 0 < w) :
    Blueprint (2*(wordCircuit w).sites.length) (wordCircuit w).exitCount :=
  importValid (wordCircuit w) (by change 0 < (wordAux w w).sites.length; rw [wordAux_size]; omega) (word_valid w)


theorem word_flatten (w : Nat) (positive : 0 < w) :
    flatten (wordInternal w positive) = wordCircuit w :=
  flatten_import _ _ _


/-- The only externally named inputs: fifteen complete word calls,
    and six register access operations per concrete digit. -/
def operationIndex (j : Fin 15) : Fin 21 :=
  ⟨if j.val < 2 then j.val+6 else if j.val < 4 then j.val+9
   else if j.val < 7 then j.val+4 else j.val+6,
    by split <;> (try split) <;> (try split) <;> have := j.isLt <;> omega⟩

def publicCursor (w : Nat) (p : Fin (15+6*w)) : Nat :=
  if h : p.val < 15 then
    (if p.val < 13 then 728*(w-1) else 0) + (RegisterFlagLogic.entryMap (operationIndex ⟨p.val,h⟩)).val
  else
    let k := (p.val-15)/6
    let op : Fin 21 := ⟨(p.val-15)%6,by omega⟩
    728*k+(RegisterFlagLogic.entryMap op).val

def publicMap (w : Nat) (positive : 0 < w) (p : Fin (15+6*w)) :
    Fin (2*(wordCircuit w).sites.length) :=
  ⟨publicCursor w p,by
    change publicCursor w p < 2*(wordAux w w).sites.length
    rw [wordAux_size]
    unfold publicCursor
    split
    · rename_i h
      have hh := (RegisterFlagLogic.entryMap (operationIndex ⟨p.val,h⟩)).isLt
      split <;> omega
    · have hp := p.isLt
      have q : (p.val-15)/6 < w := by omega
      have hh := (RegisterFlagLogic.entryMap ⟨(p.val-15)%6,by omega⟩).isLt
      dsimp only
      omega⟩

def wordBlueprint (w : Nat) (positive : 0 < w) :
    Blueprint (15+6*w) (wordCircuit w).exitCount :=
  .wrap (wordInternal w positive) (publicMap w positive) Sum.inr

theorem public_flatten (w : Nat) (positive : 0 < w) :
    flatten (wordBlueprint w positive) = wordCircuit w := by
  rw [wordBlueprint,RegisterCell.wrap_entry_only]
  exact word_flatten w positive

theorem public_enter (w : Nat) (positive : 0 < w) (p : Fin (15+6*w)) :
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

#print axioms public_flatten
#print axioms public_enter
#print axioms word_valid
#print axioms word_flatten
end MarbleCore.RegisterFlagWord
