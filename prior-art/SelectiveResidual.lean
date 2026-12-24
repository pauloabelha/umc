import SelectiveInsulation

/-!
# Uniform-store safety as a local residual-language criterion

A strict relation has completed calls and inert observations. Ordinary
semantics adds possible genuine interrupted calls. All states are legal
starting stores. The theorem applies to any step relation: no determinism
or finiteness is used. The fixed-initial-store problem is different.
-/
namespace PriorArt.SelectiveResidual

variable {State Label : Type}

def Legal (step : State → Label → State → Prop) : State → List Label → Prop
  | _, [] => True
  | s, a::h => ∃ t, step s a t ∧ Legal step t h

def Extends (strict ordinary : State → Label → State → Prop) : Prop :=
  ∀ s a t, strict s a t → ordinary s a t

def ResidualSafe (strict ordinary : State → Label → State → Prop) : Prop :=
  ∀ s a t, ordinary s a t → ∀ h, Legal strict t h → Legal strict s (a::h)

theorem legal_mono {strict ordinary : State → Label → State → Prop}
    (incl : Extends strict ordinary) (s : State) (h : List Label) :
    Legal strict s h → Legal ordinary s h := by
  induction h generalizing s with
  | nil => exact id
  | cons a h ih =>
    rintro ⟨t,st,tail⟩
    exact ⟨t,incl s a t st,ih t tail⟩

theorem uniform_iff_residual {strict ordinary : State → Label → State → Prop}
    (incl : Extends strict ordinary) :
    (∀ s h, Legal ordinary s h ↔ Legal strict s h) ↔ ResidualSafe strict ordinary := by
  constructor
  · intro same s a t step h tail
    exact (same s (a::h)).mp ⟨t,step,legal_mono incl t h tail⟩
  · intro safe s h
    constructor
    · induction h generalizing s with
      | nil => exact id
      | cons a h ih =>
        rintro ⟨t,st,tail⟩
        exact safe s a t st h (ih t tail)
    · exact legal_mono incl s h

/-- Extra ordinary transitions are optional, tagged by their endpoint.
    In a concrete selective wrapper, the bridge must prove that
    protecting that endpoint removes precisely those extra transitions. -/
