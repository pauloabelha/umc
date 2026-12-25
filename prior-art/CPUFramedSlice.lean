import ROMReader
import Marbly8Checked
import CPUCheckpointSegment

/-! Generic literal contiguous subcircuit projection. Supports actual
    caller-bank phases and disjoint local data cells with *arbitrary*
    prefix/suffix state (including other active marker banks). -/
namespace MarbleCore.CPUFramedSlice
open PriorArt Certificate Common RippleSeries RippleMeter
  FullImportCheck MarbleCore.ROMReader

def framed (pre post : List Site) (localGraph : Circuit) (out : Nat → Position)
    (exits : Nat) : Circuit :=
  ⟨pre ++ localGraph.sites.map (shifted pre.length out) ++ post,exits⟩

def lift (base : Nat) (out : Nat → Position) (left right : List Nat) (q : Config) : Config :=
  ⟨shiftPos base out q.pos,left ++ q.state ++ right⟩

theorem lift_meter (pre post : List Site) (localGraph : Circuit) (out : Nat → Position)
    (exits : Nat) (left right : List Nat) (len : left.length=pre.length)
    (q : Config) (r : Result) (qlen : q.state.length=localGraph.sites.length)
    (n : Nat) (h : meter localGraph n q = some r) :
    meter (framed pre post localGraph out exits) n (lift pre.length out left right q) =
      some (liftResult (lift pre.length out left right) r) := by
  let hi : Circuit := ⟨pre,exits⟩
  have low := low_meter hi localGraph out left len n q r h
  have frameLen : (liftLow hi out left q).state.length=(attach hi localGraph out).sites.length := by
    simp [hi,liftLow,attach,len,qlen]
  have z := append_raw_meter (attach hi localGraph out) post exits right n _ _ frameLen low
  simpa [framed,appendRaw,attach,hi,lift,liftHigh,liftLow,liftResult] using z

/-- Exact wire comparison with actual decoded graph; all boundary
    continuations are explicit and are not interpreted by the runtime. -/
def shapeCheck (d : Compact) (base : Nat) (g : Circuit) (out : Nat → Position) : Bool :=
  base+g.sites.length≤d.siteCount &&
  decide (((decode d).sites.drop base).take g.sites.length =
    g.sites.map (shifted base out))

def SliceAt (c : Circuit) (state : List Nat) (base : Nat) (g : Circuit)
    (out : Nat → Position) (stored : List Nat) : Prop :=
  ∃ pre post left right, pre.length=base ∧ left.length=base ∧
    c=framed pre post g out c.exitCount ∧ state=left++stored++right

theorem slice_shape_sound {d : Compact} {base : Nat} {g : Circuit}
    {out : Nat → Position} (h : shapeCheck d base g out=true)
    {state stored : List Nat} (len : state.length=(decode d).sites.length)
    (rd : (state.drop base).take g.sites.length=stored) :
    SliceAt (decode d) state base g out stored := by
  simp only [shapeCheck,Bool.and_eq_true,decide_eq_true_eq] at h
  have cn : (decode d).sites.length=d.siteCount := by simp [decode]
  let pre := (decode d).sites.take base
  let post := (decode d).sites.drop (base+g.sites.length)
  let left := state.take base
  let right := state.drop (base+g.sites.length)
  refine ⟨pre,post,left,right,?_,?_,?_,?_⟩
  · simp [pre,cn,Nat.min_eq_left (by omega : base≤d.siteCount)]
  · simp [left,len,cn,Nat.min_eq_left (by omega : base≤d.siteCount)]
  · have hp : pre.length=base := by simp [pre,cn,Nat.min_eq_left (by omega : base≤d.siteCount)]
    have eq : (decode d).sites =
        pre ++ ((decode d).sites.drop base).take g.sites.length ++ post := by
      rw [List.append_assoc]
      change _ = (decode d).sites.take base ++ (((decode d).sites.drop base).take g.sites.length ++ _)
      dsimp [post]
      rw [← List.drop_drop]
      exact (by rw [List.take_append_drop,List.take_append_drop])
    have heq := eq.trans (by rw [h.2])
    simp [framed,hp]
    cases hd : decode d with
    | mk sites exits =>
      simp only [Circuit.mk.injEq,and_true]
      simpa [hd,List.append_assoc] using heq
  · have eq : state=left++(state.drop base).take g.sites.length++right := by
      rw [List.append_assoc]
      change _ = state.take base ++ (((state.drop base).take g.sites.length) ++ _)
      dsimp [right]
      rw [←List.drop_drop]
      exact (by rw [List.take_append_drop,List.take_append_drop])
    exact eq.trans (by rw [rd])

def replace (state : List Nat) (base len : Nat) (new : List Nat) : List Nat :=
  state.take base ++ new ++ state.drop (base+len)

theorem slice_meter {d : Compact} {base : Nat} {g : Circuit} {out : Nat → Position}
    (shape : shapeCheck d base g out=true) {state : List Nat} (len : state.length=(decode d).sites.length)
    {old new : List Nat} (reading : (state.drop base).take g.sites.length=old)
    (oldLen : old.length=g.sites.length) {p : Position} {e n ns nl : Nat}
    (h : meter g n ⟨p,old⟩ = some ⟨⟨.exit e,new⟩,ns,nl⟩) :
    meter (decode d) n ⟨shiftPos base out p,state⟩ =
      some ⟨⟨out e,replace state base g.sites.length new⟩,ns,nl⟩ := by
  let left := state.take base
  let right := state.drop (base+g.sites.length)
  obtain ⟨pre,post,l,r,hp,hl,hc,hs⟩ := slice_shape_sound shape len reading
  have hleft : state.take base = l := by rw [hs,←hl,List.take_append_of_le_length (by simp)]; simp
  have hright : state.drop (base+g.sites.length) = r := by
    rw [hs,←hl,←oldLen]
    simp
  have z := lift_meter pre post g out (decode d).exitCount l r (by omega) ⟨p,old⟩ _ oldLen n h
  rw [hp,←hc] at z
  change meter (decode d) n ⟨shiftPos base out p,l++old++r⟩ =
    some ⟨⟨out e,l++new++r⟩,ns,nl⟩ at z
  rw [←hs] at z
  simpa [replace,hleft,hright] using z


/-- Explicitly retain the arbitrary surrounding state, a useful form
    when composing active marker phases in known physical order. -/
theorem slice_meter_explicit {d : Compact} {base : Nat} {g : Circuit}
    {out : Nat → Position} (shape : shapeCheck d base g out=true)
    {left right old new : List Nat} (leftLen : left.length=base)
    (oldLen : old.length=g.sites.length)
    (len : (left++old++right).length=(decode d).sites.length)
    {p : Position} {e n ns nl : Nat}
    (h : meter g n ⟨p,old⟩=some ⟨⟨.exit e,new⟩,ns,nl⟩) :
    meter (decode d) n ⟨shiftPos base out p,left++old++right⟩ =
      some ⟨⟨out e,left++new++right⟩,ns,nl⟩ := by
  have reading : ((left++old++right).drop base).take g.sites.length=old := by
    rw [←leftLen,←oldLen,List.append_assoc]
    simp
  have z := slice_meter shape len reading oldLen h
  have rep : replace (left++old++right) base g.sites.length new=left++new++right := by
    unfold replace
    rw [←leftLen,←oldLen]
    simp
  rw [rep] at z
  exact z

#print axioms slice_meter_explicit
#print axioms lift_meter
#print axioms slice_shape_sound
#print axioms slice_meter
end MarbleCore.CPUFramedSlice
