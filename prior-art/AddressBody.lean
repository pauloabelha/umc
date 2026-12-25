import StoreWordBody
import SerialAddressSet

namespace MarbleCore.AddressBody
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions RAMDecoderBody RAMBodyBlocks
open SerialRAMGenerator

/-- Literal RAM cell write at a checked actual region. Updates one
RegisterCell, no host assignment; all other CPU state remains untouched. -/
theorem write_cell {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) {bits : List Bool} {g : Config}
    (size : bits.length=allCells shape) (ready : RamReady l bits g)
    (r : Nat) (hr : r<488) (v : Bool)
    (entry : g.pos=actualPos l q (SerialRAMGenerator.call r (writeValue v.toNat))) :
    let half:=RegisterCell.perKind bits[r]! (writeValue v.toNat)
    ∃ y, meter (decode d) (half+half) g=some ⟨y,half,half⟩ ∧
      y.pos=actualPos l q (continuation shape r (2+v.toNat)) ∧
      RamReady l (bits.set r v) y ∧
      (∀ k, k<l.ramBase+16*r ∨ l.ramBase+16*r+16≤k → y.state[k]?=g.state[k]?) ∧
      RegionEmbedding.Visits (decode d) g (half+half) SafeSite := by
  rw [call_position l q r hr (writeValue v.toNat)] at entry
  obtain ⟨y,ef⟩ := ram_cell all r hr bits[r]! (writeValue v.toNat) g entry (ready r hr)
  have ex : RegisterCell.exitPort bits[r]! (writeValue v.toNat)=2+v.toNat := by cases v <;> rfl
  have nv : RegisterCell.newBit bits[r]! (writeValue v.toNat)=v := by cases v <;> rfl
  refine ⟨y,ef.metered,?_,?_,ef.frame,RegionEmbedding.visits_mono ef.visits (fun k hk => ram_area (area_sound all) r k hr hk)⟩
  · rw [←ex]
    exact ef.position
  · intro k hk
    by_cases eq : k=r
    · subst k
      have len : r<bits.length := by rw [size]; change r<496; omega
      have a : (bits.set r v)[r]! = v := by rw [List.getElem!_eq_getElem?_getD,List.getElem?_set_self len]; rfl
      rw [a,←nv]
      exact ef.readySlice
    · have z : (bits.set r v)[k]! = bits[k]! := by
        rw [List.getElem!_eq_getElem?_getD,List.getElem!_eq_getElem?_getD,List.getElem?_set_ne (Ne.symm eq)]
      rw [z]
      have disj : l.ramBase+16*k+16≤l.ramBase+16*r ∨ l.ramBase+16*r+16≤l.ramBase+16*k := by omega
      exact (preserves_disjoint ef (l.ramBase+16*k) 16 disj).trans (ready k hk)

