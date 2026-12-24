import SelectiveOperational

/-!
# Ordinary quotient = observed operational path blocks

Unlike strict first-exit observations, an ordinary block can end at an
exposed inlet. The bridge retains every real visit, even a same-position
feedback event, erasing only original-port stutters.
-/
namespace PriorArt.OperationalQuotient
open Common Network IOLanguage LanguageTensor DirectedQuotient ChungCompatibility
open BoundaryInsulation BoundaryWrapper SelectiveInsulation SelectiveResidual SelectiveOperational
variable {Site I O E J S : Type} [DecidableEq Site]

abbrev posArc (c : Circuit Site I O E S) :=
  classArc (fromWire c.wire)

theorem raw_path_run (c : Circuit Site I O E S) {a b : Position Site I E}
    {xs : List (Raw Site I O)} (p : Path (posArc c) a xs b)
    (s t : Site → S) (localTrace : stores c s t (erase xs)) :
    run (advance c) (erase xs).length ⟨a,s⟩ = some ⟨b,t⟩ := by
  induction p generalizing s t with
  | nil a =>
    have eq := (stores_nil c s t).mp localTrace
    subst t
    rfl
  | cons x tail ih =>
    rename_i restRaw endPos
    cases x with
    | stutter p =>
      exact ih s t localTrace
    | visit v =>
      obtain ⟨new,step,rest⟩ := (stores_cons c s t v.site v.input v.output _).mp localTrace
      have next := Network.cross_wire c s v.site v.input v.output new step
      have runTail := ih (Network.update s v.site new) t rest
      change run (advance c) ((erase restRaw).length + 1) ⟨.inlet v.site v.input,s⟩ = some ⟨endPos,t⟩
      rw [run,next]
      exact runTail

theorem run_raw_path (c : Circuit Site I O E S) (a b : Position Site I E)
    (s t : Site → S) (n : Nat)
    (h : run (advance c) n ⟨a,s⟩ = some ⟨b,t⟩) :
    ∃ xs : List (Raw Site I O), (erase xs).length=n ∧
      Path (posArc c) a xs b ∧ stores c s t (erase xs) := by
  induction n generalizing a s with
  | zero =>
    have eq := Option.some.inj h
    cases eq
    exact ⟨[],rfl,.nil _, (stores_nil c t t).mpr rfl⟩
  | succ n ih =>
    cases a with
    | exit e => simp [run,advance] at h
    | inlet i p =>
      cases hc : (c.component i).cross p (s i) with
      | none => simp [run,advance,hc] at h
      | some x =>
        rcases x with ⟨o,new⟩
        have next := Network.cross_wire c s i p o new hc
        have rest : run (advance c) n ⟨c.wire i o,Network.update s i new⟩ = some ⟨b,t⟩ := by
          simpa [run,next] using h
        obtain ⟨xs,len,path,localTrace⟩ := ih _ _ rest
        exact ⟨.visit ⟨i,p,o⟩::xs,by simp [erase,len],.cons (f := posArc c) (.visit ⟨i,p,o⟩) path,
          (stores_cons c s t i p o _).mpr ⟨new,hc,localTrace⟩⟩

def observed (c : Circuit Site I O E S) (entry : J → Site × I) :
    (Site → S) → ((J ⊕ E) × (J ⊕ E)) → (Site → S) → Prop :=
  fun s a t => idle s a t ∨ moved c entry s a t

