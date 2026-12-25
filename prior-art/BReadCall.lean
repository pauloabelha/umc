import BWriteCall

namespace MarbleCore.BReadCall
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions RAMBodyBlocks CallerBody
open BWriteCall (digitBase)

def group (groups : Array Group) (i : Nat) : Group := getGroup groups (s!"B{i}R")
def width (m : Group) := 6*m.callers.size
def costHalf (m : Group) (j : Nat) := 30+6*(m.callers.size-1-j)

def links (d : Compact) (m : Group) (i j : Nat) (b : Bool) : Prop :=
  digitBase i+364≤twoBase m 0 ∧ twoBase m 0+width m≤twoBase m 1 ∧
  twoOut m 0 (3*j+2)=CheckedRegion.shifted (twoBase m 1) (twoOut m 1) (ReadMarker.callerEntry j) ∧
  twoOut m 1 (3*j+2)=CheckedRegion.shifted (digitBase i) (flagExit d (7-i)) (RegisterFlagLogic.entry .br) ∧
  flagExit d (7-i) (4+b.toNat)=CheckedRegion.shifted (twoBase m b.toNat) (twoOut m b.toNat) (ReadMarker.scanEntry m.callers.size) ∧
  twoOut m b.toNat (3*j+1)=CheckedRegion.shifted (twoBase m (!b).toNat) (twoOut m (!b).toNat) (ReadMarker.clearEntry j)

instance (d : Compact) (m : Group) (i j : Nat) (b : Bool) : Decidable (links d m i j b) := by
  unfold links; infer_instance

def linkCheck (d : Compact) (groups : Array Group) : Bool :=
  (List.range 8).all (fun i => let m:=group groups i;
    (List.range m.callers.size).all (fun j => [false,true].all (fun b => decide (links d m i j b))))

theorem link_sound {d : Compact} {groups : Array Group} (h : linkCheck d groups=true)
    (i : Nat) (hi : i<8) (j : Nat) (hj : j<(group groups i).callers.size) (b : Bool) :
    links d (group groups i) i j b := by
  unfold linkCheck at h
  have z := List.all_eq_true.mp h i (List.mem_range.mpr hi)
  have w := List.all_eq_true.mp z j (List.mem_range.mpr hj)
  exact of_decide_eq_true (List.all_eq_true.mp w b (by cases b <;> simp))

