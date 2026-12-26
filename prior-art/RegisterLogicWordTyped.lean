import RegisterLogicWordAccess

namespace MarbleCore.RegisterLogicWord
open PriorArt Certificate Common RippleSeries RippleMeter TypedElaboration FlatImport ScopedHierarchy

theorem arith_entry_valid (n out : Nat) (outPos : 4 ≤ out) (m : Mode) (carry : Bool) :
    typedPosValid (208*n) out (entryArith n m carry) = true := by
  cases n with
  | zero =>
    cases m <;> cases carry <;>
      simp [entryArith,terminal,typedPosValid] <;> omega
  | succ n =>
    cases m <;> cases carry <;> simp [entryArith,shiftPos,RegisterLogic.entry,arithOp,RegisterLogic.entryMap,
      RegisterLogic.opCode,RegisterLogic.positionCode,typedPosValid] <;> omega

theorem typedPos_mono {n n' o : Nat} (h : n ≤ n') {p : Position}
    (ok : typedPosValid n o p = true) : typedPosValid n' o p = true := by
  cases p with
  | exit e => exact ok
  | inlet i p =>
    simp only [typedPosValid,Bool.and_eq_true,decide_eq_true_eq] at ok ⊢
    exact ⟨by omega,ok.2⟩

theorem connect_valid (n total e : Nat) (bound : n+1 ≤ total) : 
    typedPosValid (208*(n+1)) (5+9*total) (connect n e) = true := by
  unfold connect
  split
  · simp [externalExit,typedPosValid]; omega
  · split
    · exact typedPos_mono (by omega)
        (arith_entry_valid n (5+9*total) (by omega) .add (e == 9))
    · split
      · simp [externalExit,typedPosValid]; omega
      · split
        · exact typedPos_mono (by omega)
            (arith_entry_valid n (5+9*total) (by omega) .sub (e == 12))
        · simp [typedPosValid]; omega

theorem shifted_valid (n total : Nat) (bound : n+1 ≤ total) (p : Position)
    (h : typedPosValid 208 14 p = true) :
    typedPosValid (208*(n+1)) (5+9*total) (shiftPos (208*n) (connect n) p) = true := by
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
    (RegisterLogic.circuit.sites.map (shifted (208*n) (connect n))).all
      (siteOK (208*(n+1)) (5+9*total)) = true := by
  apply List.all_eq_true.mpr
  intro s hs
  obtain ⟨v,hv,rfl⟩ := List.mem_map.mp hs
  have k := List.all_eq_true.mp RegisterLogic.circuit_admissible _ hv
  simp only [Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq,List.all_eq_true,
    RegisterLogic.circuit_size] at k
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
    change (wordAux total n).sites.all (siteOK (208*n) (5+9*total)) = true at h
    change _ = true
    unfold validSL
    rw [wordAux_size,wordAux_exits]
    change (wordAux total (n+1)).sites.all (siteOK (208*(n+1)) (5+9*total)) = true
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

/-- Public arithmetic entries ADD0/1, SUB0/1, followed by nine named
bit operations per physical digit, high to low. No arithmetic-mode
decision is made during a traversal. -/
inductive Access where
  | ar | aw0 | aw1 | br | bw0 | bw1 | and | or | xor
  deriving DecidableEq, Repr

def accessCode : Access → Fin 9
  | .ar => 0
  | .aw0 => 1
  | .aw1 => 2
  | .br => 3
  | .bw0 => 4
  | .bw1 => 5
  | .and => 6
  | .or => 7
  | .xor => 8

def accessOp : Access → Cell
  | .ar => .ar
  | .aw0 => .aw0
  | .aw1 => .aw1
  | .br => .br
  | .bw0 => .bw0
  | .bw1 => .bw1
  | .and => .and
  | .or => .or
  | .xor => .xor

def externalOpIndex (j : Fin 9) : Fin 13 :=
  ⟨if j.val < 6 then j.val else j.val+2, by split <;> have := j.isLt <;> omega⟩

def arithmeticIndex (j : Fin 4) : Fin 13 :=
  ⟨if j.val < 2 then j.val+6 else j.val+9, by split <;> have := j.isLt <;> omega⟩

def publicCursor (w : Nat) (p : Fin (4+9*w)) : Nat :=
  if h : p.val < 4 then 416*(w-1)+(RegisterLogic.entryMap (arithmeticIndex ⟨p.val,h⟩)).val
  else
    let k := (p.val-4)/9
    let op := externalOpIndex ⟨(p.val-4)%9,by omega⟩
    416*k+(RegisterLogic.entryMap op).val