theorem block_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry)
    (rep : ∀ p : J ⊕ E, ∃ port : Port Site I O,
      (fromWire c.wire).classes.ofPort port = publicPos entry p)
    (s t : Site → S) (a : (J ⊕ E) × (J ⊕ E)) :
    observed c entry s a t ↔
      ∃ raw : List (Raw Site I O), raw ≠ [] ∧
        Path (posArc c) (publicPos entry a.1) raw (publicPos entry a.2) ∧
        stores c s t (erase raw) := by
  constructor
  · rintro (⟨eq,rfl⟩ | ⟨n,p,h⟩)
    · rcases a with ⟨a,b⟩
      change a=b at eq
      subst b
      obtain ⟨port,e⟩ := rep a
      have path : Path (posArc c) (publicPos entry a) [.stutter port] (publicPos entry a) := by
        rw [← e]
        exact Path.cons (f := posArc c) (.stutter port) (.nil _)
      exact ⟨_,by simp,path,(stores_nil c s s).mpr rfl⟩
    · obtain ⟨raw,len,path,localTrace⟩ := run_raw_path c _ _ s t n h
      refine ⟨raw,?_,path,localTrace⟩
      intro empty
      rw [empty] at len
      simp [erase] at len
      omega
  · rintro ⟨raw,_,path,localTrace⟩
    have h := raw_path_run c path s t localTrace
    cases len : (erase raw).length with
    | zero =>
      rw [len] at h
      have eq := Option.some.inj h
      exact Or.inl ⟨public_pos_injective entry inject (congrArg Config.position eq),
        congrArg Config.retained eq⟩
    | succ n =>
      exact Or.inr ⟨n+1,by omega,by rw [← len]; exact h⟩

theorem groups_forward (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry)
    (rep : ∀ p : J ⊕ E, ∃ port : Port Site I O,
      (fromWire c.wire).classes.ofPort port = publicPos entry p)
    (s t : Site → S) (h : List (Arc (J ⊕ E))) (raw : List (Raw Site I O))
    (g : Groups (posArc c) raw (h.map (mapArc (publicPos entry))))
    (localTrace : stores c s t (erase raw)) : Legal (observed c entry) s h := by
  induction h generalizing s t raw with
  | nil => trivial
  | cons a h ih =>
    cases g with
    | cons path ne rest =>
      rw [erase_append] at localTrace
      obtain ⟨mid,before,after⟩ := (stores_append c s t _ _).mp localTrace
      exact ⟨mid,(block_iff c entry inject rep s mid a).mpr ⟨_,ne,path,before⟩,
        ih mid t _ rest after⟩

theorem groups_backward (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry)
    (rep : ∀ p : J ⊕ E, ∃ port : Port Site I O,
      (fromWire c.wire).classes.ofPort port = publicPos entry p)
    (s : Site → S) (h : List (Arc (J ⊕ E))) (legal : Legal (observed c entry) s h) :
    ∃ raw : List (Raw Site I O), ∃ t,
      Groups (posArc c) raw (h.map (mapArc (publicPos entry))) ∧
      stores c s t (erase raw) := by
  induction h generalizing s with
  | nil => exact ⟨[],s,.nil,(stores_nil c s s).mpr rfl⟩
  | cons a h ih =>
    obtain ⟨mid,step,tail⟩ := legal
    obtain ⟨first,ne,path,before⟩ := (block_iff c entry inject rep s mid a).mp step
    obtain ⟨rest,t,groups,after⟩ := ih mid tail
    refine ⟨first++rest,t,Groups.cons path ne groups,?_⟩
    rw [erase_append]
    exact (stores_append c s t _ _).mpr ⟨mid,before,after⟩

theorem ordinary_iff_observed (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry)
    (rep : ∀ p : J ⊕ E, ∃ port : Port Site I O,
      (fromWire c.wire).classes.ofPort port = publicPos entry p)
    (s : Site → S) (h : List (Arc (J ⊕ E))) :
    ordinaryQuotient (fromWire c.wire) (fun j => behavior (c.component j) (s j))
      (h.map (mapArc (publicPos entry))) ↔ Legal (observed c entry) s h := by
  classical
  rw [ordinary_quotient_tagged]
  constructor
  · rintro ⟨raw,tensorTrace,contract⟩
    have existsLocal : ∀ j, ∃ t, trace (c.component j) (s j) (project j (erase raw)) t := tensorTrace
    let t : Site → S := fun j => Classical.choose (existsLocal j)
    have localTrace : stores c s t (erase raw) := fun j => Classical.choose_spec (existsLocal j)
    exact groups_forward c entry inject rep s t h raw ((contraction_blocks _ _ _).mp contract) localTrace
  · intro legal
    obtain ⟨raw,t,g,localTrace⟩ := groups_backward c entry inject rep s h legal
    exact ⟨raw,fun j => ⟨t j,localTrace j⟩,(contraction_blocks _ _ _).mpr g⟩

