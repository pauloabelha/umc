import AddressBody

namespace MarbleCore.CommandBody
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions RAMBodyBlocks CallerBody
open SerialRAMGenerator

def frame (m : Group) (x y : Config) : Prop :=
  ∀ k, k<oneBase m ∨ oneBase m+4*m.callers.size≤k → y.state[k]?=x.state[k]?

def armed (m : Group) (j : Nat) (x : Config) : Prop :=
  (x.state.drop (oneBase m)).take (4*m.callers.size)=CallMarker.store m.callers.size (some j)

def idle (m : Group) (x : Config) : Prop :=
  (x.state.drop (oneBase m)).take (4*m.callers.size)=CallMarker.store m.callers.size none

/-- A body theorem can be lifted around an actual physical one-output
caller bank, retaining its one-hot caller marker during the entire body.
The body must prove its real traversal and preservation of the marker,
not supply a claimed output. The wrapper may return to FAULT with the
body's updated state unchanged outside the restored marker bank. -/
theorem wrap {d : Compact} {m : Group} (check : oneCheck (decode d) m=true)
    (j : Nat) (hj : j<m.callers.size) (g : Config)
    (entry : g.pos=CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.callerEntry j))
    (ready : idle m g) (out : Position)
    (body : ∀ x, x.pos=oneOut m 1 → armed m j x → frame m g x →
      ∃ half y, meter (decode d) (half+half) x=some ⟨y,half,half⟩ ∧
        y.pos=out ∧ armed m j y)
    (returnLink : out=CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.scanEntry m.callers.size)) :
    ∃ half mid final, meter (decode d) (half+half) g=some ⟨final,half,half⟩ ∧
      final.pos=oneOut m (j+2) ∧ idle m final ∧
      frame m mid final := by
  obtain ⟨x,arm⟩ := one_arm check j hj g entry ready
  obtain ⟨h,y,bm,bp,br⟩ := body x arm.position arm.readySlice arm.frame
  obtain ⟨z,ret⟩ := one_return check j hj y (bp.trans returnLink) br
  let half:=3+h+(4*(m.callers.size-1-j)+1)
  have z1:=meter_append _ _ _ _ _ _ arm.metered bm
  have z2:=meter_append _ _ _ _ _ _ z1 ret.metered
  refine ⟨half,y,z,?_,ret.position,ret.readySlice,ret.frame⟩
  have eq : 3+3+(h+h)+((4*(m.callers.size-1-j)+1)+(4*(m.callers.size-1-j)+1))=half+half := by
    unfold half; omega
  rw [eq] at z2
  exact z2

/-- Generic wrapper with the actual body endpoint retained as a
postcondition. Both P and Q are predicates on actual full configurations;
their frame stability is separately visible to the caller. -/
theorem wrap_spec {d : Compact} {m : Group} (check : oneCheck (decode d) m=true)
    (j : Nat) (hj : j<m.callers.size) (g : Config) (P Q : Config → Prop)
    (entry : g.pos=CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.callerEntry j))
    (ready : idle m g) (pre : P g) (out : Position)
    (preFrame : ∀ x y, frame m x y → P x → P y)
    (postFrame : ∀ x y, frame m x y → Q x → Q y)
    (body : ∀ x, x.pos=oneOut m 1 → armed m j x → P x →
      ∃ half y, meter (decode d) (half+half) x=some ⟨y,half,half⟩ ∧
        y.pos=out ∧ armed m j y ∧ Q y)
    (returnLink : out=CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.scanEntry m.callers.size)) :
    ∃ half y, meter (decode d) (half+half) g=some ⟨y,half,half⟩ ∧
      y.pos=oneOut m (j+2) ∧ idle m y ∧ Q y := by
  obtain ⟨x,arm⟩ := one_arm check j hj g entry ready
  obtain ⟨h,y,bm,bp,br,post⟩ := body x arm.position arm.readySlice (preFrame g x arm.frame pre)
  obtain ⟨z,ret⟩ := one_return check j hj y (bp.trans returnLink) br
  let half:=3+h+(4*(m.callers.size-1-j)+1)
  have z1:=meter_append _ _ _ _ _ _ arm.metered bm
  have z2:=meter_append _ _ _ _ _ _ z1 ret.metered
  refine ⟨half,z,?_,ret.position,ret.readySlice,postFrame y z ret.frame post⟩
  have eq : 3+3+(h+h)+((4*(m.callers.size-1-j)+1)+(4*(m.callers.size-1-j)+1))=half+half := by
    unfold half; omega
  rw [eq] at z2
  exact z2

