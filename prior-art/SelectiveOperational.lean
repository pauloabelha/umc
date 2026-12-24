import SelectiveResidual

/-!
# Selective operational observation

A positive traversal starts at one public entrance, follows primitive
steps, and ends at a named public location. A zero-work public idle is
separate. This layer connects the abstract residual criterion to literal
wrapper circuits; correspondence with the tagged contraction definition
requires a further lemma.
-/
namespace PriorArt.SelectiveOperational
open Common Network IOLanguage BoundaryWrapper SelectiveInsulation SelectiveResidual
variable {Site I O E J S : Type} [DecidableEq Site]

def publicPos (entry : J → Site × I) : J ⊕ E → Position Site I E
  | .inl j => .inlet (entry j).1 (entry j).2
  | .inr o => .exit o

def moved (c : Circuit Site I O E S) (entry : J → Site × I)
    (s : Site → S) (a : (J ⊕ E) × (J ⊕ E)) (t : Site → S) : Prop :=
  ∃ n, 0 < n ∧ run (advance c) n ⟨publicPos entry a.1,s⟩ =
    some ⟨publicPos entry a.2,t⟩

def idle (s : Site → S) (a : (J ⊕ E) × (J ⊕ E)) (t : Site → S) : Prop :=
  a.1=a.2 ∧ s=t

def strict (c : Circuit Site I O E S) (entry : J → Site × I) :
    (Site → S) → ((J ⊕ E) × (J ⊕ E)) → (Site → S) → Prop :=
  fun s a t => idle s a t ∨ ∃ o, a.2=.inr o ∧ moved c entry s a t

def extra (c : Circuit Site I O E S) (entry : J → Site × I) :
    J → (Site → S) → ((J ⊕ E) × (J ⊕ E)) → (Site → S) → Prop :=
  fun j s a t => a.2=.inl j ∧ moved c entry s a t

/-- This criterion is already instantiated on actual operational
    positive path blocks, not an assumed complete component. -/
theorem uniform_operational_mask_iff
    (c : Circuit Site I O E S) (entry : J → Site × I) (protect : J → Bool) :
    (∀ s h, Legal (WithExtra (strict c entry) (extra c entry) protect) s h ↔
      Legal (strict c entry) s h) ↔
      ∀ j, Dangerous (strict c entry) (extra c entry) j → protect j=true :=
  uniform_mask_iff _ _ _

section LiteralWrapper
variable [DecidableEq J]

omit [DecidableEq Site] [DecidableEq J] in
theorem wrap_target (entry : J → Site × I) (protect : J → Bool)
    (a : J ⊕ E) (hp : ∀ j, a = .inl j → protect j = false) :
    publicPos (selectedEntry protect entry) a = liftPos (publicPos entry a) := by
  cases a with
  | inl j => simp [publicPos,selectedEntry,hp j rfl,liftPos]
  | inr o => rfl

omit [DecidableEq Site] [DecidableEq J] in
theorem lift_pos_injective : Function.Injective
    (liftPos (Site := Site) (I := I) (E := E) (J := J)) := by
  intro x y h
  cases x <;> cases y <;> simp [liftPos] at h ⊢
  all_goals assumption

omit [DecidableEq Site] [DecidableEq J] in
theorem selected_pos_injective (entry : J → Site × I) (protect : J → Bool)
    (inject : Function.Injective entry) :
    Function.Injective (publicPos (E := E) (selectedEntry protect entry)) := by
  intro a b eq
  cases a <;> cases b
  · rename_i j k
    cases p : protect j <;> cases q : protect k <;>
      simp [publicPos,selectedEntry,p,q,wrapEntry] at eq
    · have e : entry j = entry k := Prod.ext eq.1 eq.2
      exact congrArg Sum.inl (inject e)
    · subst k
      rfl
  · simp [publicPos] at eq
  · simp [publicPos] at eq
  · simp [publicPos] at eq
    subst_vars
    rfl

omit [DecidableEq Site] [DecidableEq J] in
/-- Literal wrapper return targets can only be old positions. -/
theorem lifted_target_unprotected (entry : J → Site × I) (protect : J → Bool)
    (a : J ⊕ E) (pos : Position Site I E)
    (eq : liftPos pos = publicPos (selectedEntry protect entry) a) :
    ∀ j, a = .inl j → protect j = false := by
  intro j h
  subst a
  cases p : protect j with
  | false => rfl
  | true => cases pos <;> simp [liftPos,publicPos,selectedEntry,p,wrapEntry] at eq

omit [DecidableEq Site] [DecidableEq J] in
theorem lifted_store_injective (r : J → S) :
    Function.Injective (fun s : Site → S => liftStore s r) := by
  intro s t h
  funext x
  exact congrFun h (.inl x)

omit [DecidableEq Site] [DecidableEq J] in
theorem mapped_observation (entry : J → Site × I) (protect : J → Bool)
    (r : J → S) (a : J ⊕ E) (t : Site → S)
    (res : Option (Config Site I E S))
    (h : res.map (liftConfig r) =
      some ⟨publicPos (selectedEntry protect entry) a,liftStore t r⟩) :
    res = some ⟨publicPos entry a,t⟩ ∧
      (∀ j, a = .inl j → protect j = false) := by
  cases res with
  | none => simp at h
  | some q =>
    have e := Option.some.inj h
    have posEq := congrArg Config.position e
    have safe := lifted_target_unprotected entry protect a q.position posEq
    have p : q.position = publicPos entry a :=
      lift_pos_injective (posEq.trans (wrap_target entry protect a safe))
    have tEq : q.retained = t :=
      lifted_store_injective r (congrArg Config.retained e)
    cases q
    simp_all

