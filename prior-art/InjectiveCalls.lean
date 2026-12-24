import ReachableResidual
import LabelCutQuotient

/-!
When (exit, final store) determines the previous store at each entrance,
every actual self-return is inert. The fixed-start masks form a principal filter.
-/
namespace PriorArt.InjectiveCalls
open Common Network SelectiveOperational OperationalQuotient SelectiveResidual
  IOLanguage BoundaryInsulation ReachableResidual
variable {Site I O E P S : Type} [DecidableEq Site]
variable (c : Circuit Site I O E S) (entry : P → Site × I)

def Finishes := ∀ p s, ∃ o t, (DirectedWiring.hidden c entry).cross p s = some (o,t)
def Recovers := ∀ p, Function.Injective ((DirectedWiring.hidden c entry).cross p)

theorem self_return (total : Finishes c entry) (inj : Recovers c entry)
    {p : P} {s t : Site → S}
    (h : moved c entry s (.inl p,.inl p) t) : s = t := by
  obtain ⟨o,u,hc⟩ := total p t
  obtain ⟨m,fin⟩ := (DirectedWiring.hidden_iff _ _ _ _ _ _).mp hc
  obtain ⟨n,_,ret⟩ := h
  change run (advance c) n (DirectedWiring.entryState entry p s) =
    some (DirectedWiring.entryState entry p t) at ret
  apply inj p
  rw [hc,DirectedWiring.hidden_iff]
  exact ⟨n+m,by rw [run_append,ret]; exact fin⟩

/-- A target whose first component is different from the target entrance.
Starting at a terminal cannot produce a positive block. -/
def CrossAt (root : Site → S) (p : P) :=
  ∃ s b t, StrictReach (strict c entry) root s ∧
    moved c entry s (b,.inl p) t ∧ b ≠ .inl p

theorem least (total : Finishes c entry) (inj : Recovers c entry)
    (root : Site → S) (W : P → Bool) :
    SafeAt (strict c entry) (WithExtra (strict c entry) (extra c entry) W) root ↔
    ∀ p, CrossAt c entry root p → W p = true := by
  constructor
  · rintro ok p ⟨s,b,t,reach,mv,ne⟩
    apply forced_necessary _ _ (LabelCutQuotient.strict_functional c entry) _ W ok p
    refine ⟨s,(b,.inl p),t,reach,⟨rfl,mv⟩,[],trivial,?_⟩
    rintro ⟨u,hs,_⟩
    rcases hs with ⟨eq,_⟩ | ⟨o,eq,_⟩
    · exact ne eq
    · cases eq
  · intro covers
    have harmless {s a t p} (reach : StrictReach (strict c entry) root s)
        (ex : extra c entry p s a t) (op : W p = false) : strict c entry s a t := by
      obtain ⟨b,d⟩ := a
      obtain ⟨eq,mv⟩ := ex
      change d = .inl p at eq
      subst d
      by_cases e : b = .inl p
      · subst b
        exact Or.inl ⟨rfl,self_return c entry total inj mv⟩
      · have eq := covers p ⟨_,_,_,reach,mv,e⟩
        rw [eq] at op
        contradiction
    apply confined_sufficient
    · rintro p ⟨s,a,t,reach,ex,h,tail,bad⟩
      cases op : W p with
      | true => rfl
      | false => exact (bad ⟨t,harmless reach ex op,tail⟩).elim
    · rintro p ⟨s,a,t,reach,ex,no⟩
      cases op : W p with
      | true => rfl
      | false => exact (no (.step reach (harmless reach ex op))).elim

theorem quotient_least [DecidableEq P] (total : Finishes c entry) (inj : Recovers c entry)
    (names : Function.Injective entry) (outputs : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (root : Site → S) (W : P → Bool) (r : P → S) :
    (∀ h, wrappedQuotient c entry W r root h ↔
      ∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) root calls) ↔
    ∀ p, CrossAt c entry root p → W p = true := by
  rw [← least c entry total inj root W]
  have corr (h) := wrapped_quotient_iff c entry names outputs W r root h
  simp only [actual_eq c entry names] at corr
  unfold SafeAt
  simp only [corr,strict_legal_iff]

#print axioms quotient_least
end PriorArt.InjectiveCalls