#print axioms wrap
#print axioms wrap_spec
end MarbleCore.CommandBody

namespace MarbleCore.CommandBody
open PriorArt Certificate FullImportCheck RippleMeter
open RAMRegions RAMBodyBlocks CallerBody

/-- Same outer caller composition, with every proper prefix proved
outside the architecture PC region. -/
theorem wrap_spec_visits {d : Compact} {m : Group} (check : oneCheck (decode d) m=true)
    (safe : safeBankCheck m=true)
    (j : Nat) (hj : j<m.callers.size) (g : Config) (P Q : Config → Prop)
    (entry : g.pos=CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.callerEntry j))
    (ready : idle m g) (pre : P g) (out : Position)
    (preFrame : ∀ x y, frame m x y → P x → P y)
    (postFrame : ∀ x y, frame m x y → Q x → Q y)
    (body : ∀ x, x.pos=oneOut m 1 → armed m j x → P x →
      ∃ half y, meter (decode d) (half+half) x=some ⟨y,half,half⟩ ∧
        y.pos=out ∧ armed m j y ∧ Q y ∧ RegionEmbedding.Visits (decode d) x (half+half) SafeSite)
    (returnLink : out=CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.scanEntry m.callers.size)) :
    ∃ half y, meter (decode d) (half+half) g=some ⟨y,half,half⟩ ∧
      y.pos=oneOut m (j+2) ∧ idle m y ∧ Q y ∧ RegionEmbedding.Visits (decode d) g (half+half) SafeSite := by
  obtain ⟨x,arm⟩ := one_arm check j hj g entry ready
  obtain ⟨h,y,bm,bp,br,post,vb⟩ := body x arm.position arm.readySlice (preFrame g x arm.frame pre)
  obtain ⟨z,ret⟩ := one_return check j hj y (bp.trans returnLink) br
  let half:=3+h+(4*(m.callers.size-1-j)+1)
  have z1:=meter_append _ _ _ _ _ _ arm.metered bm
  have z2:=meter_append _ _ _ _ _ _ z1 ret.metered
  refine ⟨half,z,?_,ret.position,ret.readySlice,postFrame y z ret.frame post,?_⟩
  · have eq : 3+3+(h+h)+((4*(m.callers.size-1-j)+1)+(4*(m.callers.size-1-j)+1))=half+half := by
      unfold half; omega
    rwa [eq] at z2
  · have bn : 0<m.banks.size := by rw [one_size check]; decide
    have va := RegionEmbedding.visits_mono arm.visits (fun k hk => bank_area safe 0 k bn hk.1)
    have vr := RegionEmbedding.visits_mono ret.visits (fun k hk => bank_area safe 0 k bn hk.1)
    have vv:=RegionEmbedding.visits_append arm.metered va vb
    have vv':=RegionEmbedding.visits_append z1 vv vr
    have eq : 3+3+(h+h)+((4*(m.callers.size-1-j)+1)+(4*(m.callers.size-1-j)+1))=half+half := by
      unfold half; omega
    rwa [eq] at vv'

#print axioms wrap_spec_visits
end MarbleCore.CommandBody

namespace MarbleCore.CommandBody
open PriorArt Certificate FullImportCheck RippleMeter
open RAMRegions RAMBodyBlocks CallerBody

