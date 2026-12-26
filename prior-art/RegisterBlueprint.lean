import RegisterBank
namespace MarbleCore.RegisterBank
open PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy
  TypedElaboration FlatImport OneBarrelReceiptAdapter RegisterCell

/-- Re-encode one disjoint local cell as actual typed addresses within
a bank of total width w. -/
theorem shift_valid (w k : Nat) (hk : k < w) (p : Position)
    (h : typedPosValid 16 4 p = true) :
    typedPosValid (16*w) (4*w) (shiftPosition k p) = true := by
  cases p with
  | inlet s p =>
    simp only [typedPosValid,Bool.and_eq_true,decide_eq_true_eq] at h
    simp only [shiftPosition,typedPosValid,Bool.and_eq_true,decide_eq_true_eq]
    exact ⟨by omega,h.2⟩
  | exit p =>
    simp only [typedPosValid,decide_eq_true_eq] at h
    simp only [shiftPosition,typedPosValid,decide_eq_true_eq]
    omega

def siteOK (w : Nat) (s : Site) : Bool :=
  decide (s.component = sl) && s.wires.length == 3 &&
    s.wires.all (typedPosValid (16*w) (4*w))

theorem shifted_ok (w k : Nat) (hk : k < w) :
    (circuit.sites.map (shiftSite k)).all (siteOK w) = true := by
  apply List.all_eq_true.mpr
  intro s hs
  obtain ⟨v,hv,rfl⟩ := List.mem_map.mp hs
  have localValid := List.all_eq_true.mp circuit_admissible _ hv
  simp only [Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq, List.all_eq_true,
    circuit_size] at localValid
  simp only [siteOK,shiftSite,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq,
    List.length_map,List.all_eq_true]
  refine ⟨⟨localValid.1.1,localValid.1.2⟩,?_⟩
  intro p hp
  obtain ⟨q,hq,rfl⟩ := List.mem_map.mp hp
  exact shift_valid w k hk q (localValid.2 q hq)

theorem sitesAt_ok (w base n : Nat) (bound : base+n ≤ w) :
    (sitesAt base n).all (siteOK w) = true := by
  induction n generalizing base with
  | zero => rfl
  | succ n ih =>
    rw [sitesAt,List.all_append,Bool.and_eq_true]
    exact ⟨shifted_ok _ _ (by omega),ih (base+1) (by omega)⟩

theorem bank_admissible (w : Nat) : validSL (bankCircuit w) = true := by
  have h := sitesAt_ok w 0 w (by omega)
  unfold validSL
  rw [bank_count]
  exact h

/-- The register's public interface maps 3*k+op to the literal
primitive cursor in register cell k. -/
def bankEntryMap (w : Nat) (p : Fin (3*w)) :
    Fin (2*(bankCircuit w).sites.length) :=
  let localPort : Fin 3 := ⟨p.val%3,by omega⟩
  ⟨32*(p.val/3)+(entryMap localPort).val,by
    have hp := p.isLt
    have h := (entryMap localPort).isLt
    rw [bank_count]
    omega⟩

def bankInternal (w : Nat) (positive : 0 < w) :
    Blueprint (2*(bankCircuit w).sites.length) (bankCircuit w).exitCount :=
  importValid (bankCircuit w) (by rw [bank_count]; omega) (bank_admissible w)

def bankBlueprint (w : Nat) (positive : 0 < w) :
    Blueprint (3*w) (bankCircuit w).exitCount :=
  .wrap (bankInternal w positive) (bankEntryMap w) Sum.inr

theorem bank_flatten (w : Nat) (positive : 0 < w) :
    flatten (bankBlueprint w positive) = bankCircuit w := by
  rw [bankBlueprint,wrap_entry_only]
  exact flatten_import _ _ _

theorem bankBlueprint_count (w : Nat) (positive : 0 < w) :
    count (bankBlueprint w positive) = 16*w := by
  change count (bankInternal w positive) = _
  rw [bankInternal,importValid,imported_count,bank_count]