def publicMap (w : Nat) (positive : 0 < w) (p : Fin (4+9*w)) :
    Fin (2*(wordCircuit w).sites.length) :=
  ⟨publicCursor w p,by
    change publicCursor w p < 2*(wordAux w w).sites.length
    rw [wordAux_size]
    unfold publicCursor
    split
    · rename_i h
      have hh := (RegisterLogic.entryMap (arithmeticIndex ⟨p.val,h⟩)).isLt
      omega
    · have hp := p.isLt
      have q : (p.val-4)/9 < w := by omega
      have hh := (RegisterLogic.entryMap (externalOpIndex ⟨(p.val-4)%9,by omega⟩)).isLt
      dsimp only
      omega⟩

def wordBlueprint (w : Nat) (positive : 0 < w) :
    Blueprint (4+9*w) (wordCircuit w).exitCount :=
  .wrap (wordInternal w positive) (publicMap w positive) Sum.inr

theorem word_flatten (w : Nat) (positive : 0 < w) :
    flatten (wordBlueprint w positive) = wordCircuit w := by
  rw [wordBlueprint,RegisterCell.wrap_entry_only]
  exact flatten_import _ _ _

theorem word_count (w : Nat) (positive : 0 < w) :
    count (wordBlueprint w positive) = 208*w := by
  change count (wordInternal w positive) = _
  rw [wordInternal,importValid,imported_count]
  exact wordAux_size w w

theorem public_enter (w : Nat) (positive : 0 < w) (p : Fin (4+9*w)) :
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

theorem terminal_bound (m : Mode) (c : Bool) : terminal m c < 4 := by
  cases m <;> cases c <;> decide

def publicArith (w : Nat) (m : Mode) (c : Bool) : Fin (4+9*w) :=
  ⟨terminal m c,by have := terminal_bound m c; omega⟩

theorem offset_decode (k : Nat) (p : Fin 416) :
    Position.inlet ((416*k+p.val)/2) ((416*k+p.val)%2) =
      shiftPos (208*k) Position.exit (RegisterLogic.positionCode p.val) := by
  have h := p.isLt
  simp [RegisterLogic.positionCode,h,shiftPos]
  omega

theorem arithmetic_index_exact (m : Mode) (c : Bool) :
    arithmeticIndex ⟨terminal m c,terminal_bound m c⟩ = RegisterLogic.opCode (arithOp m c) := by
  cases m <;> cases c <;> decide

theorem public_arith (n : Nat) (m : Mode) (c : Bool) :
    encodeEntry (enter (wordBlueprint (n+1) (by omega)) (publicArith (n+1) m c)) = entryArith (n+1) m c := by
  rw [public_enter]
  have h : publicCursor (n+1) (publicArith (n+1) m c) =
      416*n+(RegisterLogic.entryMap (RegisterLogic.opCode (arithOp m c))).val := by
    simp only [publicCursor,publicArith,dif_pos (terminal_bound m c),Nat.add_sub_cancel,arithmetic_index_exact]
  rw [h]
  exact offset_decode n (RegisterLogic.entryMap (RegisterLogic.opCode (arithOp m c)))

def publicAccess (w k : Nat) (hk : k < w) (a : Access) : Fin (4+9*w) :=
  ⟨4+9*k+(accessCode a).val,by have := (accessCode a).isLt; omega⟩

theorem external_index_exact (a : Access) :
    externalOpIndex (accessCode a) = RegisterLogic.opCode (accessOp a) := by
  cases a <;> decide

theorem public_access (w k : Nat) (hk : k < w) (a : Access) :
    encodeEntry (enter (wordBlueprint w (by omega)) (publicAccess w k hk a)) =
      externalEntry k (accessOp a) := by
  rw [public_enter]
  have hp := (accessCode a).isLt
  have hdiv : (4+9*k+(accessCode a).val-4)/9 = k := by omega
  have hmod : (4+9*k+(accessCode a).val-4)%9 = (accessCode a).val := by omega
  have h : publicCursor w (publicAccess w k hk a) =
      416*k+(RegisterLogic.entryMap (RegisterLogic.opCode (accessOp a))).val := by
    simp only [publicCursor,publicAccess,hdiv,hmod,Fin.eta,external_index_exact]
    rw [dif_neg (by omega : ¬ 4+9*k+(accessCode a).val < 4)]
  rw [h]
  exact offset_decode k (RegisterLogic.entryMap (RegisterLogic.opCode (accessOp a)))

#print axioms wordAux_valid
#print axioms word_flatten
#print axioms word_count
#print axioms public_enter
#print axioms public_arith
#print axioms public_access
end MarbleCore.RegisterLogicWord
