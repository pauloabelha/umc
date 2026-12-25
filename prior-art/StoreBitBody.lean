import LoadBitBody

namespace MarbleCore.StoreBitBody
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions RAMDecoderBody RAMBodyBlocks CallerBody
open SerialRAMGenerator

def links (l : Layout) (q : Projection) (groups : Array Group) (i : Nat) (b : Bool) : Prop :=
  let m:=BReadCall.group groups i
  0<m.callers.size ∧
  actualPos l q (SerialRAMGenerator.call (ext shape i) .read) =
    CheckedRegion.shifted (twoBase m 0) (twoOut m 0) (ReadMarker.callerEntry 0) ∧
  rawPosition m.callers[0]!.next[b.toNat]! = actualPos l q (decoderEntry shape (shape.w+2*i+b.toNat))

instance (l : Layout) (q : Projection) (groups : Array Group) (i : Nat) (b : Bool) :
    Decidable (links l q groups i b) := by unfold links; infer_instance

def linkCheck (l : Layout) (q : Projection) (groups : Array Group) : Bool :=
  (List.range 8).all (fun i => [false,true].all (fun b => decide (links l q groups i b)))

theorem link_sound {l : Layout} {q : Projection} {groups : Array Group}
    (h : linkCheck l q groups=true) (i : Nat) (hi : i<8) (b : Bool) :
    links l q groups i b := by
  unfold linkCheck at h
  exact of_decide_eq_true (List.all_eq_true.mp (List.all_eq_true.mp h i (List.mem_range.mpr hi)) b (by cases b <;> simp))

theorem point_of_same_slice {x y : List Nat} {base width k : Nat}
    (same : (y.drop base).take width=(x.drop base).take width)
    (lo : base≤k) (hi : k<base+width) : y[k]?=x[k]? := by
  let j:=k-base
  have jl : j<width := by unfold j; omega
  have je : base+j=k := by unfold j; omega
  have z := congrArg (fun s : List Nat => s[j]?) same
  simpa [jl,List.getElem?_drop,je] using z