/-- Read the actual shared B cell while preserving the caller's identity.
Two caller banks are armed, the old B selects an actual result rail,
the corresponding marker is consumed, its twin cleared, and the correct
caller continuation is reached. All ready flags restored. -/
theorem read_call {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) (lk : linkCheck d groups=true)
    (i : Nat) (hi : i<8) (j : Nat) (a b : Bool) (x : Config)
    (hj : j<(group groups i).callers.size)
    (entry : x.pos=CheckedRegion.shifted (twoBase (group groups i) 0) (twoOut (group groups i) 0) (ReadMarker.callerEntry j))
    (m0 : (x.state.drop (twoBase (group groups i) 0)).take (width (group groups i))=
      ReadMarker.store (group groups i).callers.size none)
    (m1 : (x.state.drop (twoBase (group groups i) 1)).take (width (group groups i))=
      ReadMarker.store (group groups i).callers.size none)
    (digit : (x.state.drop (digitBase i)).take 364=RegisterFlagLogic.pairReady a b) :
    let m := group groups i
    ∃ y, meter (decode d) (costHalf m j+costHalf m j) x =
      some ⟨y,costHalf m j,costHalf m j⟩ ∧
      y.pos=rawPosition m.callers[j]!.next[b.toNat]! ∧
      (y.state.drop (twoBase m 0)).take (width m)=ReadMarker.store m.callers.size none ∧
      (y.state.drop (twoBase m 1)).take (width m)=ReadMarker.store m.callers.size none ∧
      (y.state.drop (digitBase i)).take 364=RegisterFlagLogic.pairReady a b ∧
      (∀ k, (k<twoBase m 0 ∨ twoBase m 0+width m≤k) ∧
        (k<twoBase m 1 ∨ twoBase m 1+width m≤k) ∧
        (k<digitBase i ∨ digitBase i+364≤k) → y.state[k]?=x.state[k]?) ∧
      RegionEmbedding.Visits (decode d) x (costHalf m j+costHalf m j) SafeSite := by
  let m := group groups i
  have check : twoCheck (decode d) m=true := (caller_sound all i hi).1
  obtain ⟨sep0,sep1,toTwin,toDigit,toReturn,toClear⟩ := link_sound lk i hi j hj b
  have sepD1 : digitBase i+364≤twoBase m 1 := by
    change digitBase i+364≤twoBase m 0 at sep0
    change twoBase m 0+width m≤twoBase m 1 at sep1
    omega
  obtain ⟨x1,e1⟩ := two_arm check 0 j (by decide) hj x entry m0
  have m1x1 : (x1.state.drop (twoBase m 1)).take (width m)=ReadMarker.store m.callers.size none :=
    (preserves_disjoint e1 (twoBase m 1) (width m) (Or.inr sep1)).trans m1
  have d1 := (preserves_disjoint e1 (digitBase i) 364 (Or.inl sep0)).trans digit
  obtain ⟨x2,e2⟩ := two_arm check 1 j (by decide) hj x1 (e1.position.trans toTwin) m1x1
  have m0x2 : (x2.state.drop (twoBase m 0)).take (width m)=ReadMarker.store m.callers.size (some j) :=
    (preserves_disjoint e2 (twoBase m 0) (width m) (Or.inl sep1)).trans e1.readySlice
  have d2 := (preserves_disjoint e2 (digitBase i) 364 (Or.inl sepD1)).trans d1
  obtain ⟨x3,e3⟩ := flag_digit all i hi a b .br x2 (e2.position.trans toDigit) d2
  have m0x3 := (preserves_disjoint e3 (twoBase m 0) (width m) (Or.inr sep0)).trans m0x2
  have m1x3 := (preserves_disjoint e3 (twoBase m 1) (width m) (Or.inr sepD1)).trans e2.readySlice
  have endPos : (RegisterFlagLogic.finishState a b .br).pos=.exit (4+b.toNat) := rfl
  have endBits : (RegisterFlagLogic.finishState a b .br).state=RegisterFlagLogic.pairReady a b := rfl
  have en3 : x3.pos=CheckedRegion.shifted (twoBase m b.toNat) (twoOut m b.toNat) (ReadMarker.scanEntry m.callers.size) := by
    have z:=e3.position
    rw [endPos] at z
    exact z.trans toReturn
  have active : (x3.state.drop (twoBase m b.toNat)).take (width m)=ReadMarker.store m.callers.size (some j) := by
    cases b <;> first | exact m0x3 | exact m1x3
  have twin : (x3.state.drop (twoBase m (!b).toNat)).take (width m)=ReadMarker.store m.callers.size (some j) := by
    cases b <;> first | exact m0x3 | exact m1x3
  have sepTwin : twoBase m (!b).toNat+width m≤twoBase m b.toNat ∨
      twoBase m b.toNat+width m≤twoBase m (!b).toNat := by
    cases b <;> first | exact Or.inl sep1 | exact Or.inr sep1
  have sepActiveDigit : digitBase i+364≤twoBase m b.toNat := by cases b <;> first | exact sep0 | exact sepD1
  have sepTwinDigit : digitBase i+364≤twoBase m (!b).toNat := by cases b <;> first | exact sep0 | exact sepD1
  obtain ⟨x4,e4⟩ := two_return check b.toNat j (by cases b <;> decide) hj x3 en3 active
  have twin4 : (x4.state.drop (twoBase m (!b).toNat)).take (width m)=ReadMarker.store m.callers.size (some j) :=
    (preserves_disjoint e4 (twoBase m (!b).toNat) (width m) sepTwin).trans twin
  have d4 := (preserves_disjoint e4 (digitBase i) 364 (Or.inl sepActiveDigit)).trans (e3.readySlice.trans endBits)
  obtain ⟨y,e5⟩ := two_clear check (!b).toNat j (by cases b <;> decide) hj x4 (e4.position.trans toClear) twin4
  have activeY := (preserves_disjoint e5 (twoBase m b.toNat) (width m) sepTwin.symm).trans e4.readySlice
  have digitY := (preserves_disjoint e5 (digitBase i) 364 (Or.inl sepTwinDigit)).trans d4
  have posY : y.pos=rawPosition m.callers[j]!.next[b.toNat]! := by
    have z:=e5.position
    have eq : twoOut m (!b).toNat (3*j+3)=rawPosition m.callers[j]!.next[b.toNat]! := by
      have a1 : (3*j+2)/3=j := by omega
      simp [RAMRegions.twoOut,a1]
      cases b <;> rfl
    exact z.trans eq
  have z1:=meter_append _ _ _ _ _ _ e1.metered e2.metered
  have z2:=meter_append _ _ _ _ _ _ z1 e3.metered
  have z3:=meter_append _ _ _ _ _ _ z2 e4.metered
  have z4:=meter_append _ _ _ _ _ _ z3 e5.metered
  have ne : 3+3+(3+3)+(RegisterFlagLogic.perKind a b .br+RegisterFlagLogic.perKind a b .br)+
    ((6*(m.callers.size-1-j)+1)+(6*(m.callers.size-1-j)+1))+(5+5)=costHalf m j+costHalf m j := by
    simp [costHalf,RegisterFlagLogic.perKind]
    omega
  refine ⟨y,?_,posY,?_,?_,digitY,?_,?_⟩
  · rw [ne] at z4
    have he : 3+3+RegisterFlagLogic.perKind a b .br+(6*(m.callers.size-1-j)+1)+5=costHalf m j := by
      simp [costHalf,RegisterFlagLogic.perKind]
      omega
    change meter (decode d) (costHalf m j+costHalf m j) x = some ⟨y,_,_⟩ at z4
    rw [he] at z4
    exact z4
  · cases b <;> first | exact activeY | exact e5.readySlice
  · cases b <;> first | exact activeY | exact e5.readySlice
  · intro k out
    have oa : k<twoBase m b.toNat ∨ twoBase m b.toNat+width m≤k := by
      cases b <;> first | exact out.1 | exact out.2.1
    have ot : k<twoBase m (!b).toNat ∨ twoBase m (!b).toNat+width m≤k := by
      cases b <;> first | exact out.1 | exact out.2.1
    exact (e5.frame k ot).trans ((e4.frame k oa).trans ((e3.frame k out.2.2).trans ((e2.frame k out.2.1).trans (e1.frame k out.1))))
  · have sb : safeBankCheck m=true := (safe_b_groups (area_sound all) i hi).1
    have bn : m.banks.size=2 := two_size check
    have v1 := RegionEmbedding.visits_mono e1.visits (fun k hk => bank_area sb 0 k (by rw [bn]; decide) hk.1)
    have v2 := RegionEmbedding.visits_mono e2.visits (fun k hk => bank_area sb 1 k (by rw [bn]; decide) hk.1)
    have v3 := RegionEmbedding.visits_mono e3.visits (fun k hk => flag_area i k hi hk)
    have v4 := RegionEmbedding.visits_mono e4.visits (fun k hk => bank_area sb b.toNat k (by rw [bn]; cases b <;> decide) hk.1)
    have v5 := RegionEmbedding.visits_mono e5.visits (fun k hk => bank_area sb (!b).toNat k (by rw [bn]; cases b <;> decide) hk.1)
    have v12 := RegionEmbedding.visits_append e1.metered v1 v2
    have v123 := RegionEmbedding.visits_append z1 v12 v3
    have v1234 := RegionEmbedding.visits_append z2 v123 v4
    have v12345 := RegionEmbedding.visits_append z3 v1234 v5
    rwa [ne] at v12345


#print axioms read_call
end MarbleCore.BReadCall
