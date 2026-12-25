import ROMReader
import FullImportCheck

namespace MarbleCore.FrameAt
open PriorArt Certificate HierarchicalReceipt Common RippleSeries RippleMeter ROMReader
open FullImportCheck

def frameGraph (pre post : List Site) (localGraph : Circuit) (out : Nat → Position) (exits : Nat) : Circuit :=
  ⟨pre ++ localGraph.sites.map (shifted pre.length out) ++ post,exits⟩
def frameConfig (base : Nat) (out : Nat → Position) (left right : List Nat) (s : Config) : Config :=
  ⟨shiftPos base out s.pos,left++s.state++right⟩

/-- Frame arbitrary local circuit with all surrounding wires untouched.
Only the declared local external exits are redirected. -/
theorem framed_meter (pre post : List Site) (localGraph : Circuit) (out : Nat → Position) (exits : Nat)
    (left right : List Nat) (len : left.length=pre.length) (n : Nat) (s : Config) (r : Result)
    (localLen : s.state.length=localGraph.sites.length)
    (h : meter localGraph n s=some r) :
    meter (frameGraph pre post localGraph out exits) n (frameConfig pre.length out left right s)=
      some (liftResult (frameConfig pre.length out left right) r) := by
  let hi : Circuit := ⟨pre,exits⟩
  have low := low_meter hi localGraph out left len n s r h
  have frameLen : (liftLow hi out left s).state.length=(attach hi localGraph out).sites.length := by
    simp [hi,liftLow,attach,len,localLen]
  have z := append_raw_meter (attach hi localGraph out) post exits right n _ _ frameLen low
  simpa [frameGraph,frameConfig,appendRaw,attach,hi,liftHigh,liftLow,liftResult] using z

def cutShape (d : Compact) (base : Nat) (loc : Circuit) (out : Nat → Position) : Bool :=
  base+loc.sites.length≤d.siteCount &&
  decide (((decode d).sites.drop base).take loc.sites.length = loc.sites.map (shifted base out))

theorem cut_shape_sound {d : Compact} {base : Nat} {loc : Circuit} {out : Nat → Position}
    (h : cutShape d base loc out=true) :
    decode d=frameGraph ((decode d).sites.take base) ((decode d).sites.drop (base+loc.sites.length))
      loc out (decode d).exitCount := by
  simp only [cutShape,Bool.and_eq_true,decide_eq_true_eq] at h
  have cn : (decode d).sites.length=d.siteCount := by simp [decode]
  let pre := (decode d).sites.take base
  let post := (decode d).sites.drop (base+loc.sites.length)
  have hp : pre.length=base := by simp [pre,cn,Nat.min_eq_left (by omega : base≤d.siteCount)]
  have eq : (decode d).sites = pre ++ ((decode d).sites.drop base).take loc.sites.length ++ post := by
    rw [List.append_assoc]
    change _ = (decode d).sites.take base ++ (((decode d).sites.drop base).take loc.sites.length ++ _)
    dsimp [post]
    rw [← List.drop_drop,List.take_append_drop,List.take_append_drop]
  have heq := eq.trans (by rw [h.2])
  change _=frameGraph pre post loc out _
  simp [frameGraph,hp]
  cases hd : decode d with
  | mk sites exits =>
    simp only [Circuit.mk.injEq,and_true]
    simpa [hd,List.append_assoc] using heq

/-- A state-side slice is the only required local precondition.
The endpoint is explicitly assembled from the untouched prefix/suffix
and the local resulting state, not an oracle. -/
theorem cut_meter {d : Compact} {base : Nat} {loc : Circuit} {out : Nat → Position}
    (shape : cutShape d base loc out=true) (state : List Nat)
    (len : state.length=(decode d).sites.length) (s : Config) (r : Result)
    (localLen : s.state.length=loc.sites.length)
    (data : (state.drop base).take loc.sites.length=s.state)
    (n : Nat) (h : meter loc n s=some r) :
    meter (decode d) n ⟨shiftPos base out s.pos,state⟩ =
      some ⟨⟨shiftPos base out r.finish.pos,
        state.take base++r.finish.state++state.drop (base+loc.sites.length)⟩,r.ss,r.ls⟩ := by
  have bounds := shape
  simp only [cutShape,Bool.and_eq_true,decide_eq_true_eq] at bounds
  have cn : (decode d).sites.length=d.siteCount := by simp [decode]
  have baseBound : base≤d.siteCount := by have := bounds.1; omega
  let pre := (decode d).sites.take base
  let left := state.take base
  have pp : pre.length=base := by simp [pre,cn,Nat.min_eq_left baseBound]
  have ll : left.length=base := by simp [left,len,cn,Nat.min_eq_left baseBound]
  have z := framed_meter pre ((decode d).sites.drop (base+loc.sites.length)) loc out
    (decode d).exitCount left (state.drop (base+loc.sites.length)) (by omega) n s r localLen h
  rw [←cut_shape_sound shape] at z
  have eq : state=left++s.state++state.drop (base+loc.sites.length) := by
    rw [List.append_assoc,←data]
    change _=state.take base++((state.drop base).take loc.sites.length++_)
    rw [←List.drop_drop,List.take_append_drop,List.take_append_drop]
  simpa only [frameConfig,pp,liftResult,←eq,left] using z

theorem cut_meter_frame {d : Compact} {base : Nat} {loc : Circuit} {out : Nat → Position}
    (shape : cutShape d base loc out=true) (left right : List Nat) (hlen : left.length=base)
    (s : Config) (r : Result) (localLen : s.state.length=loc.sites.length)
    (n : Nat) (h : meter loc n s=some r) :
    meter (decode d) n ⟨shiftPos base out s.pos,left++s.state++right⟩ =
      some ⟨⟨shiftPos base out r.finish.pos,left++r.finish.state++right⟩,r.ss,r.ls⟩ := by
  have bounds := shape
  simp only [cutShape,Bool.and_eq_true,decide_eq_true_eq] at bounds
  have cn : (decode d).sites.length=d.siteCount := by simp [decode]
  have baseBound : base≤d.siteCount := by have := bounds.1; omega
  let pre := (decode d).sites.take base
  have pp : pre.length=base := by simp [pre,cn,Nat.min_eq_left baseBound]
  have z := framed_meter pre ((decode d).sites.drop (base+loc.sites.length)) loc out
    (decode d).exitCount left right (by omega) n s r localLen h
  rw [←cut_shape_sound shape] at z
  simpa only [frameConfig,pp,liftResult] using z

#print axioms cut_meter_frame
#print axioms framed_meter
#print axioms cut_shape_sound
#print axioms cut_meter
end MarbleCore.FrameAt