/-- An actual shared B READ restores both caller banks and whole ALU
digit, while preserving outside frame: global state exactly unchanged. -/
theorem restored {g y : Config} {m : Group} {i : Nat} {a b : Bool}
    (m0 : (g.state.drop (twoBase m 0)).take (BReadCall.width m)=ReadMarker.store m.callers.size none)
    (m1 : (g.state.drop (twoBase m 1)).take (BReadCall.width m)=ReadMarker.store m.callers.size none)
    (dig : (g.state.drop (BWriteCall.digitBase i)).take 364=RegisterFlagLogic.pairReady a b)
    (m0' : (y.state.drop (twoBase m 0)).take (BReadCall.width m)=ReadMarker.store m.callers.size none)
    (m1' : (y.state.drop (twoBase m 1)).take (BReadCall.width m)=ReadMarker.store m.callers.size none)
    (dig' : (y.state.drop (BWriteCall.digitBase i)).take 364=RegisterFlagLogic.pairReady a b)
    (frame : ∀ k, (k<twoBase m 0 ∨ twoBase m 0+BReadCall.width m≤k) ∧
      (k<twoBase m 1 ∨ twoBase m 1+BReadCall.width m≤k) ∧
      (k<BWriteCall.digitBase i ∨ BWriteCall.digitBase i+364≤k) → y.state[k]?=g.state[k]?) :
    y.state=g.state := by
  apply List.ext_getElem?
  intro k
  by_cases h0 : twoBase m 0≤k ∧ k<twoBase m 0+BReadCall.width m
  · exact point_of_same_slice (m0'.trans m0.symm) h0.1 h0.2
  by_cases h1 : twoBase m 1≤k ∧ k<twoBase m 1+BReadCall.width m
  · exact point_of_same_slice (m1'.trans m1.symm) h1.1 h1.2
  by_cases hd : BWriteCall.digitBase i≤k ∧ k<BWriteCall.digitBase i+364
  · exact point_of_same_slice (dig'.trans dig.symm) hd.1 hd.2
  exact frame k ⟨by omega,by omega,by omega⟩

/-- One literal STORE digit: actual shared B read preserves global state;
its old bit selects one of the two actual address decoder contexts; the
selected memory cell alone is written by real W0/W1, with exact frame. -/
theorem store_bit {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) (rl : BReadCall.linkCheck d groups=true)
    (ll : linkCheck l q groups=true)
    {a i : Nat} {bits : List Bool} {g : Config}
    (addr : AddressReady shape a bits) (ready : RamReady l bits g)
    (ha : a<16) (hi : i<8) (u b : Bool)
    (entry : g.pos=actualPos l q (SerialRAMGenerator.call (ext shape i) .read))
    (digit : (g.state.drop (BWriteCall.digitBase i)).take 364=RegisterFlagLogic.pairReady u b)
    (m0 : (g.state.drop (twoBase (BReadCall.group groups i) 0)).take (BReadCall.width (BReadCall.group groups i))=
      ReadMarker.store (BReadCall.group groups i).callers.size none)
    (m1 : (g.state.drop (twoBase (BReadCall.group groups i) 1)).take (BReadCall.width (BReadCall.group groups i))=
      ReadMarker.store (BReadCall.group groups i).callers.size none) :
    let r:=mem shape a i
    let m:=BReadCall.group groups i
    let half:=BReadCall.costHalf m 0+24+RegisterCell.perKind bits[r]! (writeValue b.toNat)
    ∃ y, meter (decode d) (half+half) g=some ⟨y,half,half⟩ ∧
      y.pos=actualPos l q (storeAfter shape i) ∧
      RamReady l (bits.set r b) y ∧
      (∀ k, k<l.ramBase+16*r ∨ l.ramBase+16*r+16≤k → y.state[k]?=g.state[k]?) ∧
      RegionEmbedding.Visits (decode d) g (half+half) SafeSite := by
  let r:=mem shape a i
  let m:=BReadCall.group groups i
  obtain ⟨j,en,ex⟩ := link_sound ll i hi b
  obtain ⟨x1,meter1,pos,m0',m1',digit',fr,visRead⟩ :=
    BReadCall.read_call all rl i hi 0 u b g j (entry.trans en) m0 m1 digit
  have state1 := restored m0 m1 digit m0' m1' digit' fr
  have ready1 : RamReady l bits x1 := by unfold RamReady; rw [state1]; exact ready
  have hac : a<words shape := ha
  have hic : i<shape.w := hi
  have hb : b.toNat<2 := by cases b <;> decide
  have hc : shape.w+2*i+b.toNat<contexts shape := by change 8+2*i+b.toNat<24; omega
  obtain ⟨x2,meter2,pos2,state2,visDec⟩ := decoder_general_cpu all addr ready1 hac hc (pos.trans ex)
  rw [store_context shape a i b.toNat hic hb] at pos2
  have state : x2.state=g.state := state2.trans state1
  have mr := mem_bounds shape a i hac hic
  have rb : r<488 := mr.2
  rw [call_position l q r rb (writeValue b.toNat)] at pos2
  obtain ⟨y,ef⟩ := ram_cell all r rb bits[r]! (writeValue b.toNat) x2 pos2 (by rw [state]; exact ready r rb)
  have exit : RegisterCell.exitPort bits[r]! (writeValue b.toNat)=2+b.toNat := by cases b <;> rfl
  have nv : RegisterCell.newBit bits[r]! (writeValue b.toNat)=b := by cases b <;> rfl
  have dest : ramExit l q r (RegisterCell.exitPort bits[r]! (writeValue b.toNat))=actualPos l q (storeAfter shape i) := by
    rw [exit]
    unfold ramExit actualPos
    rw [memory_write_wire shape a i b hac hic]
  have z1:=meter_append _ _ _ _ _ _ meter1 meter2
  have z2:=meter_append _ _ _ _ _ _ z1 ef.metered
  refine ⟨y,?_,ef.position.trans dest,?_,?_,?_⟩
  · have ne : BReadCall.costHalf m 0+BReadCall.costHalf m 0+48+
        (RegisterCell.perKind bits[r]! (writeValue b.toNat)+RegisterCell.perKind bits[r]! (writeValue b.toNat)) =
        (BReadCall.costHalf m 0+24+RegisterCell.perKind bits[r]! (writeValue b.toNat))+
        (BReadCall.costHalf m 0+24+RegisterCell.perKind bits[r]! (writeValue b.toNat)) := by omega
    rw [ne] at z2
    exact z2
  · intro k hk
    by_cases eq : k=r
    · subst k
      have len : r<bits.length := by rw [addr.1]; change r<496; omega
      have a : (bits.set r b)[r]! = b := by rw [List.getElem!_eq_getElem?_getD,List.getElem?_set_self len]; rfl
      rw [a,←nv]
      exact ef.readySlice
    · have z : (bits.set r b)[k]! = bits[k]! := by
        rw [List.getElem!_eq_getElem?_getD,List.getElem!_eq_getElem?_getD,List.getElem?_set_ne (Ne.symm eq)]
      rw [z]
      have disj : l.ramBase+16*k+16≤l.ramBase+16*r ∨ l.ramBase+16*r+16≤l.ramBase+16*k := by omega
      have fr := preserves_disjoint ef (l.ramBase+16*k) 16 disj
      rw [fr,state]
      exact ready k hk
  · intro k out
    rw [←state]
    exact ef.frame k out
  · have visWrite := RegionEmbedding.visits_mono ef.visits
      (fun k hk => ram_area (area_sound all) r k rb hk)
    have z:=RegionEmbedding.visits_append meter1 visRead visDec
    have zz:=RegionEmbedding.visits_append z1 z visWrite
    have ne : BReadCall.costHalf m 0+BReadCall.costHalf m 0+48+
        (RegisterCell.perKind bits[r]! (writeValue b.toNat)+RegisterCell.perKind bits[r]! (writeValue b.toNat)) =
        (BReadCall.costHalf m 0+24+RegisterCell.perKind bits[r]! (writeValue b.toNat))+
        (BReadCall.costHalf m 0+24+RegisterCell.perKind bits[r]! (writeValue b.toNat)) := by omega
    rwa [ne] at zz


#print axioms store_bit
end MarbleCore.StoreBitBody