omit [DecidableEq Site] [DecidableEq J] in
theorem public_pos_injective (entry : J → Site × I) (inject : Function.Injective entry) :
    Function.Injective (publicPos (E := E) entry) := by
  intro a b eq
  cases a <;> cases b <;> simp [publicPos] at eq ⊢
  exact inject (Prod.ext eq.1 eq.2)
  assumption

theorem selected_moved_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry) (protect : J → Bool)
    (s t : Site → S) (r : J → S) (a : (J ⊕ E) × (J ⊕ E)) :
    moved (wrap c entry) (selectedEntry protect entry) (liftStore s r) a (liftStore t r) ↔
      moved c entry s a t ∧ (∀ j, a.2=.inl j → protect j=false) := by
  rcases a with ⟨start,stop⟩
  cases start with
  | inr o =>
    constructor
    · rintro ⟨n,hn,h⟩
      cases n with
      | zero => omega
      | succ k => simp [publicPos,run,advance] at h
    · rintro ⟨⟨n,hn,h⟩,_⟩
      cases n with
      | zero => omega
      | succ k => simp [publicPos,run,advance] at h
  | inl j =>
    constructor
    · rintro ⟨n,hn,h⟩
      change run (advance (wrap c entry)) n
        (DirectedWiring.entryState (selectedEntry protect entry) j (liftStore s r)) =
          some ⟨publicPos (selectedEntry protect entry) stop,liftStore t r⟩ at h
      cases p : protect j with
      | false =>
        rw [unselected_entry c entry protect s r j p] at h
        obtain ⟨e,safe⟩ := mapped_observation entry protect r stop t _ h
        exact ⟨⟨n,hn,e⟩,safe⟩
      | true =>
        cases n with
        | zero => omega
        | succ k =>
          rw [show k+1 = k + (if protect j then 1 else 0) by simp [p],
              selected_run c entry protect s r j k] at h
          obtain ⟨e,safe⟩ := mapped_observation entry protect r stop t _ h
          have positive : 0 < k := by
            cases k with
            | zero =>
              have ep := congrArg Config.position (Option.some.inj e)
              have eq : (Sum.inl j : J ⊕ E) = stop :=
                public_pos_injective entry inject ep
              have f := safe j eq.symm
              simp [p] at f
            | succ v => omega
          exact ⟨⟨k,positive,e⟩,safe⟩
    · rintro ⟨⟨n,hn,h⟩,safe⟩
      refine ⟨n + (if protect j then 1 else 0),by omega,?_⟩
      change run (advance (wrap c entry)) (n + (if protect j then 1 else 0))
        (DirectedWiring.entryState (selectedEntry protect entry) j (liftStore s r)) =
          some ⟨publicPos (selectedEntry protect entry) stop,liftStore t r⟩
      rw [selected_run c entry protect s r j n]
      change run (advance c) n (DirectedWiring.entryState entry j s) =
        some ⟨publicPos entry stop,t⟩ at h
      rw [h,wrap_target entry protect stop safe]
      rfl

#print axioms selected_moved_iff
/-- Operational public observation on the literal selectively exposed
    wrapper circuit, pulled back along the original-store embedding. -/
def actual (c : Circuit Site I O E S) (entry : J → Site × I)
    (protect : J → Bool) (r : J → S)
    (s : Site → S) (a : (J ⊕ E) × (J ⊕ E)) (t : Site → S) : Prop :=
  idle s a t ∨ moved (wrap c entry) (selectedEntry protect entry)
    (liftStore s r) a (liftStore t r)

theorem actual_eq (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry) (protect : J → Bool) (r : J → S) :
    actual c entry protect r = WithExtra (strict c entry) (extra c entry) protect := by
  funext s a t
  apply propext
  unfold actual WithExtra
  rw [selected_moved_iff c entry inject protect s t r a]
  constructor
  · rintro (id | ⟨mv,safe⟩)
    · exact Or.inl (Or.inl id)
    · cases e : a.2 with
      | inr o => exact Or.inl (Or.inr ⟨o,e,mv⟩)
      | inl j => exact Or.inr ⟨j,safe j e,e,mv⟩
  · rintro ((id | ⟨o,e,mv⟩) | ⟨j,p,e,mv⟩)
    · exact Or.inl id
    · refine Or.inr ⟨mv,?_⟩
      intro j h
      rw [e] at h; cases h
    · refine Or.inr ⟨mv,?_⟩
      intro k h
      have eq := Sum.inl.inj (e.symm.trans h)
      subst k
      exact p

/-- The unique least uniform protection mask, for actual wrapper
    circuits observed at completed or interrupted operational paths.
    The original store may be arbitrary. -/
theorem actual_uniform_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry) (protect : J → Bool) (r : J → S) :
    (∀ s h, Legal (actual c entry protect r) s h ↔ Legal (strict c entry) s h) ↔
      ∀ j, Dangerous (strict c entry) (extra c entry) j → protect j=true := by
  rw [actual_eq c entry inject protect r]
  exact uniform_operational_mask_iff c entry protect

theorem actual_fixed_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry) (protect : J → Bool) (r : J → S)
    (s : Site → S) :
    (∀ h, Legal (actual c entry protect r) s h ↔ Legal (strict c entry) s h) ↔
      ∀ h tags, Tagged (strict c entry) (extra c entry) s h tags →
      ¬ Legal (strict c entry) s h → ∃ j ∈ tags, protect j=true := by
  rw [actual_eq c entry inject protect r]
  exact fixed_mask_iff _ _ _ _

#print axioms actual_fixed_iff
#print axioms actual_uniform_iff
end LiteralWrapper

#print axioms uniform_operational_mask_iff
end PriorArt.SelectiveOperational
