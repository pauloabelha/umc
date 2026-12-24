import OperationalQuotient

/-!
# A word-level criterion for selective protection

The general tagged-witness theorem remains valid. Here the concrete
strict relation admits inert loops at every public label, and genuine
extra transitions are tagged only by their named destination. This
additional structure allows protected idle letters to be deleted.
-/
namespace PriorArt.WordEndpoint
open Common Network SelectiveResidual SelectiveOperational OperationalQuotient ChungCompatibility
variable {Site I O E J S : Type} [DecidableEq Site]

def blocked (protect : J → Bool) (a : Arc (J ⊕ E)) : Bool :=
  match a.2 with
  | .inl j => protect j
  | .inr _ => false

def strip (protect : J → Bool) (h : List (Arc (J ⊕ E))) :
    List (Arc (J ⊕ E)) := h.filter (fun a => !blocked protect a)

def ordinary (c : Circuit Site I O E S) (entry : J → Site × I) (protect : J → Bool) :=
  WithExtra (strict c entry) (extra c entry) protect

theorem blocked_idle (c : Circuit Site I O E S) (entry : J → Site × I)
    (protect : J → Bool) (s t : Site → S) (a : Arc (J ⊕ E))
    (hit : blocked protect a = true)
    (step : ordinary c entry protect s a t) : idle s a t := by
  rcases step with (h | ⟨o,e,_⟩) | ⟨j,p,e,_⟩
  · exact h
  · simp [blocked,e] at hit
  · simp [blocked,e,p] at hit

theorem strip_survivor (c : Circuit Site I O E S) (entry : J → Site × I)
    (protect : J → Bool) (s : Site → S) (h : List (Arc (J ⊕ E)))
    (legal : Legal (ordinary c entry protect) s h) :
    Legal (ordinary c entry (fun _ => false)) s (strip protect h) ∧
      (∀ a ∈ h, blocked protect a=true → a.1=a.2) := by
  induction h generalizing s with
  | nil => exact ⟨trivial,by simp⟩
  | cons a h ih =>
    obtain ⟨t,step,tail⟩ := legal
    obtain ⟨witness,loops⟩ := ih t tail
    cases b : blocked protect a with
    | true =>
      obtain ⟨loop,eq⟩ := blocked_idle c entry protect s t a b step
      subst t
      refine ⟨by simpa [strip,b] using witness,?_⟩
      intro x mem hit
      rcases List.mem_cons.mp mem with rfl | mem
      · exact loop
      · exact loops x mem hit
    | false =>
      have st : ordinary c entry (fun _ => false) s a t := by
        rcases step with h | ⟨j,_,h⟩
        · exact Or.inl h
        · exact Or.inr ⟨j,rfl,h⟩
      refine ⟨?_,?_⟩
      · simpa [strip,b] using (show Legal (ordinary c entry (fun _ => false)) s (a::strip protect h) from ⟨t,st,witness⟩)
      · intro x mem hit
        rcases List.mem_cons.mp mem with rfl | mem
        · rw [b] at hit; cases hit
        · exact loops x mem hit

theorem strip_open (protect : J → Bool) (h : List (Arc (J ⊕ E))) :
    ∀ a ∈ strip protect h, blocked protect a=false := by
  intro a mem
  have e := (List.mem_filter.mp mem).2
  simpa using e

theorem insert_idles (c : Circuit Site I O E S) (entry : J → Site × I)
    (protect : J → Bool) (s : Site → S) (h : List (Arc (J ⊕ E)))
    (loops : ∀ a ∈ h, blocked protect a=true → a.1=a.2)
    (legal : Legal (strict c entry) s (strip protect h)) :
    Legal (strict c entry) s h := by
  induction h generalizing s with
  | nil => trivial
  | cons a h ih =>
    have tailLoops : ∀ x ∈ h, blocked protect x=true → x.1=x.2 :=
      fun x mem hit => loops x (List.mem_cons.mpr (Or.inr mem)) hit
    cases b : blocked protect a with
    | true =>
      have tail : Legal (strict c entry) s (strip protect h) := by simpa [strip,b] using legal
      exact ⟨s,Or.inl ⟨loops a (by simp) b,rfl⟩,ih s tailLoops tail⟩
    | false =>
      have path : Legal (strict c entry) s (a::strip protect h) := by simpa [strip,b] using legal
      obtain ⟨t,st,tail⟩ := path
      exact ⟨t,st,ih t tailLoops tail⟩

theorem open_word_survives (c : Circuit Site I O E S) (entry : J → Site × I)
    (protect : J → Bool) (s : Site → S) (h : List (Arc (J ⊕ E)))
    (openWord : ∀ a ∈ h, blocked protect a=false)
    (legal : Legal (ordinary c entry (fun _ => false)) s h) :
    Legal (ordinary c entry protect) s h := by
  induction h generalizing s with
  | nil => trivial
  | cons a h ih =>
    obtain ⟨t,step,tail⟩ := legal
    have st : ordinary c entry protect s a t := by
      rcases step with h | ⟨j,_,eq,mv⟩
      · exact Or.inl h
      · have b := openWord a (by simp)
        simp [blocked,eq] at b
        exact Or.inr ⟨j,b,eq,mv⟩
    exact ⟨t,st,ih t (fun x mem => openWord x (List.mem_cons.mpr (Or.inr mem))) tail⟩

