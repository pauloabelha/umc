import LabelCutForward

/-! Fixed-start residual bounds from the completed-call reachable region.
    Independent of any gadget realization. -/
namespace PriorArt.ReachableResidual
open SelectiveResidual LabelCutForward
variable {State Label Entry : Type}

def SafeAt (strict ordinary : State → Label → State → Prop) (s : State) :=
  ∀ h, Legal ordinary s h ↔ Legal strict s h

theorem safety_successor {strict ordinary : State → Label → State → Prop}
    (func : Functional strict) (incl : Extends strict ordinary)
    (s t : State) (a : Label) (st : strict s a t)
    (good : SafeAt strict ordinary s) : SafeAt strict ordinary t := by
  intro h
  constructor
  · intro legal
    have pref : Legal ordinary s (a::h) := ⟨t,incl s a t st,legal⟩
    obtain ⟨u,su,tail⟩ := (good (a::h)).mp pref
    have eq := func s a t u st su
    rwa [eq]
  · exact legal_mono incl t h

inductive StrictReach (strict : State → Label → State → Prop) (root : State) : State → Prop where
  | root : StrictReach strict root root
  | step (reached : StrictReach strict root s) (st : strict s a t) :
      StrictReach strict root t

theorem safety_reachable {strict ordinary : State → Label → State → Prop}
    (func : Functional strict) (incl : Extends strict ordinary)
    (root t : State) (reach : StrictReach strict root t)
    (good : SafeAt strict ordinary root) : SafeAt strict ordinary t := by
  induction reach with
  | root => exact good
  | step reached st ih => exact safety_successor func incl _ _ _ st ih

theorem reachable_all_iff_uniform {strict ordinary : State → Label → State → Prop}
    (func : Functional strict) (incl : Extends strict ordinary)
    (root : State) (all : ∀ t, StrictReach strict root t) :
    SafeAt strict ordinary root ↔ ∀ s, SafeAt strict ordinary s :=
  ⟨fun good s => safety_reachable func incl root s (all s) good,fun h => h root⟩

def Forced (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (root : State) (j : Entry) :=
  ∃ s a t, StrictReach strict root s ∧ extra j s a t ∧
    ∃ h, Legal strict t h ∧ ¬ Legal strict s (a::h)

def Escapes (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (root : State) (j : Entry) :=
  ∃ s a t, StrictReach strict root s ∧ extra j s a t ∧ ¬ StrictReach strict root t

theorem forced_necessary (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (func : Functional strict)
    (root : State) (protect : Entry → Bool)
    (good : SafeAt strict (WithExtra strict extra protect) root) :
    ∀ j, Forced strict extra root j → protect j=true := by
  rintro j ⟨s,a,t,reach,st,h,tail,bad⟩
  have safe := safety_reachable func (fun _ _ _ x => Or.inl x) root s reach good
  cases p : protect j with
  | true => rfl
  | false =>
    have pref : Legal (WithExtra strict extra protect) s (a::h) :=
      ⟨t,Or.inr ⟨j,p,st⟩,legal_mono (fun _ _ _ x => Or.inl x) t h tail⟩
    exact (bad ((safe (a::h)).mp pref)).elim

theorem confined_sufficient (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (root : State)
    (protect : Entry → Bool)
    (allForced : ∀ j, Forced strict extra root j → protect j=true)
    (allEscapes : ∀ j, Escapes strict extra root j → protect j=true) :
    SafeAt strict (WithExtra strict extra protect) root := by
  classical
  have localSound (h : List Label) (s : State) (reach : StrictReach strict root s) :
      Legal (WithExtra strict extra protect) s h → Legal strict s h := by
    induction h generalizing s with
    | nil => exact id
    | cons a h ih =>
      rintro ⟨t,st,tail⟩
      rcases st with strictStep | ⟨j,p,ex⟩
      · exact ⟨t,strictStep,ih t (.step reach strictStep) tail⟩
      · have reachedT : StrictReach strict root t := by
          by_cases e : StrictReach strict root t
          · exact e
          · have contrad := allEscapes j ⟨s,a,t,reach,ex,e⟩
            rw [p] at contrad
            cases contrad
        have strictTail := ih t reachedT tail
        by_cases finish : Legal strict s (a::h)
        · exact finish
        · have contrad := allForced j ⟨s,a,t,reach,ex,h,strictTail,finish⟩
          rw [p] at contrad
          cases contrad
  intro h
  exact ⟨localSound h root .root,legal_mono (fun _ _ _ x => Or.inl x) root h⟩

def Confined (strict ordinary : State → Label → State → Prop) (root : State) :=
  ∀ t, StrictReach ordinary root t → StrictReach strict root t

theorem reach_mono' {strict ordinary : State → Label → State → Prop}
    (incl : Extends strict ordinary) {root t : State} (p : StrictReach strict root t) :
    StrictReach ordinary root t := by
  induction p with
  | root => exact .root
  | step p st ih => exact .step ih (incl _ _ _ st)

theorem confinement_iff (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (root : State) (protect : Entry → Bool) :
    Confined strict (WithExtra strict extra protect) root ↔
      ∀ j, Escapes strict extra root j → protect j=true := by
  constructor
  · rintro confined j ⟨s,a,t,p,st,bad⟩
    cases e : protect j with
    | true => rfl
    | false =>
      have path := reach_mono' (ordinary := WithExtra strict extra protect)
        (fun _ _ _ x => Or.inl x) p
      exact (bad (confined t (.step path (Or.inr ⟨j,e,st⟩)))).elim
  · intro covers t reach
    classical
    induction reach with
    | root => exact .root
    | step p st ih =>
      rename_i src letter dst
      rcases st with h | ⟨j,e,h⟩
      · exact .step ih h
      · by_cases reached : StrictReach strict root dst
        · exact reached
        · have impossible := covers j ⟨_,_,_,ih,h,reached⟩
          rw [e] at impossible
          cases impossible

/-- The forced labels plus labels leaving the strict-reachable region
    are jointly necessary and sufficient when both language safety
    and native retained-store confinement are required. -/
theorem safe_confined_iff (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (func : Functional strict)
    (root : State) (protect : Entry → Bool) :
    (SafeAt strict (WithExtra strict extra protect) root ∧
      Confined strict (WithExtra strict extra protect) root) ↔
      ∀ j, Forced strict extra root j ∨ Escapes strict extra root j → protect j=true := by
  constructor
  · rintro ⟨safe,confined⟩ j (forced | escapes)
    · exact forced_necessary strict extra func root protect safe j forced
    · exact (confinement_iff strict extra root protect).mp confined j escapes
  · intro covers
    have fd : ∀ j, Forced strict extra root j → protect j=true :=
      fun j h => covers j (Or.inl h)
    have ec : ∀ j, Escapes strict extra root j → protect j=true :=
      fun j h => covers j (Or.inr h)
    exact ⟨confined_sufficient strict extra root protect fd ec,(confinement_iff strict extra root protect).mpr ec⟩

#print axioms safe_confined_iff
#print axioms reachable_all_iff_uniform
#print axioms forced_necessary
#print axioms confined_sufficient
end PriorArt.ReachableResidual
