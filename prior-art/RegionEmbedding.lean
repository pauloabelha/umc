import ReadMux
import SerialTransferWord

/-! Relocate a verified local traversal into an arbitrary disjoint region
of a real larger circuit. States outside its site image are retained,
including an already-armed caller marker in another region. No runtime
lookup of the image function is used by the actual advance semantics. -/
namespace MarbleCore.RegionEmbedding
open PriorArt Certificate Common HierarchicalReceipt RippleSeries RippleMeter

structure Embedding (c global : Circuit) where
  site : Nat → Nat
  exit : Nat → Position
  injective : ∀ i j, i<c.sites.length → j<c.sites.length → site i=site j → i=j
  wires : ∀ i s, c.sites[i]?=some s →
    global.sites[site i]? = some ⟨s.component,
      s.wires.map (fun p => match p with | .inlet k q => .inlet (site k) q | .exit e => exit e)⟩

def position {c global : Circuit} (e : Embedding c global) : Position → Position
  | .inlet i p => .inlet (e.site i) p
  | .exit x => e.exit x

def region {c global : Circuit} (e : Embedding c global) (j : Nat) : Prop :=
  ∃ i, i<c.sites.length ∧ e.site i=j

def Matches {c global : Circuit} (e : Embedding c global) (s g : Config) : Prop :=
  g.pos = position e s.pos ∧ s.state.length=c.sites.length ∧
  ∀ i, i<c.sites.length → g.state[e.site i]?=s.state[i]?

def Frame {c global : Circuit} (e : Embedding c global) (before after : Config) : Prop :=
  ∀ j, ¬ region e j → after.state[j]?=before.state[j]?

theorem frame_trans {c global : Circuit} {e : Embedding c global} {a b d : Config}
    (h : Frame e a b) (k : Frame e b d) : Frame e a d :=
  fun j outside => (k j outside).trans (h j outside)

theorem step_lift {c global : Circuit} (e : Embedding c global) {s t g : Config}
    (matchS : Matches e s g) (walk : Certificate.advance c s = some t) :
    ∃ g', Certificate.advance global g = some g' ∧ Matches e t g' ∧ Frame e g g' := by
  rcases s with ⟨p,st⟩
  rcases g with ⟨q,gs⟩
  cases p with
  | exit z => simp [Certificate.advance] at walk
  | inlet i p =>
    rcases matchS with ⟨pos,len,bits⟩
    change q = .inlet (e.site i) p at pos
    subst q
    simp only [Certificate.advance] at walk
    cases hs : c.sites[i]? with
    | none => simp [hs] at walk
    | some site =>
      have ib : i<c.sites.length := (List.getElem?_eq_some_iff.mp hs).choose
      cases hb : st[i]? with
      | none => simp [hs,hb] at walk
      | some old =>
        cases hr : site.component.rows.find? (fun r => r.inlet == p && r.old == old) with
        | none => simp [hs,hb,hr] at walk
        | some row =>
          cases hw : site.wires[row.outlet]? with
          | none => simp [hs,hb,hr,hw] at walk
          | some dst =>
            simp [hs,hb,hr,hw] at walk
            subst t
            have wire := e.wires i site hs
            have gsbit := (bits i ib).trans hb
            have wmap : (site.wires.map (position e))[row.outlet]? = some (position e dst) := by
              simp [List.getElem?_map,hw]
            refine ⟨⟨position e dst,gs.set (e.site i) row.new⟩,?_,⟨rfl,by simpa using len,?_⟩,?_⟩
            · simp [Certificate.advance,wire,gsbit,hr,show (fun p => match p with
                | .inlet k q => Position.inlet (e.site k) q | .exit x => e.exit x) = position e from rfl,hw]
            · intro j jb
              by_cases eq : i=j
              · subst j
                have glen : e.site i < gs.length := (List.getElem?_eq_some_iff.mp gsbit).choose
                have slen : i < st.length := (List.getElem?_eq_some_iff.mp hb).choose
                rw [List.getElem?_set_self glen,List.getElem?_set_self slen]
              · have neq : e.site i ≠ e.site j := fun x => eq (e.injective i j ib jb x)
                rw [List.getElem?_set_ne neq,List.getElem?_set_ne eq]
                exact bits j jb
            · intro j outside
              have neq : e.site i ≠ j := fun x => outside ⟨i,ib,x⟩
              exact List.getElem?_set_ne neq