/-- A positive path ending at an output is a complete original
    hidden call; it cannot originate at an output. -/
theorem strict_step_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (s t : Site → S) (a : Arc (J ⊕ E)) :
    strict c entry s a t ↔ idle s a t ∨
      ∃ j o, a=(.inl j,.inr o) ∧
        (DirectedWiring.hidden c entry).cross j s = some (o,t) := by
  constructor
  · rintro (h | ⟨o,he,n,hn,h⟩)
    · exact Or.inl h
    · rcases a with ⟨start,stop⟩
      change stop = .inr o at he
      subst stop
      cases start with
      | inr a =>
        cases n with
        | zero => omega
        | succ k => simp [publicPos,run,advance] at h
      | inl j =>
        exact Or.inr ⟨j,o,rfl,(DirectedWiring.hidden_iff _ _ _ _ _ _).mpr ⟨n,h⟩⟩
  · rintro (h | ⟨j,o,rfl,step⟩)
    · exact Or.inl h
    · obtain ⟨n,h⟩ := (DirectedWiring.hidden_iff _ _ _ _ _ _).mp step
      exact Or.inr ⟨o,rfl,n,DirectedWiring.completion_positive c entry j s n o t h,h⟩

theorem strict_legal_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (s : Site → S) (ys : List (Arc (J ⊕ E))) :
    Legal (strict c entry) s ys ↔
      ∃ h, Decorated ys h ∧ accepts (DirectedWiring.hidden c entry) s h := by
  constructor
  · induction ys generalizing s with
    | nil => intro _; exact ⟨[],.nil,s,rfl⟩
    | cons a ys ih =>
      rintro ⟨t,step,tail⟩
      obtain ⟨h,d,legal⟩ := ih t tail
      rcases (strict_step_iff c entry s t a).mp step with ⟨eq,rfl⟩ | ⟨j,o,rfl,hcross⟩
      · rcases a with ⟨a,b⟩
        change a=b at eq
        subst b
        exact ⟨h,.idle a d,legal⟩
      · obtain ⟨u,path⟩ := legal
        exact ⟨(j,o)::h,.call j o d,u,t,hcross,path⟩
  · rintro ⟨h,d,legal⟩
    induction d generalizing s with
    | nil => trivial
    | idle p d ih =>
      exact ⟨s,Or.inl ⟨rfl,rfl⟩,ih s legal⟩
    | call j o d ih =>
      obtain ⟨u,t,step,tail⟩ := legal
      exact ⟨t,(strict_step_iff c entry s t _).mpr (Or.inr ⟨j,o,rfl,step⟩),ih t ⟨u,tail⟩⟩

#print axioms strict_legal_iff

section Selective
variable [DecidableEq J]