/-- Exact word-endpoint criterion. Idle letters may be deleted from
    counterexamples; choosing a witness per bad word therefore suffices
    in this concrete model when the quantifier ranges over all bad words. -/
theorem endpoint_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (protect : J → Bool) (s : Site → S) :
    (∀ h, Legal (ordinary c entry protect) s h ↔ Legal (strict c entry) s h) ↔
      ∀ h, Legal (ordinary c entry (fun _ => false)) s h →
      ¬ Legal (strict c entry) s h → ∃ a ∈ h, blocked protect a=true := by
  classical
  constructor
  · intro same h legal bad
    by_cases hit : ∃ a ∈ h, blocked protect a=true
    · exact hit
    · have op : ∀ a ∈ h, blocked protect a=false := by
        intro a mem
        cases e : blocked protect a
        · rfl
        · exact (hit ⟨a,mem,e⟩).elim
      exact (bad ((same h).mp (open_word_survives c entry protect s h op legal))).elim
  · intro hits h
    constructor
    · intro legal
      by_cases good : Legal (strict c entry) s h
      · exact good
      · obtain ⟨w,loops⟩ := strip_survivor c entry protect s h legal
        have bad : ¬ Legal (strict c entry) s (strip protect h) :=
          fun p => good (insert_idles c entry protect s h loops p)
        obtain ⟨a,mem,hit⟩ := hits _ w bad
        have e := strip_open protect h a mem
        rw [e] at hit
        cases hit
    · exact legal_mono (fun _ _ _ st => Or.inl st) s h

theorem tag_is_endpoint (c : Circuit Site I O E S) (entry : J → Site × I)
    (s : Site → S) (h : List (Arc (J ⊕ E))) (tags : List J)
    (path : Tagged (strict c entry) (extra c entry) s h tags) :
    ∀ j ∈ tags, ∃ a ∈ h, a.2=.inl j := by
  induction path with
  | nil => simp
  | strict step tail ih =>
    intro j mem
    obtain ⟨a,am,e⟩ := ih j mem
    exact ⟨a,List.mem_cons.mpr (Or.inr am),e⟩
  | extra step tail ih =>
    intro j mem
    rcases List.mem_cons.mp mem with rfl | mem
    · exact ⟨_,by simp,step.1⟩
    · obtain ⟨a,am,e⟩ := ih j mem
      exact ⟨a,List.mem_cons.mpr (Or.inr am),e⟩

/-- Arbitrarily chosen one witness per bad word suffices, as long as
    all bad words are represented. This is false for a single isolated
    bad word: the quantifier over all words is essential. -/
theorem representative_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (protect : J → Bool) (s : Site → S)
    (representative : List (Arc (J ⊕ E)) → List J)
    (valid : ∀ h, Legal (ordinary c entry (fun _ => false)) s h →
      ¬ Legal (strict c entry) s h → Tagged (strict c entry) (extra c entry) s h (representative h)) :
    (∀ h, Legal (ordinary c entry protect) s h ↔ Legal (strict c entry) s h) ↔
      ∀ h, Legal (ordinary c entry (fun _ => false)) s h →
      ¬ Legal (strict c entry) s h → ∃ j ∈ representative h, protect j=true := by
  classical
  constructor
  · intro good h w bad
    exact (fixed_mask_iff (strict c entry) (extra c entry) protect s).mp good
      h (representative h) (valid h w bad) bad
  · intro hit
    apply (endpoint_iff c entry protect s).mpr
    intro h w bad
    obtain ⟨j,mem,p⟩ := hit h w bad
    obtain ⟨a,am,e⟩ := tag_is_endpoint c entry s h (representative h) (valid h w bad) j mem
    exact ⟨a,am,by simp [blocked,e,p]⟩

section Quotient
variable [DecidableEq J]
theorem quotient_endpoint_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry) (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (protect : J → Bool) (r : J → S) (s : Site → S) :
    (∀ h, wrappedQuotient c entry protect r s h ↔ Legal (strict c entry) s h) ↔
      ∀ h, Legal (ordinary c entry (fun _ => false)) s h →
      ¬ Legal (strict c entry) s h → ∃ a ∈ h, blocked protect a=true := by
  refine Iff.trans ?_ (endpoint_iff c entry protect s)
  constructor
  · intro good h
    have eq := (wrapped_quotient_iff c entry inject outlet protect r s h).symm
    rw [actual_eq c entry inject protect r] at eq
    exact eq.trans (good h)
  · intro good h
    have eq := wrapped_quotient_iff c entry inject outlet protect r s h
    rw [actual_eq c entry inject protect r] at eq
    exact eq.trans (good h)

#print axioms quotient_endpoint_iff
end Quotient

#print axioms representative_iff
#print axioms endpoint_iff
end PriorArt.WordEndpoint