def WithExtra {Entry : Type} (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (protect : Entry → Bool) :
    State → Label → State → Prop :=
  fun s a t => strict s a t ∨ ∃ j, protect j=false ∧ extra j s a t

def Dangerous {Entry : Type} (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (j : Entry) : Prop :=
  ∃ s a t, extra j s a t ∧ ∃ h, Legal strict t h ∧ ¬ Legal strict s (a::h)

/-- For uniform correctness there is a unique least protection set:
    precisely the endpoints of locally residual-unsafe transitions.
    This abstract result does not assume that any given physical circuit
    realizes the WithExtra representation. -/
theorem uniform_mask_iff {Entry : Type}
    (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (protect : Entry → Bool) :
    (∀ s h, Legal (WithExtra strict extra protect) s h ↔ Legal strict s h) ↔
      ∀ j, Dangerous strict extra j → protect j=true := by
  rw [uniform_iff_residual (strict := strict) (ordinary := WithExtra strict extra protect) (fun _ _ _ x => Or.inl x)]
  constructor
  · intro safe j ⟨s,a,t,tr,h,tail,bad⟩
    cases p : protect j with
    | true => rfl
    | false =>
      exact (bad (safe s a t (Or.inr ⟨j,p,tr⟩) h tail)).elim
  · intro covered s a t st h tail
    rcases st with st | ⟨j,p,st⟩
    · exact ⟨t,st,tail⟩
    · classical
      by_cases good : Legal strict s (a::h)
      · exact good
      · have bad := good
        have e := covered j ⟨s,a,t,st,h,tail,bad⟩
        rw [p] at e
        cases e

noncomputable def leastUniform {Entry : Type}
    (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (j : Entry) : Bool := by
  classical
  exact if Dangerous strict extra j then true else false

theorem least_uniform_sound {Entry : Type}
    (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) :
    ∀ s h, Legal (WithExtra strict extra (leastUniform strict extra)) s h ↔ Legal strict s h := by
  classical
  apply (uniform_mask_iff strict extra _).mpr
  intro j hit
  simp [leastUniform,hit]

theorem least_uniform_subset {Entry : Type}
    (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop)
    (protect : Entry → Bool)
    (sound : ∀ s h, Legal (WithExtra strict extra protect) s h ↔ Legal strict s h) :
    ∀ j, leastUniform strict extra j = true → protect j = true := by
  classical
  intro j e
  have danger : Dangerous strict extra j := by simpa [leastUniform] using e
  exact (uniform_mask_iff strict extra protect).mp sound j danger

#print axioms least_uniform_sound
#print axioms least_uniform_subset

/-- Each occurrence of a genuine interrupted block keeps its endpoint
    tag. Strict blocks contribute no tags. Alternatives with the same
    public word remain distinct witnesses. -/
inductive Tagged {Entry : Type} (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) :
    State → List Label → List Entry → Prop where
  | nil (s) : Tagged strict extra s [] []
  | strict (step : strict s a t) (tail : Tagged strict extra t h tags) :
      Tagged strict extra s (a::h) tags
  | extra (step : extra j s a t) (tail : Tagged strict extra t h tags) :
      Tagged strict extra s (a::h) (j::tags)

theorem tagged_iff {Entry : Type}
    (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (protect : Entry → Bool)
    (s : State) (h : List Label) :
    Legal (WithExtra strict extra protect) s h ↔
      ∃ tags, Tagged strict extra s h tags ∧ ∀ j ∈ tags, protect j=false := by
  constructor
  · induction h generalizing s with
    | nil => intro _; exact ⟨[],.nil s,by simp⟩
    | cons a h ih =>
      rintro ⟨t,head,rest⟩
      obtain ⟨tags,path,openTags⟩ := ih t rest
      rcases head with st | ⟨j,p,st⟩
      · exact ⟨tags,.strict st path,openTags⟩
      · refine ⟨j::tags,.extra st path,?_⟩
        intro k mem
        rcases List.mem_cons.mp mem with rfl | mem
        · exact p
        · exact openTags k mem
  · rintro ⟨tags,path,openTags⟩
    induction path with
    | nil => trivial
    | strict st tail ih => exact ⟨_,Or.inl st,ih openTags⟩
    | extra st tail ih =>
      exact ⟨_,Or.inr ⟨_,openTags _ (by simp),st⟩,ih (fun k m => openTags k (List.mem_cons.mpr (Or.inr m)))⟩

/-- Fixed-store correctness is exactly hitting every bad witness,
    not selecting a representative witness for each rejected word. -/
theorem fixed_mask_iff {Entry : Type}
    (strict : State → Label → State → Prop)
    (extra : Entry → State → Label → State → Prop) (protect : Entry → Bool)
    (s : State) :
    (∀ h, Legal (WithExtra strict extra protect) s h ↔ Legal strict s h) ↔
      ∀ h tags, Tagged strict extra s h tags → ¬ Legal strict s h →
        ∃ j ∈ tags, protect j=true := by
  classical
  constructor
  · intro same h tags path bad
    by_cases existsProtected : ∃ j ∈ tags, protect j=true
    · exact existsProtected
    · have allopen : ∀ j ∈ tags, protect j=false := by
        intro j mem
        cases p : protect j with
        | false => rfl
        | true => exact (existsProtected ⟨j,mem,p⟩).elim
      exact (bad ((same h).mp ((tagged_iff strict extra protect s h).mpr ⟨tags,path,allopen⟩))).elim
  · intro hits h
    constructor
    · intro legal
      by_cases good : Legal strict s h
      · exact good
      · obtain ⟨tags,path,allopen⟩ := (tagged_iff strict extra protect s h).mp legal
        obtain ⟨j,mem,p⟩ := hits h tags path good
        have q := allopen j mem
        rw [p] at q
        cases q
    · exact legal_mono (fun _ _ _ x => Or.inl x) s h

#print axioms tagged_iff
#print axioms fixed_mask_iff
#print axioms uniform_iff_residual
#print axioms uniform_mask_iff
end PriorArt.SelectiveResidual
