import LabelCutForward
import LabelCutNetwork

/-! The graph reduction is instantiated at actual ordinary quotient
    languages, with strict determinism derived from completed calls. -/
namespace PriorArt.LabelCutQuotient
open Common Network IOLanguage BoundaryInsulation SelectiveResidual SelectiveOperational OperationalQuotient
open LabelCutForward
variable {Site I O E J S : Type} [DecidableEq Site] [DecidableEq J]

omit [DecidableEq J] in
theorem strict_functional (c : Circuit Site I O E S) (entry : J → Site × I) :
    Functional (strict c entry) := by
  intro s a t u h g
  rcases (strict_step_iff c entry s t a).mp h with ⟨eq,st⟩ | ⟨j,o,rfl,ht⟩
  · rcases (strict_step_iff c entry s u a).mp g with ⟨_,su⟩ | ⟨j,o,rfl,hu⟩
    · exact st.symm.trans su
    · cases eq
  · rcases (strict_step_iff c entry s u (.inl j,.inr o)).mp g with ⟨eq,su⟩ | ⟨k,p,eq,hu⟩
    · cases eq
    · have hj : j=k := Sum.inl.inj (congrArg Prod.fst eq)
      have ho : o=p := Sum.inr.inj (congrArg Prod.snd eq)
      subst k; subst p
      exact congrArg Prod.snd (Option.some.inj (ht.symm.trans hu))

/-- The ordinary language of a concrete wrapped circuit equals its
    original decorated completed-call language iff the compressed
    colour-labelled product has no source-to-failure path. -/
theorem quotient_iff_label_cut (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (protect : J → Bool) (r : J → S) (s : Site → S) :
    (∀ h, wrappedQuotient c entry protect r s h ↔
      ∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) s calls) ↔
      ¬ Reach (cutEdge (edge (strict c entry) (extra c entry)) protect) (start s) none := by
  refine Iff.trans ?_ (safe_iff_label_cut (extra := extra c entry) (strict_functional c entry) protect s)
  constructor
  · intro good h
    have obs := (wrapped_quotient_iff c entry inject outlet protect r s h).symm
    rw [actual_eq c entry inject protect r] at obs
    exact obs.trans ((good h).trans (strict_legal_iff c entry s h).symm)
  · intro good h
    have obs := wrapped_quotient_iff c entry inject outlet protect r s h
    rw [actual_eq c entry inject protect r] at obs
    exact obs.trans ((good h).trans (strict_legal_iff c entry s h))

theorem bounded_quotient_counterexample (c : Circuit Site I O E S)
    (entry : J → Site × I) (inject : Function.Injective entry)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (protect : J → Bool) (r : J → S) (s : Site → S)
    (stores : List (Site → S)) (cover : ∀ t, t ∈ stores)
    (notSafe : ¬ ∀ h, wrappedQuotient c entry protect r s h ↔
      ∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) s calls) :
    ∃ h, h.length ≤ stores.length * stores.length ∧
      wrappedQuotient c entry protect r s h ∧
      ¬ (∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) s calls) := by
  classical
  have badcut := fun cut => notSafe ((quotient_iff_label_cut c entry inject outlet protect r s).mpr cut)
  have reach : Reach (cutEdge (edge (strict c entry) (extra c entry)) protect) (start s) none :=
    Classical.byContradiction badcut
  have fullPath := compression_expands _ protect reach
  obtain ⟨h,bound,legal,bad⟩ := bounded_bad_witness (strict_functional c entry) stores cover protect s fullPath
  have obs := wrapped_quotient_iff c entry inject outlet protect r s h
  rw [actual_eq c entry inject protect r] at obs
  exact ⟨h,bound,obs.mpr legal,fun complete => bad ((strict_legal_iff c entry s h).mpr complete)⟩

section Reverse
open LabelCutNative LabelCutNetwork
variable {V C : Type} [DecidableEq V] [DecidableEq C]

theorem all_graph_strict_languages_equal (g : Graph V C)
    (s t : Unit → Store g.degree) (h : List (Letter C)) :
    (∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden (circuit g) entry) s calls) ↔
    (∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden (circuit g) entry) t calls) := by
  have same (q : Unit → Store g.degree) :
      (∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden (circuit g) entry) q calls) ↔
      ∀ l ∈ h, Allowed l := by
    rw [← strict_legal_iff,← all_const g q]
    exact (legal_iff g (Strict g) _ (fun s l t=>strict_iff g s t l) _ _).trans (strict_words g _ _)
  exact (same s).trans (same t).symm

theorem every_graph_call_two_visits (g : Graph V C) (s : Unit → Store g.degree) (i : C) :
    ∃ n t, 0<n ∧ n≤2 ∧
      run (advance (circuit g)) n (DirectedWiring.entryState entry i s) = some ⟨.exit (),t⟩ := by
  obtain ⟨n,t,hp,hb,h⟩ := completes_in_two g i (s ())
  refine ⟨n,constStore g t,hp,hb,?_⟩
  rw [← all_const g s]
  change run (advance (circuit g)) n (config g (.inl i,s ())) = some (config g (.inr (),t))
  rw [operational_run g n _,h]
  rfl

#print axioms all_graph_strict_languages_equal
#print axioms every_graph_call_two_visits
end Reverse

#print axioms bounded_quotient_counterexample
#print axioms quotient_iff_label_cut
end PriorArt.LabelCutQuotient