/-- Structurally verified address-write chain on the actual CPU graph:
write all level replicas in order, preserving all other bits and
return to actual SET completion rail. Exact count is number of actual
replicas multiplied by the proved local W0/W1 cost. -/
theorem setter_walk_cpu {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) (level j n : Nat) (old v : Bool)
    {bits : List Bool} {g : Config}
    (hd : level<shape.k) (length : j+n=levelCount shape level) (positive : n>0)
    (size : bits.length=allCells shape) (ready : RamReady l bits g)
    (oldBits : ∀ i, j≤i → i<levelCount shape level → bits[replica shape level i]?=some old)
    (entry : g.pos=actualPos l q (SerialRAMGenerator.call (replica shape level j) (writeValue v.toNat))) :
    let half:=n*RegisterCell.perKind old (writeValue v.toNat)
    ∃ y, meter (decode d) (half+half) g=some ⟨y,half,half⟩ ∧
      y.pos=actualPos l q (.exit (2+2*level+v.toNat)) ∧
      RamReady l (setterSpec shape level v n j bits) y ∧
      (∀ k, k<l.ramBase ∨ l.ramBase+5760≤k → y.state[k]?=g.state[k]?) ∧
      RegionEmbedding.Visits (decode d) g (half+half) SafeSite := by
  induction n generalizing j bits g with
  | zero => omega
  | succ n ih =>
    have hj : j<levelCount shape level := by omega
    let r:=replica shape level j
    have rb0 := replica_bound shape level j hd hj
    have rb : r<488 := by change r<360 at rb0; omega
    obtain ⟨x,m1,p1,r1,fr,visit1⟩ := write_cell all size ready r rb v entry
    have rbVal : bits[r]! = old := by
      have lookup := oldBits j (by omega) hj
      change bits[r]?=some old at lookup
      rw [List.getElem!_eq_getElem?_getD,lookup]
      rfl
    rw [rbVal] at m1 visit1
    rw [setter_wire shape level j v hd hj] at p1
    have outside (k : Nat) (h : k<l.ramBase ∨ l.ramBase+5760≤k) :
        x.state[k]?=g.state[k]? := by
      apply fr
      change r<360 at rb0
      omega
    cases n with
    | zero =>
      rw [if_neg (show ¬ j+1<levelCount shape level by omega)] at p1
      exact ⟨x,by simpa using m1,p1,r1,outside,by simpa using visit1⟩
    | succ n =>
      rw [if_pos (show j+1<levelCount shape level by omega)] at p1
      have rest : ∀ i, j+1≤i → i<levelCount shape level → (bits.set r v)[replica shape level i]?=some old := by
        intro i lo hi
        have ne : r≠replica shape level i := by
          intro eq
          have z:=replica_unique shape level j i hd hj hi eq
          omega
        rw [List.getElem?_set_ne ne]
        exact oldBits i (by omega) hi
      obtain ⟨y,m2,p2,r2,fr2,visit2⟩ := ih (j+1) (by omega) (by omega) (by simp [size]) r1 rest p1
      have z:=meter_append _ _ _ _ _ _ m1 m2
      refine ⟨y,?_,p2,r2,?_,?_⟩
      · simp only [Nat.succ_mul] at z ⊢
        let h := RegisterCell.perKind old (writeValue v.toNat)
        change meter (decode d) (h+h+(n*h+h+(n*h+h))) g = some ⟨y,h+(n*h+h),h+(n*h+h)⟩ at z
        change meter (decode d) (n*h+h+h+(n*h+h+h)) g=some ⟨y,n*h+h+h,n*h+h+h⟩
        have eq : h+h+(n*h+h+(n*h+h))=n*h+h+h+(n*h+h+h) := by omega
        rw [eq] at z
        simpa [Nat.add_assoc,Nat.add_comm,Nat.add_left_comm] using z
      · intro k h
        exact (fr2 k h).trans (outside k h)
      · have vv:=RegionEmbedding.visits_append m1 visit1 visit2
        simp only [Nat.succ_mul] at vv ⊢
        let h := RegisterCell.perKind old (writeValue v.toNat)
        change RegionEmbedding.Visits (decode d) g (h+h+(n*h+h+(n*h+h))) SafeSite at vv
        change RegionEmbedding.Visits (decode d) g (n*h+h+h+(n*h+h+h)) SafeSite
        have eq : h+h+(n*h+h+(n*h+h))=n*h+h+h+(n*h+h+h) := by omega
        rwa [eq] at vv

theorem set_address_cpu {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) {a level : Nat} (v : Bool) {bits : List Bool} {g : Config}
    (hd : level<shape.k) (addr : AddressReady shape a bits) (ready : RamReady l bits g)
    (entry : g.pos=actualPos l q (setAddressBitEntry shape level v.toNat)) :
    let old:=bitAt a (shape.k-1-level)
    let half:=levelCount shape level*RegisterCell.perKind old (writeValue v.toNat)
    ∃ y, meter (decode d) (half+half) g=some ⟨y,half,half⟩ ∧
      y.pos=actualPos l q (.exit (2+2*level+v.toNat)) ∧
      RamReady l (setterSpec shape level v (levelCount shape level) 0 bits) y ∧
      AddressReady shape (setAddress shape a level v) (setterSpec shape level v (levelCount shape level) 0 bits) ∧
      (∀ k, k<l.ramBase ∨ l.ramBase+5760≤k → y.state[k]?=g.state[k]?) ∧
      RegionEmbedding.Visits (decode d) g (half+half) SafeSite := by
  have pos : 0<levelCount shape level := by unfold levelCount; exact Nat.mul_pos (by decide) (Nat.pow_pos (by decide))
  have ent : g.pos=actualPos l q (SerialRAMGenerator.call (replica shape level 0) (writeValue v.toNat)) := by
    rw [replica_first]
    exact entry
  obtain ⟨y,m,p,r,f,visits⟩ := setter_walk_cpu all level 0 (levelCount shape level) _ v (by exact hd)
    (by simp) pos addr.1 ready (fun j _ hj => replica_value addr level j hd hj) ent
  exact ⟨y,m,p,r,address_ready_after _ _ _ _ _ addr hd,f,visits⟩

#print axioms write_cell
#print axioms setter_walk_cpu
#print axioms set_address_cpu
end MarbleCore.AddressBody
