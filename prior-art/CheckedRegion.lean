import RegionEmbedding
import Marbly8RAMProjection
import RegisterFlagLogic

/-! Concrete local-region certificates. Only fixed wires and supplied
exit destinations are checked; a local transition theorem then gives
all-state traversal with the untouched global frame. -/
namespace MarbleCore.CheckedRegion
open PriorArt Certificate Common HierarchicalReceipt RippleMeter
open RegionEmbedding

def shifted (base : Nat) (out : Nat → Position) : Position → Position
  | .inlet i p => .inlet (base+i) p
  | .exit e => out e

def check (c global : Circuit) (base : Nat) (out : Nat → Position) : Bool :=
  decide ((global.sites.drop base).take c.sites.length =
    c.sites.map (fun s => ⟨s.component,s.wires.map (shifted base out)⟩))

theorem sound {c global : Circuit} {base : Nat} {out : Nat → Position}
    (h : check c global base out = true) :
    ∃ e : Embedding c global, e.site = (base+·) ∧ e.exit = out := by
  refine ⟨⟨(base+·),out,by intro i j _ _ eq; change base+i=base+j at eq; omega,?_⟩,rfl,rfl⟩
  intro i s lookup
  have ib : i<c.sites.length := (List.getElem?_eq_some_iff.mp lookup).choose
  have eq := of_decide_eq_true h
  have z := congrArg (fun xs : List Site => xs[i]?) eq
  have ls : c.sites[i] = s := (List.getElem?_eq_some_iff.mp lookup).choose_spec
  simpa [ib,List.getElem?_drop,List.getElem?_map,ls] using z

theorem matched_slice {c global : Circuit} {e : Embedding c global} {base : Nat}
    (site : e.site=(base+·)) {s g : Config}
    (pos : g.pos=position e s.pos)
    (len : s.state.length=c.sites.length)
    (slice : (g.state.drop base).take c.sites.length=s.state) :
    Matches e s g := by
  refine ⟨pos,len,?_⟩
  intro i hi
  rw [site]
  have z := congrArg (fun l : List Nat => l[i]?) slice
  simp [hi,List.getElem?_drop] at z
  exact z

/-- Any checked concrete region executes the verified local meter on
the actual entire retained state, not an isolated virtual register. -/
theorem run {c global : Circuit} {base : Nat} {out : Nat → Position}
    {s g : Config} {r : Result} {n : Nat}
    (h : check c global base out = true)
    (pos : g.pos=shifted base out s.pos)
    (len : s.state.length=c.sites.length)
    (slice : (g.state.drop base).take c.sites.length=s.state)
    (localRun : meter c n s=some r) :
    ∃ g', meter global n g = some ⟨g',r.ss,r.ls⟩ ∧
      g'.pos=shifted base out r.finish.pos ∧
      (∀ i, i<c.sites.length → g'.state[base+i]?=r.finish.state[i]?) ∧
      (∀ j, j<base ∨ base+c.sites.length≤j → g'.state[j]?=g.state[j]?) := by
  obtain ⟨e,site,exit⟩ := sound h
  have po : position e = shifted base out := by funext p; cases p <;> simp [position,shifted,site,exit]
  have m := matched_slice site (by rwa [po]) len slice
  obtain ⟨g',meterG,mt,frame⟩ := meter_lift e m localRun
  refine ⟨g',meterG,by rw [←po]; exact mt.1,?_,?_⟩
  · intro i hi
    simpa [site] using mt.2.2 i hi
  · intro j hj
    apply frame j
    intro rg
    obtain ⟨i,hi,eq⟩ := rg
    rw [site] at eq
    change base+i=j at eq
    omega

#print axioms sound
#print axioms matched_slice
#print axioms run
end MarbleCore.CheckedRegion

namespace MarbleCore.CheckedRegion
open PriorArt Certificate Common HierarchicalReceipt RippleMeter

theorem slice_from_points {s : List Nat} {result : List Nat} {base len : Nat}
    (length : result.length=len) (points : ∀ i, i<len → s[base+i]?=result[i]?) :
    (s.drop base).take len = result := by
  apply List.ext_getElem?
  intro i
  by_cases hi : i<len
  · simpa [hi,List.getElem?_drop] using points i hi
  · have hn : result[i]?=none := List.getElem?_eq_none (by omega)
    simp [List.getElem?_take,hi,hn]

theorem slice_frame {before after : List Nat} {base len other width : Nat}
    (outside : ∀ j, j<base ∨ base+len≤j → after[j]?=before[j]?)
    (disjoint : other+width≤base ∨ base+len≤other) :
    (after.drop other).take width=(before.drop other).take width := by
  apply List.ext_getElem?
  intro i
  by_cases hi : i<width
  · have x : other+i<base ∨ base+len≤other+i := by omega
    simpa [hi,List.getElem?_drop] using outside (other+i) x
  · simp [List.getElem?_take,hi]

#print axioms slice_from_points
#print axioms slice_frame
end MarbleCore.CheckedRegion

namespace MarbleCore.CheckedRegion
open PriorArt Certificate Common HierarchicalReceipt RippleMeter
open RegionEmbedding

theorem run_visits {c global : Circuit} {base : Nat} {out : Nat → Position}
    {s g : Config} {r : Result} {n : Nat}
    (h : check c global base out = true)
    (pos : g.pos=shifted base out s.pos)
    (len : s.state.length=c.sites.length)
    (slice : (g.state.drop base).take c.sites.length=s.state)
    (localRun : meter c n s=some r) :
    Visits global g n (fun k => base≤k ∧ k<base+c.sites.length) := by
  obtain ⟨e,site,exit⟩ := sound h
  have po : position e = shifted base out := by funext p; cases p <;> simp [position,shifted,site,exit]
  have m := matched_slice site (by rwa [po]) len slice
  apply visits_mono (meter_lift_visits e m localRun)
  intro k h
  obtain ⟨i,hi,eq⟩ := h
  rw [site] at eq
  change base+i=k at eq
  omega

#print axioms run_visits
end MarbleCore.CheckedRegion