/-- The public address of every bit/op reaches the actual leaf cursor
from the proved single-cell interface, not a synthetic transition. -/
theorem bank_enter (pre post : List Bool) (op : Operation) :
    let w := pre.length+1+post.length
    let p : Fin (3*w) := ⟨3*pre.length+(opCode op).val,by have := (opCode op).isLt; omega⟩
    encodeEntry (enter (bankBlueprint w (by omega)) p) =
      shiftPosition pre.length (entry op) := by
  dsimp only
  let w := pre.length+1+post.length
  let p : Fin (3*w) := ⟨3*pre.length+(opCode op).val,by have := (opCode op).isLt; omega⟩
  have q := (balancedExpose (bankCircuit w).sites.length (by rw [bank_count]; omega)).input_eq
    (bankEntryMap w p)
  change Position.inlet
    (enter (balancedExpose (bankCircuit w).sites.length
      (by rw [bank_count]; omega)).blueprint (bankEntryMap w p)).1.val
    (enter (balancedExpose (bankCircuit w).sites.length
      (by rw [bank_count]; omega)).blueprint (bankEntryMap w p)).2.val = _
  rw [q.1,q.2]
  have codeLt := (opCode op).isLt
  have addrDiv : p.val/3 = pre.length := by change (3*pre.length+(opCode op).val)/3 = _; omega
  have addrMod : p.val%3 = (opCode op).val := by change (3*pre.length+(opCode op).val)%3 = _; omega
  have em : (bankEntryMap w p).val = 32*pre.length+(entryMap (opCode op)).val := by
    simp only [bankEntryMap,addrDiv,addrMod,Fin.eta]
  rw [em]
  cases op <;> simp [entry,positionCode,entryMap,opCode,shiftPosition] <;> omega

/-- Dual-face contract: the macro-spec statement is a theorem of the
actual typed register blueprint, not a substitute implementation. -/
theorem bank_blueprint_honesty (pre post : List Bool) (old : Bool) (op : Operation) :
    let w := pre.length+1+post.length
    let c := flatten (bankBlueprint w (by omega))
    let s := liftConfig pre post (beginState old op)
    let f := liftConfig pre post (finishState old op)
    FirstExit (advance c) (fun s => ready s = true) s f (visits old op) ∧
    f.state = readyStateBank (pre ++ newBit old op :: post) ∧
    ∃ es, replay c es s = some f ∧ es.length = visits old op ∧
      senseCount es = perKind old op ∧ lineCount es = perKind old op ∧
      (es.map (fun e => cost (e.inlet == 1))).sum = chargedContacts old op := by
  dsimp only
  rw [bank_flatten]
  exact bank_honesty pre post old op

/-- Whole-bank native refinement. Arbitrary matching helper stages are
retained; the amortized contact cost is independent of register width. -/
theorem bank_native_honesty (pre post : List Bool) (old : Bool) (op : Operation)
    {x : Native}
    (same : FullMatches (flatten (bankBlueprint (pre.length+1+post.length) (by omega)))
      (liftConfig pre post (beginState old op)) x)
    (schedule : Nat → Schedule) :
    let w := pre.length+1+post.length
    let c := flatten (bankBlueprint w (by omega))
    let f := liftConfig pre post (finishState old op)
    ∃ es y contact, Metered c es schedule x y contact ∧
      es.length = visits old op ∧ FullMatches c f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) schedule es.length x = some y ∧
      ((List.range c.sites.length).map contact).sum +
        ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =
      chargedContacts old op +
        ((List.range c.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  obtain ⟨_,_,es,rr,len,_,_,charged⟩ := bank_blueprint_honesty pre post old op
  obtain ⟨y,cnt,hist,m⟩ := replay_metered
    (flatten_shared (bankBlueprint (pre.length+1+post.length) (by omega))) rr same.1 schedule
  have hlen := (replay_length rr).trans same.2
  have total := sum_balance hist
    (List.range (flatten (bankBlueprint (pre.length+1+post.length) (by omega))).sites.length)
  rw [actual_budget rr,charged] at total
  exact ⟨es,y,cnt,hist,len,⟨m,hlen⟩,metered_run hist,total⟩

#print axioms bank_admissible
#print axioms bank_flatten
#print axioms bank_enter
#print axioms bankBlueprint_count
#print axioms bank_blueprint_honesty
#print axioms bank_native_honesty
end MarbleCore.RegisterBank
