import FrameAt
import RegisterALUWordNative

namespace MarbleCore.QuietSegment
open PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy RippleSeries RippleMeter
open FullImportCheck FrameAt OneBarrelReceiptAdapter

/-- Actual architecture observes no position in this physical component
region as a PC checkpoint. Every inlet, not just nominal public ones,
is checked. -/
def quietRegion (d : Compact) (base n : Nat) : Bool :=
  (List.range (2*n)).all (fun j => !(d.entries.contains (2*base+j)))

theorem advance_inlet_bound {c : Circuit} (shared : Shared c) {q t : Config}
    (h : Certificate.advance c q=some t) :
    ∃ i p, q.pos=.inlet i p ∧ i<c.sites.length ∧ p<2 := by
  rcases q with ⟨pos,st⟩
  cases pos with
  | exit e => simp [Certificate.advance] at h
  | inlet i p =>
    cases hs : c.sites[i]? with
    | none => simp [Certificate.advance,hs,bind,Option.bind] at h
    | some site =>
      cases hb : st[i]? with
      | none => simp [Certificate.advance,hs,hb,bind,Option.bind] at h
      | some old =>
        cases hr : site.component.rows.find? (fun r=>r.inlet==p && r.old==old) with
        | none => simp [Certificate.advance,hs,hb,hr,bind,Option.bind] at h
        | some row =>
          have prop := List.find?_some hr
          simp only [Bool.and_eq_true,beq_iff_eq] at prop
          have mem := List.mem_of_find?_eq_some hr
          rw [shared i site hs] at mem
          have bound : row.inlet<2 := by
            simp [sl] at mem
            rcases mem with h|h|h|h <;> subst row <;> decide
          exact ⟨i,p,rfl,(List.getElem?_eq_some_iff.mp hs).choose,by omega⟩

theorem meter_prefix_local {c : Circuit} (shared : Shared c) {n : Nat} {s : Config} {r : Result}
    (h : meter c n s=some r) (j : Nat) (lt : j<n) :
    ∃ t, meter c j s=some t ∧
      ∃ i p, t.finish.pos=.inlet i p ∧ i<c.sites.length ∧ p<2 := by
  have full := MarbleCore.RegisterALUWord.meter_runs h
  obtain ⟨u,pre⟩ := run_prefix full (by omega : j≤n)
  obtain ⟨v,next⟩ := run_prefix full (by omega : j+1≤n)
  rw [run_append,pre] at next
  have step : Certificate.advance c u=some v := by
    cases z : Certificate.advance c u <;> simp [run,Option.bind,z] at next ⊢; exact next
  obtain ⟨i,p,hp,hi,hp'⟩ := advance_inlet_bound shared step
  obtain ⟨es,cap⟩ := MarbleCore.RegisterALUWord.capture_complete pre
  obtain ⟨rr,l⟩ := RegisterCell.capture_replays cap
  have met := MarbleCore.RegisterALUWord.meter_replay rr
  rw [l] at met
  exact ⟨_,met,i,p,hp,hi,hp'⟩

/-- A finite metered segment with no architectural checkpoint at
any proper prefix, including its initial inlet. It can terminate at
another internal segment or at a real PC/HALT boundary. -/
structure Segment (d : Compact) (s : Config) (n : Nat) (r : Result) : Prop where
  metered : meter (decode d) n s=some r
  internal : ∀ j, j<n → ∃ t, run (Certificate.advance (decode d)) j s=some t ∧ checkpoint d t=false

theorem cut_segment {d : Compact} {base : Nat} {loc : Circuit} {out : Nat → Position}
    (shape : cutShape d base loc out=true) (quiet : quietRegion d base loc.sites.length=true)
    (shared : Shared loc) (left right : List Nat) (hlen : left.length=base)
    (s : Config) (r : Result) (localLen : s.state.length=loc.sites.length)
    (n : Nat) (h : meter loc n s=some r) :
    Segment d ⟨shiftPos base out s.pos,left++s.state++right⟩ n
      ⟨⟨shiftPos base out r.finish.pos,left++r.finish.state++right⟩,r.ss,r.ls⟩ := by
  refine ⟨cut_meter_frame shape left right hlen s r localLen n h,?_⟩
  intro j lt
  obtain ⟨t,met,i,p,hp,hi,hp'⟩ := meter_prefix_local shared h j lt
  have actual := cut_meter_frame shape left right hlen s t localLen j met
  have step := MarbleCore.RegisterALUWord.meter_runs actual
  refine ⟨_,step,?_⟩
  simp only [shiftPos,hp,checkpoint]
  change d.entries.contains (2*(base+i)+p)=false
  have jlt : 2*i+p<2*loc.sites.length := by omega
  have al := List.all_eq_true.mp quiet _ (List.mem_range.mpr jlt)
  simp only [Bool.not_eq_true'] at al
  rwa [show 2*(base+i)+p=2*base+(2*i+p) by omega]

theorem seg_append {d : Compact} {n m : Nat} {s : Config} {a b : Result}
    (x : Segment d s n a) (y : Segment d a.finish m b) :
    Segment d s (n+m) ⟨b.finish,a.ss+b.ss,a.ls+b.ls⟩ := by
  refine ⟨meter_append _ _ _ _ _ _ x.metered y.metered,?_⟩
  intro j lt
  by_cases h : j<n
  · exact x.internal j h
  · obtain ⟨t,pre,q⟩ := y.internal (j-n) (by omega)
    have first := MarbleCore.RegisterALUWord.meter_runs x.metered
    have rr : run (Certificate.advance (decode d)) j s=some t := by
      rw [show j=n+(j-n) by omega,run_append,first]
      exact pre
    exact ⟨t,rr,q⟩

theorem seg_first {d : Compact} {s : Config} {n : Nat} {r : Result}
    (h : Segment d s n r) (pos : n>0) (finish : checkpoint d r.finish=true) :
    FirstExit (Certificate.advance (decode d)) (fun s => checkpoint d s=true) s r.finish n := by
  refine ⟨pos,MarbleCore.RegisterALUWord.meter_runs h.metered,finish,?_⟩
  intro j _ lt
  obtain ⟨t,run,q⟩ := h.internal j lt
  exact ⟨t,run,by simpa using q⟩

#print axioms cut_segment
#print axioms seg_append
#print axioms seg_first
end MarbleCore.QuietSegment
