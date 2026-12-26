import StoreBitBody

namespace MarbleCore.WordReady
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions RAMDecoderBody RAMBodyBlocks CallerBody

abbrev Operand := Nat → Bool

def Digits (u b : Operand) (g : Config) : Prop :=
  ∀ i, i<8 → (g.state.drop (BWriteCall.digitBase i)).take 364=RegisterFlagLogic.pairReady (u i) (b i)

def WriteMarkers (groups : Array Group) (g : Config) : Prop :=
  ∀ i, i<8 → ∀ v : Bool, let m:=BWriteCall.group groups i v
    (g.state.drop (oneBase m)).take (4*m.callers.size)=CallMarker.store m.callers.size none

def ReadMarkers (groups : Array Group) (g : Config) : Prop :=
  ∀ i, i<8 → ∀ side, side<2 → let m:=BReadCall.group groups i
    (g.state.drop (twoBase m side)).take (BReadCall.width m)=ReadMarker.store m.callers.size none

def disj (a n b m : Nat) : Prop := a+n≤b ∨ b+m≤a
instance (a n b m : Nat) : Decidable (disj a n b m) := by unfold disj; infer_instance

/-- Pairwise disjoint writable regions of the actual word. A RAM LOAD
touches only one B digit and one of its write marker banks. STORE
touches only one RAM memory cell. This is a static layout condition. -/
def separate (l : Layout) (groups : Array Group) (i : Nat) (v : Bool) (j : Nat) (w : Bool) : Prop :=
  let m:=BWriteCall.group groups i v
  let n:=BWriteCall.group groups j w
  BWriteCall.digitBase i+364≤l.ramBase ∧ l.ramBase+7808≤oneBase m ∧
  (i≠j → disj (BWriteCall.digitBase i) 364 (BWriteCall.digitBase j) 364) ∧
  (i≠j ∨ v≠w → disj (oneBase m) (4*m.callers.size) (oneBase n) (4*n.callers.size))

instance (l : Layout) (groups : Array Group) (i : Nat) (v : Bool) (j : Nat) (w : Bool) :
    Decidable (separate l groups i v j w) := by unfold separate; infer_instance

def readSeparate (l : Layout) (groups : Array Group) (i : Nat) (side : Nat) : Prop :=
  l.ramBase+7808≤twoBase (BReadCall.group groups i) side
instance (l : Layout) (groups : Array Group) (i side : Nat) :
    Decidable (readSeparate l groups i side) := by unfold readSeparate; infer_instance

def separateCheck (l : Layout) (groups : Array Group) : Bool :=
  (List.range 8).all (fun i =>
    [false,true].all (fun v => (List.range 8).all (fun j => [false,true].all (fun w => decide (separate l groups i v j w))))) &&
  (List.range 8).all (fun i => (List.range 2).all (fun side => decide (readSeparate l groups i side)))

theorem separate_sound {l : Layout} {groups : Array Group} (h : separateCheck l groups=true)
    (i j : Nat) (hi : i<8) (hj : j<8) (v w : Bool) :
    separate l groups i v j w := by
  simp only [separateCheck,Bool.and_eq_true] at h
  have a := List.all_eq_true.mp h.1 i (List.mem_range.mpr hi)
  have b := List.all_eq_true.mp a v (by cases v <;> simp)
  have c := List.all_eq_true.mp b j (List.mem_range.mpr hj)
  exact of_decide_eq_true (List.all_eq_true.mp c w (by cases w <;> simp))

theorem read_separate_sound {l : Layout} {groups : Array Group} (h : separateCheck l groups=true)
    (i side : Nat) (hi : i<8) (hs : side<2) : readSeparate l groups i side := by
  simp only [separateCheck,Bool.and_eq_true] at h
  exact of_decide_eq_true (List.all_eq_true.mp (List.all_eq_true.mp h.2 i (List.mem_range.mpr hi))
    side (List.mem_range.mpr hs))

theorem frame_slice2 {x y : Config} {a n b m other width : Nat}
    (frame : ∀ k, (k<a ∨ a+n≤k) ∧ (k<b ∨ b+m≤k) → y.state[k]?=x.state[k]?)
    (d1 : disj a n other width) (d2 : disj b m other width) :
    (y.state.drop other).take width=(x.state.drop other).take width := by
  apply List.ext_getElem?
  intro j
  by_cases hj : j<width
  · have ja : other+j<a ∨ a+n≤other+j := by unfold disj at d1; omega
    have jb : other+j<b ∨ b+m≤other+j := by unfold disj at d2; omega
    simpa [hj,List.getElem?_drop] using frame (other+j) ⟨ja,jb⟩
  · simp [List.getElem?_take,hj]

def setBit (b : Operand) (i : Nat) (v : Bool) : Operand := fun j => if i=j then v else b j