def outside (m : Group) (k : Nat) : Prop :=
  k<oneBase m ∨ oneBase m+4*m.callers.size≤k

theorem idle_inside {m : Group} {g z : Config} (ig : idle m g) (iz : idle m z)
    {k : Nat} (inside : ¬outside m k) : z.state[k]?=g.state[k]? := by
  unfold outside at inside
  have lo : oneBase m≤k := by omega
  have hi : k<oneBase m+4*m.callers.size := by omega
  exact StoreBitBody.point_of_same_slice (iz.trans ig.symm) lo hi

/-- Direct actual command wrapping with both intermediate configurations
visible for canonical postcondition reasoning. No hidden reset: the
original state equality of the restored marker follows from its actual
idle slice, and the arm/return frames preserve every other site. -/
theorem wrap_body {d : Compact} {m : Group} (check : oneCheck (decode d) m=true)
    (safe : safeBankCheck m=true)
    (j : Nat) (hj : j<m.callers.size) (g : Config) (Q : Config → Config → Prop)
    (entry : g.pos=CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.callerEntry j))
    (ready : idle m g) (out : Position)
    (body : ∀ x, x.pos=oneOut m 1 → armed m j x → frame m g x →
      ∃ half y, meter (decode d) (half+half) x=some ⟨y,half,half⟩ ∧
        y.pos=out ∧ armed m j y ∧ Q x y ∧ RegionEmbedding.Visits (decode d) x (half+half) SafeSite)
    (returnLink : out=CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.scanEntry m.callers.size)) :
    ∃ half x y z, meter (decode d) (half+half) g=some ⟨z,half,half⟩ ∧
      z.pos=oneOut m (j+2) ∧ idle m z ∧ Q x y ∧ frame m g x ∧ frame m y z ∧
      (∀ k, ¬outside m k → z.state[k]?=g.state[k]?) ∧
      RegionEmbedding.Visits (decode d) g (half+half) SafeSite := by
  obtain ⟨x,arm⟩ := one_arm check j hj g entry ready
  obtain ⟨h,y,bm,bp,br,post,vb⟩ := body x arm.position arm.readySlice arm.frame
  obtain ⟨z,ret⟩ := one_return check j hj y (bp.trans returnLink) br
  let half:=3+h+(4*(m.callers.size-1-j)+1)
  have z1:=meter_append _ _ _ _ _ _ arm.metered bm
  have z2:=meter_append _ _ _ _ _ _ z1 ret.metered
  have eq : 3+3+(h+h)+((4*(m.callers.size-1-j)+1)+(4*(m.callers.size-1-j)+1))=half+half := by
    unfold half; omega
  refine ⟨half,x,y,z,?_,ret.position,ret.readySlice,post,arm.frame,ret.frame,
    (fun k hk => idle_inside ready ret.readySlice hk),?_⟩
  · rwa [eq] at z2
  · have bn : 0<m.banks.size := by rw [one_size check]; decide
    have va:=RegionEmbedding.visits_mono arm.visits (fun k hk => bank_area safe 0 k bn hk.1)
    have vr:=RegionEmbedding.visits_mono ret.visits (fun k hk => bank_area safe 0 k bn hk.1)
    have vv:=RegionEmbedding.visits_append arm.metered va vb
    have vv':=RegionEmbedding.visits_append z1 vv vr
    rwa [eq] at vv'

theorem restored_frame {m : Group} {g x y z : Config} {P : Nat → Prop}
    (arm : frame m g x) (body : ∀ k, P k → y.state[k]?=x.state[k]?)
    (ret : frame m y z) (idleEq : ∀ k, ¬outside m k → z.state[k]?=g.state[k]?) :
    ∀ k, P k → z.state[k]?=g.state[k]? := by
  intro k hp
  by_cases o : outside m k
  · exact (ret k o).trans ((body k hp).trans (arm k o))
  · exact idleEq k o

#print axioms wrap_body
#print axioms restored_frame
end MarbleCore.CommandBody
