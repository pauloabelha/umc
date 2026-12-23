import DirectedWiring

/-!
# A directed language-only tensor and contraction
The executor does not appear in the definition of the tensor,
projection of local histories, or directed route blocks. The theorem
below identifies their language with operational hiding.
-/
namespace PriorArt.LanguageTensor
open Common Network IOLanguage DirectedWiring

structure Visit (Site I O : Type) where
  site : Site
  input : I
  output : O

variable {Site I O E J S : Type} [DecidableEq Site]

def project (site : Site) : List (Visit Site I O) → History I O
  | [] => []
  | v::xs => if v.site = site then (v.input,v.output)::project site xs else project site xs

theorem project_append (site : Site) (xs ys : List (Visit Site I O)) :
    project site (xs++ys) = project site xs ++ project site ys := by
  induction xs with
  | nil => rfl
  | cons v xs ih =>
    by_cases h : v.site = site <;> simp [project,h,ih]

/-- Independent product of initialized directed languages. Each tag
    belongs to exactly one factor; arbitrary interleavings are permitted
    before the directed wire restriction. -/
def tensor (l : Site → Language I O) (xs : List (Visit Site I O)) : Prop :=
  ∀ site, (l site).legal (project site xs)

/-- A route is a finite sequence of actual named local traversals.
    It follows fixed wires, starts at the supplied inlet and stops at
    the first exposed exit. No branch choice or self-loop is inserted. -/
inductive Routed (wire : Site → O → Network.Position Site I E) :
    Network.Position Site I E → List (Visit Site I O) → E → Prop where
  | done (out : E) : Routed wire (.exit out) [] out
  | more (site : Site) (p : I) (o : O) (tail :
      Routed wire (wire site o) xs out) :
      Routed wire (.inlet site p) (⟨site,p,o⟩::xs) out

/-- State-refining form of the independent tensor: each local projection
    is a complete native component history between specified retained
    states. -/
def stores (c : Circuit Site I O E S) (s t : Site → S)
    (xs : List (Visit Site I O)) : Prop :=
  ∀ site, trace (c.component site) (s site) (project site xs) (t site)

/-- Local histories for a first event can be split into the actual
    visited site's transition and the residual local histories while
    leaving every other site unchanged. -/
theorem stores_cons (c : Circuit Site I O E S) (s t : Site → S)
    (i : Site) (p : I) (o : O) (xs : List (Visit Site I O)) :
    stores c s t (⟨i,p,o⟩::xs) ↔
      ∃ new, (c.component i).cross p (s i) = some (o,new) ∧
        stores c (Network.update s i new) t xs := by
  constructor
  · intro h
    have first := h i
    simp only [project] at first
    obtain ⟨new,step,tail⟩ := first
    refine ⟨new,step,?_⟩
    intro j
    by_cases eq : j = i
    · subst j; simpa using tail
    · have localPath := h j
      have ne : i ≠ j := Ne.symm eq
      simp only [project,if_neg ne] at localPath
      simpa [Network.update,eq] using localPath
  · rintro ⟨new,step,h⟩ j
    by_cases eq : j = i
    · subst j
      have tail := h i
      simp only [Network.update_at] at tail
      simp only [project]
      exact ⟨new,step,tail⟩
    · have ne : i ≠ j := Ne.symm eq
      simpa [project,ne,Network.update,eq] using h j

theorem stores_nil (c : Circuit Site I O E S) (s t : Site → S) :
    stores c s t [] ↔ s=t := by
  constructor
  · intro h; funext j; exact h j
  · intro h; subst t; intro j; rfl

/-- The tensor of local traces and the deterministic route constraint
    exactly characterize the complete flat operational path; length counts
    actual component transitions at this circuit level. -/
theorem routed_run (c : Circuit Site I O E S) (pos : Network.Position Site I E)
    (s t : Site → S) (xs : List (Visit Site I O)) (out : E) :
    (Routed c.wire pos xs out ∧ stores c s t xs) →
      run (Network.advance c) xs.length ⟨pos,s⟩ = some ⟨.exit out,t⟩ := by
  intro both
  induction both.1 generalizing s t with
  | done out =>
    have eq := (stores_nil c s t).mp both.2
    subst t
    rfl
  | more i p o tail ih =>
    obtain ⟨new,step,localPath⟩ := (stores_cons c s t i p o _).mp both.2
    have next := Network.cross_wire c s i p o new step
    have rest := ih (s := Network.update s i new) (t := t) ⟨tail,localPath⟩
    simp [run,next,rest]

/-- Reconstruction in the other direction: operational first-exit paths
    are sequences satisfying the independent local projections and wire
    adjacency. No successful step is invented by the abstraction. -/
theorem run_routed (c : Circuit Site I O E S) (pos : Network.Position Site I E)
    (s t : Site → S) (n : Nat) (out : E)
    (path : run (Network.advance c) n ⟨pos,s⟩ = some ⟨.exit out,t⟩) :
    ∃ xs : List (Visit Site I O), xs.length=n ∧ Routed c.wire pos xs out ∧
      stores c s t xs := by
  induction n generalizing pos s with
  | zero =>
    have eq := Option.some.inj path
    cases eq
    exact ⟨[],rfl,.done out,(stores_nil c t t).mpr rfl⟩
  | succ n ih =>
    cases pos with
    | exit e => simp [run,Network.advance] at path
    | inlet i p =>
      cases hc : (c.component i).cross p (s i) with
      | none => simp [run,Network.advance,hc] at path
      | some v =>
        rcases v with ⟨o,new⟩
        have hnext := Network.cross_wire c s i p o new hc
        have rest : run (Network.advance c) n
            ⟨c.wire i o,Network.update s i new⟩ = some ⟨.exit out,t⟩ := by
          simpa [run,hnext] using path
        obtain ⟨xs,len,route,localPath⟩ := ih _ _ rest
        exact ⟨⟨i,p,o⟩::xs,by simp [len],.more i p o route,
          (stores_cons c s t i p o xs).mpr ⟨new,hc,localPath⟩⟩