/-- Exact primitive metering, including the classification by inlet.
Local exits may map to real internal continuation in the larger graph. -/
theorem meter_lift {c global : Circuit} (e : Embedding c global) {n : Nat}
    {s g : Config} {r : Result} (matchS : Matches e s g)
    (walk : meter c n s = some r) :
    ∃ g', meter global n g = some ⟨g',r.ss,r.ls⟩ ∧
      Matches e r.finish g' ∧ Frame e g g' := by
  induction n generalizing s g r with
  | zero =>
    simp [meter] at walk
    subst r
    exact ⟨g,rfl,matchS,fun _ _ => rfl⟩
  | succ n ih =>
    rcases s with ⟨p,st⟩
    cases p with
    | exit z => simp [meter] at walk
    | inlet i p =>
      cases h : Certificate.advance c ⟨.inlet i p,st⟩ with
      | none => simp [meter,h,bind,Option.bind] at walk
      | some t =>
        cases k : meter c n t with
        | none => simp [meter,h,k,bind,Option.bind] at walk
        | some r' =>
          have eq : r=⟨r'.finish,r'.ss+(if p=0 then 1 else 0),r'.ls+(if p=1 then 1 else 0)⟩ := by
            simpa [meter,h,k,bind,Option.bind,pure] using walk.symm
          subst r
          obtain ⟨g',hg',mt,frame⟩ := step_lift e matchS h
          obtain ⟨g'',hg'',mf,frame'⟩ := ih mt k
          refine ⟨g'',?_,mf,frame_trans frame frame'⟩
          have gp : g.pos=.inlet (e.site i) p := matchS.1
          simp [meter,gp,hg',hg'',bind,Option.bind,pure]

#print axioms step_lift
#print axioms meter_lift
end MarbleCore.RegionEmbedding

namespace MarbleCore.RegionEmbedding
open PriorArt Certificate Common HierarchicalReceipt RippleSeries RippleMeter

/-- Every proper prefix of an actual metered traversal has its marble at
an inlet whose physical site belongs to the stated footprint. -/
def Visits (c : Circuit) (s : Config) (n : Nat) (allowed : Nat → Prop) : Prop :=
  ∀ j, j<n → ∃ t i p, run (Certificate.advance c) j s=some t ∧ t.pos=.inlet i p ∧ allowed i

theorem inlet_of_step {c : Circuit} {s t : Config} (h : Certificate.advance c s=some t) :
    ∃ i p, s.pos=.inlet i p ∧ i<c.sites.length := by
  rcases s with ⟨pos,st⟩
  cases pos with
  | exit e => simp [Certificate.advance] at h
  | inlet i p =>
    cases hs : c.sites[i]? with
    | none => simp [Certificate.advance,hs,bind,Option.bind] at h
    | some site => exact ⟨i,p,rfl,(List.getElem?_eq_some_iff.mp hs).choose⟩

theorem meter_prefix {c : Circuit} {n : Nat} {s : Config} {r : Result}
    (h : meter c n s=some r) (j : Nat) (lt : j<n) :
    ∃ t, meter c j s=some t ∧ ∃ i p, t.finish.pos=.inlet i p ∧ i<c.sites.length := by
  have full := MarbleCore.RegisterALUWord.meter_runs h
  obtain ⟨u,pre⟩ := run_prefix full (by omega : j≤n)
  obtain ⟨v,next⟩ := run_prefix full (by omega : j+1≤n)
  rw [run_append,pre] at next
  have step : Certificate.advance c u=some v := by
    cases z : Certificate.advance c u <;> simp [run,Option.bind,z] at next ⊢; exact next
  obtain ⟨i,p,hp,hi⟩ := inlet_of_step step
  obtain ⟨es,cap⟩ := MarbleCore.RegisterALUWord.capture_complete pre
  obtain ⟨rr,l⟩ := RegisterCell.capture_replays cap
  have met := MarbleCore.RegisterALUWord.meter_replay rr
  rw [l] at met
  exact ⟨_,met,i,p,hp,hi⟩

theorem meter_lift_visits {c global : Circuit} (e : Embedding c global) {n : Nat}
    {s g : Config} {r : Result} (matchS : Matches e s g)
    (walk : meter c n s = some r) : Visits global g n (region e) := by
  intro j hj
  obtain ⟨t,mt,i,p,pos,hi⟩ := meter_prefix walk j hj
  obtain ⟨g',run,matched,_⟩ := meter_lift e matchS mt
  refine ⟨g',e.site i,p,MarbleCore.RegisterALUWord.meter_runs run,?_,⟨i,hi,rfl⟩⟩
  rw [matched.1,pos]
  rfl

theorem visits_mono {c : Circuit} {s : Config} {n : Nat} {P Q : Nat → Prop}
    (h : Visits c s n P) (incl : ∀ i, P i → Q i) : Visits c s n Q := by
  intro j hj
  obtain ⟨t,i,p,run,pos,ok⟩ := h j hj
  exact ⟨t,i,p,run,pos,incl i ok⟩

theorem visits_append {c : Circuit} {s : Config} {a : Result} {n m : Nat}
    {P : Nat → Prop}
    (first : meter c n s=some a) (x : Visits c s n P) (y : Visits c a.finish m P) :
    Visits c s (n+m) P := by
  intro j lt
  by_cases h : j<n
  · exact x j h
  · obtain ⟨t,i,p,pre,pos,ok⟩ := y (j-n) (by omega)
    have f := MarbleCore.RegisterALUWord.meter_runs first
    have rr : run (Certificate.advance c) j s=some t := by
      rw [show j=n+(j-n) by omega,run_append,f]
      exact pre
    exact ⟨t,i,p,rr,pos,ok⟩

#print axioms meter_lift_visits
#print axioms visits_append
end MarbleCore.RegionEmbedding
