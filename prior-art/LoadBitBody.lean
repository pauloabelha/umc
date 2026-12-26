import RAMDecoderBody

namespace MarbleCore.LoadBitBody
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions RAMDecoderBody CallerBody
open SerialRAMGenerator

def links (_d : Compact) (l : Layout) (q : Projection) (groups : Array Group) (i : Nat) (v : Bool) : Prop :=
  let m:=BWriteCall.group groups i v
  0<m.callers.size ∧
  actualPos l q (SerialRAMGenerator.call (ext shape i) (writeValue v.toNat)) =
    CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.callerEntry 0) ∧
  oneOut m 2 = actualPos l q (loadAfter shape i) ∧
  BWriteCall.digitBase i+364≤l.ramBase ∧ l.ramBase+7808≤oneBase m

instance (d : Compact) (l : Layout) (q : Projection) (groups : Array Group) (i : Nat) (v : Bool) :
    Decidable (links d l q groups i v) := by unfold links; infer_instance

def linkCheck (d : Compact) (l : Layout) (q : Projection) (groups : Array Group) : Bool :=
  (List.range 8).all (fun i => [false,true].all (fun v => decide (links d l q groups i v)))

theorem link_sound {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (h : linkCheck d l q groups=true) (i : Nat) (hi : i<8) (v : Bool) :
    links d l q groups i v := by
  unfold linkCheck at h
  exact of_decide_eq_true (List.all_eq_true.mp (List.all_eq_true.mp h i (List.mem_range.mpr hi)) v (by cases v <;> simp))

/-- One real serial LOAD digit: actual 4-hop address tree, actual data
read, caller-preserving actual B write. Entire RAM ready region is
unchanged; all sites outside the B digit and its chosen write marker
bank are unchanged, including outer active LOAD marker. -/
theorem load_bit {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) (wl : BWriteCall.linkCheck d groups=true)
    (ll : linkCheck d l q groups=true)
    {a i : Nat} {bits : List Bool} {g : Config}
    (addr : AddressReady shape a bits) (ready : RamReady l bits g)
    (ha : a<16) (hi : i<8) (u old : Bool)
    (entry : g.pos=actualPos l q (decoderEntry shape i))
    (digit : (g.state.drop (BWriteCall.digitBase i)).take 364=RegisterFlagLogic.pairReady u old)
    (mark : (g.state.drop (oneBase (BWriteCall.group groups i bits[mem shape a i]!))).take
      (4*(BWriteCall.group groups i bits[mem shape a i]!).callers.size)=
      CallMarker.store (BWriteCall.group groups i bits[mem shape a i]!).callers.size none) :
    let b:=bits[mem shape a i]!
    let m:=BWriteCall.group groups i b
    let half:=30+BWriteCall.costHalf m 0 u old b
    ∃ y, meter (decode d) (half+half) g=some ⟨y,half,half⟩ ∧
      y.pos=actualPos l q (loadAfter shape i) ∧
      (y.state.drop (BWriteCall.digitBase i)).take 364=RegisterFlagLogic.pairReady u b ∧
      (y.state.drop (oneBase m)).take (4*m.callers.size)=CallMarker.store m.callers.size none ∧
      RamReady l bits y ∧
      (∀ k, (k<oneBase m ∨ oneBase m+4*m.callers.size≤k) ∧
        (k<BWriteCall.digitBase i ∨ BWriteCall.digitBase i+364≤k) → y.state[k]?=g.state[k]?) ∧
      RegionEmbedding.Visits (decode d) g (half+half) SafeSite := by
  let b:=bits[mem shape a i]!
  let m:=BWriteCall.group groups i b
  have hac : a<words shape := ha
  have hic : i<shape.w := hi
  have hctx : i<contexts shape := by change i<24; omega
  obtain ⟨x1,dec,decPos,state1,visDec⟩ := decoder_general_cpu all addr ready hac hctx entry
  rw [load_context shape a i hic] at decPos
  have bounds := mem_bounds shape a i hac hic
  have rb : mem shape a i<488 := bounds.2
  have ready1 : RamReady l bits x1 := by unfold RamReady; rw [state1]; exact ready
  obtain ⟨x2,rd,rdPos,state2,visRead⟩ := read_cell all ready1 (mem shape a i) rb decPos
  have hb : b.toNat<2 := by cases b <;> decide
  rw [memory_read_wire shape a i b.toNat hac hic hb] at rdPos
  obtain ⟨j,callEntry,callExit,sepD,sepM⟩ := link_sound ll i hi b
  have state : x2.state=g.state := state2.trans state1
  have digit2 : (x2.state.drop (BWriteCall.digitBase i)).take 364=RegisterFlagLogic.pairReady u old := by rw [state]; exact digit
  have mark2 : (x2.state.drop (oneBase m)).take (4*m.callers.size)=CallMarker.store m.callers.size none := by rw [state]; exact mark
  obtain ⟨y,wr,wp,wm,wd,frame,visWrite⟩ := BWriteCall.write_call all wl i hi 0 u old b x2 j (rdPos.trans callEntry) mark2 digit2
  have z1 := meter_append _ _ _ _ _ _ dec rd
  have z2 := meter_append _ _ _ _ _ _ z1 wr
  refine ⟨y,?_,wp.trans callExit,wd,wm,?_,?_,?_⟩
  · have ne : 48+12+(BWriteCall.costHalf m 0 u old b+BWriteCall.costHalf m 0 u old b)=
        (30+BWriteCall.costHalf m 0 u old b)+(30+BWriteCall.costHalf m 0 u old b) := by omega
    rw [ne] at z2
    exact z2
  · intro r hr
    have inside (j : Nat) (hj : j<16) :
        (l.ramBase+16*r+j<oneBase m ∨ oneBase m+4*m.callers.size≤l.ramBase+16*r+j) ∧
        (l.ramBase+16*r+j<BWriteCall.digitBase i ∨ BWriteCall.digitBase i+364≤l.ramBase+16*r+j) := by
      change l.ramBase+7808≤oneBase m at sepM
      exact ⟨Or.inl (by omega),Or.inr (by omega)⟩
    have sl : (y.state.drop (l.ramBase+16*r)).take 16=(x2.state.drop (l.ramBase+16*r)).take 16 := by
      apply List.ext_getElem?
      intro j
      by_cases hj : j<16
      · simpa [hj,List.getElem?_drop,Nat.add_assoc] using frame _ (inside j hj)
      · simp [List.getElem?_take,hj]
    rw [sl,state]
    exact ready r hr
  · intro k h
    rw [←state]
    exact frame k h
  · have z:=RegionEmbedding.visits_append dec visDec visRead
    have zz:=RegionEmbedding.visits_append z1 z visWrite
    have ne : 48+12+(BWriteCall.costHalf m 0 u old b+BWriteCall.costHalf m 0 u old b)=
        (30+BWriteCall.costHalf m 0 u old b)+(30+BWriteCall.costHalf m 0 u old b) := by omega
    rwa [ne] at zz


#print axioms load_bit
end MarbleCore.LoadBitBody