/-- Complete public history contraction; each external event is one
    finite connected route ending at its first exposed exit. Repeated
    calls are not confused with a single uninterrupted traversal. -/
inductive Expands (wire : Site → O → Network.Position Site I E)
    (entry : J → Site × I) : History J E → List (Visit Site I O) → Prop where
  | nil : Expands wire entry [] []
  | cons (input : J) (out : E) (route :
      Routed wire (.inlet (entry input).1 (entry input).2) segment out)
      (rest : Expands wire entry hist tail) :
        Expands wire entry ((input,out)::hist) (segment++tail)

/-- The language tensor followed by directed contraction and hiding,
    using only source-independent local languages and route labels. -/
def publicLanguage (wire : Site → O → Network.Position Site I E)
    (entry : J → Site × I) (l : Site → Language I O) (h : History J E) : Prop :=
  ∃ xs, Expands wire entry h xs ∧ tensor l xs

theorem stores_append (c : Circuit Site I O E S) (s t : Site → S)
    (xs ys : List (Visit Site I O)) :
    stores c s t (xs++ys) ↔ ∃ mid, stores c s mid xs ∧ stores c mid t ys := by
  classical
  constructor
  · intro h
    have chosen : ∀ j, ∃ m, trace (c.component j) (s j) (project j xs) m ∧
        trace (c.component j) m (project j ys) (t j) := by
      intro j
      apply (trace_split (c.component j) (s j) (t j) _ _).mp
      rw [← project_append]
      exact h j
    let mid : Site → S := fun j => Classical.choose (chosen j)
    exact ⟨mid,fun j => (Classical.choose_spec (chosen j)).1,
      fun j => (Classical.choose_spec (chosen j)).2⟩
  · rintro ⟨mid,h1,h2⟩ j
    rw [project_append]
    exact (trace_split (c.component j) (s j) (t j) _ _).mpr ⟨mid j,h1 j,h2 j⟩

/-- Composition theorem with final retained representations explicit.
    This strengthens successful-language equality to precise stores. -/
theorem hidden_trace_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (s t : Site → S) (h : History J E) :
    trace (hidden c entry) s h t ↔
      ∃ xs, Expands c.wire entry h xs ∧ stores c s t xs := by
  constructor
  · intro path
    induction h generalizing s with
    | nil =>
      have e : s=t := path
      exact ⟨[],.nil,(stores_nil c s t).mpr e⟩
    | cons ev rest ih =>
      rcases ev with ⟨i,o⟩
      obtain ⟨mid,step,tail⟩ := path
      obtain ⟨n,p⟩ := (hidden_iff c entry i s o mid).mp step
      obtain ⟨segment,_,route,localPath⟩ := run_routed c _ _ _ _ _ p
      obtain ⟨xs,expand,hst⟩ := ih mid tail
      exact ⟨segment++xs,.cons i o route expand,
        (stores_append c s t segment xs).mpr ⟨mid,localPath,hst⟩⟩
  · rintro ⟨xs,expand,localPath⟩
    induction expand generalizing s t with
    | nil => exact (stores_nil c s t).mp localPath
    | cons i o route tail ih =>
      obtain ⟨mid,before,after⟩ := (stores_append c s t _ _).mp localPath
      have actual := routed_run c _ s mid _ o ⟨route,before⟩
      have step := (hidden_iff c entry i s o mid).mpr ⟨_,actual⟩
      exact ⟨mid,step,ih mid t after⟩

/-- Language-only tensor/contraction equals the operational public
    behavior on all finite external histories. This is the bridge to
    Chung et al.'s Def. 3.10 language product, with strictly directed
    connections in place of their unrestricted quotient. -/
theorem public_language_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (s : Site → S) (h : History J E) :
    accepts (hidden c entry) s h ↔
      publicLanguage c.wire entry (fun j => behavior (c.component j) (s j)) h := by
  classical
  constructor
  · rintro ⟨t,path⟩
    obtain ⟨xs,expand,localPath⟩ := (hidden_trace_iff c entry s t h).mp path
    exact ⟨xs,expand,fun j => ⟨t j,localPath j⟩⟩
  · rintro ⟨xs,expand,legal⟩
    have existsLocal : ∀ j, ∃ t, trace (c.component j) (s j) (project j xs) t := legal
    let t : Site → S := fun j => Classical.choose (existsLocal j)
    have localPath : stores c s t xs := fun j => Classical.choose_spec (existsLocal j)
    exact ⟨t,(hidden_trace_iff c entry s t h).mpr ⟨xs,expand,localPath⟩⟩

#print axioms project_append
#print axioms stores_cons
#print axioms routed_run
#print axioms run_routed
#print axioms stores_append
#print axioms hidden_trace_iff
#print axioms public_language_iff
end PriorArt.LanguageTensor