/-- Re-establish the complete word ready bank after an arbitrary one-bit
LOAD. All distinct physical write banks and all other digit slices are
preserved by the exact global frame. -/
theorem load_ready_step {l : Layout} {groups : Array Group} {u b : Operand} {g y : Config}
    (separate : separateCheck l groups=true) (digits : Digits u b g)
    (markers : WriteMarkers groups g) (i : Nat) (hi : i<8) (v : Bool)
    (digit : (y.state.drop (BWriteCall.digitBase i)).take 364=RegisterFlagLogic.pairReady (u i) v)
    (marker : (y.state.drop (oneBase (BWriteCall.group groups i v))).take (4*(BWriteCall.group groups i v).callers.size)=
      CallMarker.store (BWriteCall.group groups i v).callers.size none)
    (frame : ∀ k, (k<oneBase (BWriteCall.group groups i v) ∨ oneBase (BWriteCall.group groups i v)+
      4*(BWriteCall.group groups i v).callers.size≤k) ∧
      (k<BWriteCall.digitBase i ∨ BWriteCall.digitBase i+364≤k) → y.state[k]?=g.state[k]?) :
    Digits u (setBit b i v) y ∧ WriteMarkers groups y := by
  let m:=BWriteCall.group groups i v
  constructor
  · intro j hj
    by_cases eq : i=j
    · subst j
      simpa [setBit] using digit
    · have ⟨_,sep,dd,_⟩ := separate_sound separate i j hi hj v false
      have ⟨jBefore,_,_,_⟩ := separate_sound separate j i hj hi false v
      have d1 : disj (oneBase m) (4*m.callers.size) (BWriteCall.digitBase j) 364 :=
        Or.inr (by dsimp [m]; omega)
      have f := frame_slice2 frame d1 (dd eq)
      rw [f,setBit,if_neg eq]
      exact digits j hj
  · intro j hj w
    let n:=BWriteCall.group groups j w
    by_cases eq : i=j ∧ v=w
    · obtain ⟨rfl,rfl⟩:=eq
      exact marker
    · have ⟨before,_,_,sep⟩ := separate_sound separate i j hi hj v w
      have ⟨_,after,_,_⟩ := separate_sound separate j i hj hi w v
      have apart : i≠j ∨ v≠w := by by_cases a : i=j <;> by_cases b : v=w <;> simp_all
      have d1 : disj (oneBase m) (4*m.callers.size) (oneBase n) (4*n.callers.size) := sep apart
      have d2 : disj (BWriteCall.digitBase i) 364 (oneBase n) (4*n.callers.size) := Or.inl (by dsimp [n]; omega)
      have f := frame_slice2 frame d1 d2
      change (y.state.drop (oneBase n)).take (4*n.callers.size)=CallMarker.store n.callers.size none
      rw [f]
      exact markers j hj w

#print axioms load_ready_step
end MarbleCore.WordReady

namespace MarbleCore.WordReady
open PriorArt Certificate
open MarbleCore.Marbly8Checked RAMDecoderBody CallerBody

theorem store_ready_step {l : Layout} {groups : Array RAMRegions.Group} {u b : Operand} {g y : Config}
    (separate : separateCheck l groups=true)
    (digits : Digits u b g) (reads : ReadMarkers groups g) (writes : WriteMarkers groups g)
    (r : Nat) (hr : r<488)
    (frame : ∀ k, k<l.ramBase+16*r ∨ l.ramBase+16*r+16≤k → y.state[k]?=g.state[k]?) :
    Digits u b y ∧ ReadMarkers groups y ∧ WriteMarkers groups y := by
  refine ⟨?_,?_,?_⟩
  · intro i hi
    have s := (separate_sound separate i i hi hi false false).1
    have f := CheckedRegion.slice_frame frame (Or.inl (show BWriteCall.digitBase i+364≤l.ramBase+16*r by omega))
    exact f.trans (digits i hi)
  · intro i hi side hs
    have s := read_separate_sound separate i side hi hs
    unfold readSeparate at s
    have sep : l.ramBase+16*r+16≤twoBase (BReadCall.group groups i) side := by omega
    have f := CheckedRegion.slice_frame frame (Or.inr sep)
      (width:=BReadCall.width (BReadCall.group groups i))
    exact f.trans (reads i hi side hs)
  · intro i hi v
    have s := (separate_sound separate i i hi hi v v).2.1
    have sep : l.ramBase+16*r+16≤oneBase (BWriteCall.group groups i v) := by omega
    have f := CheckedRegion.slice_frame frame (Or.inr sep)
      (width:=4*(BWriteCall.group groups i v).callers.size)
    exact f.trans (writes i hi v)

#print axioms store_ready_step
end MarbleCore.WordReady