omit [DecidableEq Site] [DecidableEq J] in
theorem selected_representative (c : Circuit Site I O E S) (entry : J → Site × I)
    (protect : J → Bool) (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (p : J ⊕ E) :
    ∃ port : Port (WSite Site J) (WInput I) (WOutput O),
      (fromWire (wrap c entry).wire).classes.ofPort port =
        publicPos (selectedEntry protect entry) p := by
  cases p with
  | inl j => exact ⟨((selectedEntry protect entry j).1,.inl (selectedEntry protect entry j).2),rfl⟩
  | inr o =>
    obtain ⟨i,p,e⟩ := outlet o
    exact ⟨(.inl i,.inr (.inl p)),by
      change liftPos (c.wire i p) = .exit o
      rw [e]; rfl⟩

omit [DecidableEq Site] [DecidableEq J] in
theorem selected_entry_injective (entry : J → Site × I) (protect : J → Bool)
    (inject : Function.Injective entry) :
    Function.Injective (selectedEntry protect entry) := by
  intro a b e
  have posEq : publicPos (E := Unit) (selectedEntry protect entry) (.inl a) =
      publicPos (selectedEntry protect entry) (.inl b) := by simp [publicPos,e]
  exact Sum.inl.inj (selected_pos_injective (E := Unit) entry protect inject posEq)

theorem wrapper_observed_store (c : Circuit Site I O E S) (entry : J → Site × I)
    (protect : J → Bool) (r : J → S) (s : Site → S)
    (a : Arc (J ⊕ E)) (u : WSite Site J → S)
    (h : observed (wrap c entry) (selectedEntry protect entry) (liftStore s r) a u) :
    ∃ t, u=liftStore t r := by
  rcases h with ⟨_,eq⟩ | ⟨n,pos,mv⟩
  · exact ⟨s,eq.symm⟩
  · rcases a with ⟨start,stop⟩
    cases start with
    | inr o =>
      cases n with
      | zero => omega
      | succ k => simp [publicPos,run,advance] at mv
    | inl j =>
      change run (advance (wrap c entry)) n
        (DirectedWiring.entryState (selectedEntry protect entry) j (liftStore s r)) =
        some ⟨publicPos (selectedEntry protect entry) stop,u⟩ at mv
      have mapped (k : Nat) (h : (run (advance c) k
          (DirectedWiring.entryState entry j s)).map (liftConfig r) =
          some ⟨publicPos (selectedEntry protect entry) stop,u⟩) :
          ∃ t, u=liftStore t r := by
        cases e : run (advance c) k (DirectedWiring.entryState entry j s) with
        | none => simp [e] at h
        | some q =>
          have eq : liftConfig r q = ⟨publicPos (selectedEntry protect entry) stop,u⟩ :=
            Option.some.inj (by simpa [e] using h)
          exact ⟨q.retained,(congrArg Config.retained eq).symm⟩
      cases p : protect j with
      | false =>
        rw [unselected_entry c entry protect s r j p] at mv
        exact mapped n mv
      | true =>
        cases n with
        | zero => omega
        | succ k =>
          rw [show k+1 = k + (if protect j then 1 else 0) by simp [p],
              selected_run c entry protect s r j k] at mv
          exact mapped k mv

theorem actual_observed_step (c : Circuit Site I O E S) (entry : J → Site × I)
    (protect : J → Bool) (r : J → S)
    (s t : Site → S) (a : Arc (J ⊕ E)) :
    observed (wrap c entry) (selectedEntry protect entry) (liftStore s r) a (liftStore t r) ↔
      actual c entry protect r s a t := by
  unfold observed actual idle
  constructor
  · rintro (⟨e,eq⟩ | path)
    · exact Or.inl ⟨e,lifted_store_injective r eq⟩
    · exact Or.inr path
  · rintro (⟨e,rfl⟩ | path)
    · exact Or.inl ⟨e,rfl⟩
    · exact Or.inr path

theorem observed_actual_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (protect : J → Bool) (r : J → S) (s : Site → S) (h : List (Arc (J ⊕ E))) :
    Legal (observed (wrap c entry) (selectedEntry protect entry)) (liftStore s r) h ↔
      Legal (actual c entry protect r) s h := by
  induction h generalizing s with
  | nil => exact Iff.rfl
  | cons a h ih =>
    constructor
    · rintro ⟨u,step,tail⟩
      obtain ⟨t,rfl⟩ := wrapper_observed_store c entry protect r s a u step
      exact ⟨t,(actual_observed_step c entry protect r s t a).mp step,(ih t).mp tail⟩
    · rintro ⟨t,step,tail⟩
      exact ⟨liftStore t r,(actual_observed_step c entry protect r s t a).mpr step,(ih t).mpr tail⟩

def wrappedQuotient (c : Circuit Site I O E S) (entry : J → Site × I)
    (protect : J → Bool) (r : J → S) (s : Site → S) (h : List (Arc (J ⊕ E))) : Prop :=
  ordinaryQuotient (fromWire (wrap c entry).wire)
    (fun j => behavior ((wrap c entry).component j) (liftStore s r j))
    (h.map (mapArc (publicPos (selectedEntry protect entry))))

theorem wrapped_quotient_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (protect : J → Bool) (r : J → S) (s : Site → S) (h : List (Arc (J ⊕ E))) :
    wrappedQuotient c entry protect r s h ↔ Legal (actual c entry protect r) s h :=
  (ordinary_iff_observed (wrap c entry) (selectedEntry protect entry)
    (selected_entry_injective entry protect inject)
    (selected_representative c entry protect outlet) _ h).trans
      (observed_actual_iff c entry protect r s h)

theorem quotient_fixed_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (protect : J → Bool) (r : J → S) (s : Site → S) :
    (∀ h, wrappedQuotient c entry protect r s h ↔ Legal (strict c entry) s h) ↔
      ∀ h tags, Tagged (strict c entry) (extra c entry) s h tags →
        ¬ Legal (strict c entry) s h → ∃ j ∈ tags, protect j=true := by
  refine Iff.trans ?_ (actual_fixed_iff c entry inject protect r s)
  constructor
  · intro same h
    exact (wrapped_quotient_iff c entry inject outlet protect r s h).symm.trans (same h)
  · intro same h
    exact (wrapped_quotient_iff c entry inject outlet protect r s h).trans (same h)

theorem quotient_uniform_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (protect : J → Bool) (r : J → S) :
    (∀ s h, wrappedQuotient c entry protect r s h ↔ Legal (strict c entry) s h) ↔
      ∀ j, Dangerous (strict c entry) (extra c entry) j → protect j=true := by
  refine Iff.trans ?_ (actual_uniform_iff c entry inject protect r)
  constructor
  · intro same s h
    exact (wrapped_quotient_iff c entry inject outlet protect r s h).symm.trans (same s h)
  · intro same s h
    exact (wrapped_quotient_iff c entry inject outlet protect r s h).trans (same s h)

/-- The original paper's decorated-completion language is exactly
    the strict side of the new uniform criterion. -/
theorem uniform_decorated_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (protect : J → Bool) (r : J → S) :
    (∀ s h, wrappedQuotient c entry protect r s h ↔
      ∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) s calls) ↔
      ∀ j, Dangerous (strict c entry) (extra c entry) j → protect j=true := by
  refine Iff.trans ?_ (quotient_uniform_iff c entry inject outlet protect r)
  constructor
  · intro h s ys
    exact (h s ys).trans (strict_legal_iff c entry s ys).symm
  · intro h s ys
    exact (h s ys).trans (strict_legal_iff c entry s ys)

theorem fixed_decorated_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (protect : J → Bool) (r : J → S) (s : Site → S) :
    (∀ h, wrappedQuotient c entry protect r s h ↔
      ∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) s calls) ↔
      ∀ h tags, Tagged (strict c entry) (extra c entry) s h tags →
        ¬ Legal (strict c entry) s h → ∃ j ∈ tags, protect j=true := by
  refine Iff.trans ?_ (quotient_fixed_iff c entry inject outlet protect r s)
  constructor
  · intro h ys
    exact (h ys).trans (strict_legal_iff c entry s ys).symm
  · intro h ys
    exact (h ys).trans (strict_legal_iff c entry s ys)

#print axioms uniform_decorated_iff
#print axioms fixed_decorated_iff
#print axioms quotient_fixed_iff
#print axioms quotient_uniform_iff
end Selective

#print axioms ordinary_iff_observed
#print axioms raw_path_run
#print axioms run_raw_path
end PriorArt.OperationalQuotient
