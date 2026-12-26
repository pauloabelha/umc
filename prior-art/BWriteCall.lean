import CallerBody

namespace MarbleCore.BWriteCall
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions RAMBodyBlocks CallerBody

def writeOp (v : Bool) : RegisterFlagLogic.Op := if v then .bw1 else .bw0
def group (groups : Array Group) (i : Nat) (v : Bool) : Group := getGroup groups (if v then s!"B{i}W1" else s!"B{i}W0")
def digitBase (i : Nat) := 364*(7-i)
def costHalf (m : Group) (j : Nat) (a b v : Bool) :=
  3+RegisterFlagLogic.perKind a b (writeOp v)+(4*(m.callers.size-1-j)+1)

def links (d : Compact) (m : Group) (i : Nat) (v : Bool) : Prop :=
  digitBase i+364≤oneBase m ∧
  oneOut m 1 = CheckedRegion.shifted (digitBase i) (flagExit d (7-i)) (RegisterFlagLogic.entry (writeOp v)) ∧
  flagExit d (7-i) (6+v.toNat) =
    CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.scanEntry m.callers.size)

instance (d : Compact) (m : Group) (i : Nat) (v : Bool) : Decidable (links d m i v) := by
  unfold links
  infer_instance

def linkCheck (d : Compact) (groups : Array Group) : Bool :=
  (List.range 8).all (fun i => [false,true].all (fun v => decide (links d (group groups i v) i v)))

theorem link_sound {d : Compact} {groups : Array Group} (h : linkCheck d groups=true)
    (i : Nat) (hi : i<8) (v : Bool) : links d (group groups i v) i v := by
  unfold linkCheck at h
  have z := List.all_eq_true.mp h i (List.mem_range.mpr hi)
  exact of_decide_eq_true (List.all_eq_true.mp z v (by cases v <;> simp))

/-- The full B write request on actual CPU sites: mark caller, execute the
existing shared ALU digit's external B write, restore caller marker, and
return to that caller's fixed port. A, B and all auxiliaries are actual
state, with the explicit outside frame preserving any active outer
LOAD/STORE caller marker. No trace certificate is assumed. -/
theorem write_call {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) (lk : linkCheck d groups=true)
    (i : Nat) (hi : i<8) (j : Nat) (a b v : Bool) (x : Config)
    (hj : j<(group groups i v).callers.size)
    (entry : x.pos=CheckedRegion.shifted (oneBase (group groups i v)) (oneOut (group groups i v))
      (CallMarker.callerEntry j))
    (marker : (x.state.drop (oneBase (group groups i v))).take (4*(group groups i v).callers.size)=
      CallMarker.store (group groups i v).callers.size none)
    (digit : (x.state.drop (digitBase i)).take 364=RegisterFlagLogic.pairReady a b) :
    let m := group groups i v
    ∃ y, meter (decode d) (costHalf m j a b v+costHalf m j a b v) x =
      some ⟨y,costHalf m j a b v,costHalf m j a b v⟩ ∧
      y.pos=oneOut m (j+2) ∧
      (y.state.drop (oneBase m)).take (4*m.callers.size)=CallMarker.store m.callers.size none ∧
      (y.state.drop (digitBase i)).take 364=RegisterFlagLogic.pairReady a v ∧
      (∀ k, (k<oneBase m ∨ oneBase m+4*m.callers.size≤k) ∧
        (k<digitBase i ∨ digitBase i+364≤k) → y.state[k]?=x.state[k]?) ∧
      RegionEmbedding.Visits (decode d) x (costHalf m j a b v+costHalf m j a b v) SafeSite := by
  let m := group groups i v
  have check : oneCheck (decode d) m=true := by
    have z := caller_sound all i hi
    cases v
    · simpa [m,group] using z.2.1
    · simpa [m,group] using z.2.2
  obtain ⟨sep,toDigit,toBank⟩ := link_sound lk i hi v
  obtain ⟨x1,e1⟩ := one_arm check j hj x entry marker
  have digit1 : (x1.state.drop (digitBase i)).take 364=RegisterFlagLogic.pairReady a b :=
    (preserves_disjoint e1 (digitBase i) 364 (Or.inl sep)).trans digit
  have en1 : x1.pos=CheckedRegion.shifted (digitBase i) (flagExit d (7-i))
    (RegisterFlagLogic.entry (writeOp v)) := e1.position.trans toDigit
  obtain ⟨x2,e2⟩ := flag_digit all i hi a b (writeOp v) x1 en1 digit1
  have marker2 : (x2.state.drop (oneBase m)).take (4*m.callers.size)=CallMarker.store m.callers.size (some j) :=
    (preserves_disjoint e2 (oneBase m) (4*m.callers.size) (Or.inr sep)).trans e1.readySlice
  have finishPos : (RegisterFlagLogic.finishState a b (writeOp v)).pos=.exit (6+v.toNat) := by cases v <;> rfl
  have finishBits : (RegisterFlagLogic.finishState a b (writeOp v)).state=RegisterFlagLogic.pairReady a v := by cases v <;> rfl
  have en2 : x2.pos=CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.scanEntry m.callers.size) := by
    have z := e2.position
    rw [finishPos] at z
    exact z.trans toBank
  obtain ⟨y,e3⟩ := one_return check j hj x2 en2 marker2
  have f : (y.state.drop (digitBase i)).take 364=RegisterFlagLogic.pairReady a v :=
    (preserves_disjoint e3 (digitBase i) 364 (Or.inl sep)).trans (e2.readySlice.trans finishBits)
  have z1 := meter_append _ _ _ _ _ _ e1.metered e2.metered
  have z2 := meter_append _ _ _ _ _ _ z1 e3.metered
  refine ⟨y,?_,e3.position,e3.readySlice,f,?_,?_⟩
  · have ne : 3+3+(RegisterFlagLogic.perKind a b (writeOp v)+RegisterFlagLogic.perKind a b (writeOp v))+
        ((4*(m.callers.size-1-j)+1)+(4*(m.callers.size-1-j)+1)) =
        costHalf m j a b v+costHalf m j a b v := by unfold costHalf; omega
    rw [ne] at z2
    exact z2
  · intro k out
    exact (e3.frame k out.1).trans ((e2.frame k out.2).trans (e1.frame k out.1))
  · have sb : safeBankCheck m=true := by
      have s:=safe_b_groups (area_sound all) i hi
      cases v
      · simpa [m,group] using s.2.1
      · simpa [m,group] using s.2.2
    have bn : 0<m.banks.size := by rw [one_size check]; decide
    have v1 := RegionEmbedding.visits_mono e1.visits (fun k hk => bank_area sb 0 k bn hk.1)
    have v2 := RegionEmbedding.visits_mono e2.visits (fun k hk => flag_area i k hi hk)
    have v3 := RegionEmbedding.visits_mono e3.visits (fun k hk => bank_area sb 0 k bn hk.1)
    have vv := RegionEmbedding.visits_append e1.metered v1 v2
    have vvv := RegionEmbedding.visits_append z1 vv v3
    have ne : 3+3+(RegisterFlagLogic.perKind a b (writeOp v)+RegisterFlagLogic.perKind a b (writeOp v))+
        ((4*(m.callers.size-1-j)+1)+(4*(m.callers.size-1-j)+1)) =
        costHalf m j a b v+costHalf m j a b v := by unfold costHalf; omega
    rwa [ne] at vvv


#print axioms write_call
end MarbleCore.BWriteCall
