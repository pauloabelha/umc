import IOLanguage

/-!
# Finite residual realization for deterministic directed I/O languages

Reachable residuals are languages, not private state labels. We use
injections into Fin n for finite cardinality rather than requiring
Mathlib's Fintype machinery. All representatives arise from legal
histories; an illegal history is not a reachable state.

The abstract converse uses classical choice/proposition decisions.
It proves finite-state representability, not a general algorithm to
discover residual classes or decide arbitrary predicate membership.
-/

namespace PriorArt.FiniteResidual
open IOLanguage Network

/-- The extensional residual language of one legal history, with its
reachability certificate. Equality of values is equality of predicates,
not equality of the chosen history. -/
abbrev ResidualState (l : Language I O) :=
  {r : History I O → Prop // ∃ h : HistoryState l, residual l h = r}

def ofHistory (l : Language I O) (h : HistoryState l) : ResidualState l :=
  ⟨residual l h,⟨h,rfl⟩⟩

def initial (l : Language I O) : ResidualState l :=
  ofHistory l ⟨[],l.empty⟩

theorem initial_value (l : Language I O) (xs : History I O) :
    (initial l).val xs ↔ l.legal xs := by
  rfl

/-- A finite-cardinality certificate: at most n distinct reachable
residuals. It does not require decidability of equivalence. -/
def AtMost (l : Language I O) (n : Nat) : Prop :=
  ∃ index : ResidualState l → Fin n, Function.Injective index

/-- Every reachable residual of a native component is the behavior of
a reachable retained state. -/
theorem native_rep (c : Component S I O) (s : S)
    (r : ResidualState (behavior c s)) :
    ∃ t : S, r.val = accepts c t := by
  obtain ⟨h,e⟩ := r.property
  obtain ⟨t,trace⟩ := h.property
  refine ⟨t,?_⟩
  rw [←e]
  funext xs
  apply propext
  exact residual_native c s t h.val xs trace

/-- Two residuals that choose the same native representative must be
equal. The choice need not be computable. -/
noncomputable def nativeIndex (c : Component S I O) (s : S)
    (idx : S → Fin n) (r : ResidualState (behavior c s)) : Fin n :=
  idx (Classical.choose (native_rep c s r))

theorem nativeIndex_injective (c : Component S I O) (s : S)
    (idx : S → Fin n) (inj : Function.Injective idx) :
    Function.Injective (nativeIndex c s idx) := by
  intro r r' eq
  have same := inj eq
  apply Subtype.ext
  exact (Classical.choose_spec (native_rep c s r)).trans
    (same ▸ (Classical.choose_spec (native_rep c s r')).symm)

/-- A component with at most n retained states has at most n distinct
reachable residual traversal languages. This includes all partial
deterministic components and arbitrary port types. -/
theorem native_bound (c : Component S I O) (s : S)
    (idx : S → Fin n) (inj : Function.Injective idx) :
    AtMost (behavior c s) n :=
  ⟨nativeIndex c s idx,nativeIndex_injective c s idx inj⟩

theorem finite_component_bound (c : Component (Fin n) I O) (s : Fin n) :
    AtMost (behavior c s) n :=
  native_bound c s id (fun _ _ h => h)

/-- Residual equality preserves functional output selection. -/
theorem residual_functional (l : Language I O) (r : ResidualState l)
    (i : I) (a b : O) (ha : r.val [(i,a)]) (hb : r.val [(i,b)]) : a = b := by
  obtain ⟨h,e⟩ := r.property
  rw [←e] at ha hb
  exact l.functional h.val i a b ha hb

/-- One legal next event has a reachable derivative. It is represented
by a new predicate, independent of which witness history was used to
prove reachability. -/
def derivative (l : Language I O) (r : ResidualState l) (i : I) (o : O)
    (legal : r.val [(i,o)]) : ResidualState l :=
  ⟨fun tail => r.val ((i,o)::tail),by
    obtain ⟨h,e⟩ := r.property
    have ok : l.legal (h.val++[(i,o)]) := by
      rw [←e] at legal
      exact legal
    refine ⟨⟨h.val++[(i,o)],ok⟩,?_⟩
    rw [←e]
    funext xs
    simp [residual,List.append_assoc]⟩

/-- Every representative is a legal history, hence every residual
accepts the empty continuation. -/
theorem residual_empty (l : Language I O) (r : ResidualState l) : r.val [] := by
  obtain ⟨h,e⟩ := r.property
  rw [←e]
  simpa [residual] using h.property

theorem residual_head (l : Language I O) (r : ResidualState l)
    (i : I) (o : O) (xs : History I O)
    (legal : r.val ((i,o)::xs)) : r.val [(i,o)] := by
  obtain ⟨h,e⟩ := r.property
  rw [←e] at legal ⊢
  apply l.prefixClosed _ xs
  simpa [residual,List.append_assoc] using legal

/-- The deterministic component whose state is exactly one extensional
reachable residual. A missing legal output gives a blocked crossing. -/
noncomputable def quotientMachine (l : Language I O) :
    Component (ResidualState l) I O := by
  classical
  exact ⟨fun i r =>
    if ex : ∃ o, r.val [(i,o)] then
      let out := Classical.choose ex
      some (out,derivative l r i out (Classical.choose_spec ex))
    else none⟩

theorem quotient_one (l : Language I O) (r : ResidualState l) (i : I) (o : O)
    (legal : r.val [(i,o)]) :
    (quotientMachine l).cross i r = some (o,derivative l r i o legal) := by
  classical
  have ex : ∃ o, r.val [(i,o)] := ⟨o,legal⟩
  simp only [quotientMachine,dif_pos ex]
  have eq := residual_functional l r i (Classical.choose ex) o
    (Classical.choose_spec ex) legal
  cases eq
  rfl

theorem quotient_inv (l : Language I O) (r t : ResidualState l) (i : I) (o : O)
    (step : (quotientMachine l).cross i r = some (o,t)) :
    ∃ legal : r.val [(i,o)], t = derivative l r i o legal := by
  classical
  by_cases ex : ∃ o, r.val [(i,o)]
  · simp only [quotientMachine,dif_pos ex] at step
    have pair := Option.some.inj step
    have out : Classical.choose ex = o := congrArg Prod.fst pair
    cases out
    exact ⟨Classical.choose_spec ex,(congrArg Prod.snd pair).symm⟩
  · simp [quotientMachine,ex] at step

/-- The derivative state machine realizes exactly each residual, not
merely the language from one selected initial state. -/
theorem quotient_accepts (l : Language I O) (r : ResidualState l)
    (xs : History I O) :
    accepts (quotientMachine l) r xs ↔ r.val xs := by
  induction xs generalizing r with
  | nil =>
    constructor
    · intro _; exact residual_empty l r
    · intro _; exact ⟨r,rfl⟩
  | cons event xs ih =>
    rcases event with ⟨i,o⟩
    constructor
    · rintro ⟨f,t,step,rest⟩
      obtain ⟨legal,eq⟩ := quotient_inv l r t i o step
      subst t
      exact (ih _).mp ⟨f,rest⟩
    · intro all
      have legal := residual_head l r i o xs all
      obtain ⟨f,rest⟩ := (ih (derivative l r i o legal)).mpr all
      exact ⟨f,derivative l r i o legal,quotient_one l r i o legal,rest⟩

theorem quotient_realizes (l : Language I O) (xs : History I O) :
    (behavior (quotientMachine l) (initial l)).legal xs ↔ l.legal xs :=
  (quotient_accepts l (initial l) xs).trans (initial_value l xs)

/-- Finite indexing with possible unused indices. The default state at
an unused index is never reached from an encoded legal residual. -/
noncomputable def recover (l : Language I O) (index : ResidualState l → Fin n)
    (q : Fin n) : ResidualState l := by
  classical
  exact if ex : ∃ r, index r = q then Classical.choose ex else initial l

theorem recover_index (l : Language I O) (index : ResidualState l → Fin n)
    (inj : Function.Injective index) (r : ResidualState l) :
    recover l index (index r) = r := by
  classical
  have ex : ∃ z, index z = index r := ⟨r,rfl⟩
  simp only [recover,dif_pos ex]
  exact inj (Classical.choose_spec ex)

/-- Finite-state realization with at most n reached indices.
Classical selection and arbitrary predicates are kept explicit. -/
noncomputable def finiteMachine (l : Language I O) (index : ResidualState l → Fin n) :
    Component (Fin n) I O :=
  ⟨fun i q => ((quotientMachine l).cross i (recover l index q)).map
    (fun (o,r) => (o,index r))⟩

theorem finite_cross (l : Language I O) (index : ResidualState l → Fin n)
    (inj : Function.Injective index) (r : ResidualState l) (i : I) :
    (finiteMachine l index).cross i (index r) =
      ((quotientMachine l).cross i r).map (fun (o,s) => (o,index s)) := by
  simp [finiteMachine,recover_index l index inj r]

theorem finite_trace (l : Language I O) (index : ResidualState l → Fin n)
    (inj : Function.Injective index) (r : ResidualState l) (xs : History I O)
    (q : Fin n) :
    trace (finiteMachine l index) (index r) xs q ↔
      ∃ t : ResidualState l, trace (quotientMachine l) r xs t ∧ index t = q := by
  induction xs generalizing r with
  | nil =>
    constructor
    · intro eq; exact ⟨r,rfl,eq⟩
    · rintro ⟨t,eq,idx⟩; exact congrArg index eq |>.trans idx
  | cons event xs ih =>
    rcases event with ⟨i,o⟩
    cases edge : (quotientMachine l).cross i r with
    | none =>
      rw [trace,finite_cross l index inj,edge]
      constructor
      · rintro ⟨u,e,_⟩; contradiction
      · rintro ⟨t,⟨u,e,_⟩,_⟩; rw [edge] at e; contradiction
    | some p =>
      rcases p with ⟨out,next⟩
      rw [trace,finite_cross l index inj,edge]
      constructor
      · rintro ⟨u,e,tail⟩
        have pair := Option.some.inj e
        have bit : out = o := congrArg Prod.fst pair
        have ueq : index next = u := congrArg Prod.snd pair
        subst u
        subst out
        obtain ⟨t,path,idx⟩ := (ih next).mp tail
        exact ⟨t,⟨next,edge,path⟩,idx⟩
      · rintro ⟨t,⟨u,first,rest⟩,idx⟩
        have pair := Option.some.inj (edge.symm.trans first)
        have bit : out = o := congrArg Prod.fst pair
        have ueq : next = u := congrArg Prod.snd pair
        subst u
        subst out
        exact ⟨index next,rfl,(ih next).mpr ⟨t,rest,idx⟩⟩

theorem finite_realizes (l : Language I O) (index : ResidualState l → Fin n)
    (inj : Function.Injective index) (xs : History I O) :
    (behavior (finiteMachine l index) (index (initial l))).legal xs ↔ l.legal xs := by
  change accepts (finiteMachine l index) (index (initial l)) xs ↔ l.legal xs
  rw [←quotient_realizes l xs]
  change accepts (finiteMachine l index) (index (initial l)) xs ↔
    accepts (quotientMachine l) (initial l) xs
  constructor
  · rintro ⟨q,path⟩
    obtain ⟨t,path',_⟩ := (finite_trace l index inj _ xs q).mp path
    exact ⟨t,path'⟩
  · rintro ⟨t,path⟩
    exact ⟨index t,(finite_trace l index inj _ xs _).mpr ⟨t,path,rfl⟩⟩

/-- Finite residual cardinality is equivalent to realization with
at most n states, and the bound is both necessary and sufficient.
Padding may be unused; exact minimality follows from any smallest n
for which the finite-cardinality predicate holds. -/
theorem finite_residual_iff (l : Language I O) (n : Nat) :
    AtMost l n ↔
      ∃ (c : Component (Fin n) I O) (s : Fin n),
        ∀ xs, accepts c s xs ↔ l.legal xs := by
  constructor
  · rintro ⟨index,inj⟩
    exact ⟨finiteMachine l index,index (initial l),finite_realizes l index inj⟩
  · rintro ⟨c,s,h⟩
    -- Transfer finite cardinality along the equality of legal predicates.
    let f : ResidualState l → ResidualState (behavior c s) := fun r =>
      ⟨r.val,by
        obtain ⟨hist,e⟩ := r.property
        have accepted : (behavior c s).legal hist.val := (h hist.val).mpr hist.property
        refine ⟨⟨hist.val,accepted⟩,?_⟩
        rw [←e]
        funext tail
        apply propext
        exact h (hist.val++tail)⟩
    have injective : Function.Injective f := by
      intro a b eq
      exact Subtype.ext (congrArg (fun r : ResidualState (behavior c s) => r.val) eq)
    obtain ⟨idx,inj⟩ := finite_component_bound c s
    exact ⟨idx ∘ f,fun _ _ eq => injective (inj eq)⟩

/-- Construct the quotient of legal histories explicitly. Predicate
representatives and history quotient classes denote exactly the same
reachable residual objects. -/
def residualSetoid (l : Language I O) : Setoid (HistoryState l) where
  r := fun h g => ∀ tail, residual l h tail ↔ residual l g tail
  iseqv := ⟨fun _ _ => Iff.rfl,fun e tail => (e tail).symm,
    fun e f tail => (e tail).trans (f tail)⟩

def quotientState (l : Language I O) :=
  Quotient (residualSetoid l)

def quotientMap (l : Language I O) : quotientState l → ResidualState l :=
  Quotient.lift (ofHistory l) (by
    intro h g e
    apply Subtype.ext
    funext tail
    exact propext (e tail))

theorem quotientMap_injective (l : Language I O) :
    Function.Injective (quotientMap l) := by
  intro x y
  refine Quotient.inductionOn₂ x y ?_
  intro h g eq
  apply Quotient.sound
  intro tail
  have values := congrArg (fun r : ResidualState l => r.val tail) eq
  exact Iff.of_eq values

theorem quotientMap_surjective (l : Language I O) :
    Function.Surjective (quotientMap l) := by
  intro r
  obtain ⟨h,e⟩ := r.property
  exact ⟨Quotient.mk (residualSetoid l) h,Subtype.ext e⟩

/-- Covering the residual set by finitely many explicit representatives
is equivalent to the cardinal bound, even when the cover contains
duplicates. -/
theorem finite_cover_iff (l : Language I O) (n : Nat) :
    AtMost l n ↔ ∃ reps : Fin n → ResidualState l, Function.Surjective reps := by
  constructor
  · rintro ⟨index,inj⟩
    exact ⟨recover l index,fun r => ⟨index r,recover_index l index inj r⟩⟩
  · rintro ⟨reps,cover⟩
    let idx := fun r => Classical.choose (cover r)
    refine ⟨idx,?_⟩
    intro r s eq
    have same := congrArg reps eq
    exact (Classical.choose_spec (cover r)).symm.trans
      (same.trans (Classical.choose_spec (cover s)))

/-- The finite representatives may be given as actual legal histories;
duplicate derivatives do not affect the bound. This formulation does
not imply that the representative of a new history can be computed. -/
theorem history_cover_iff (l : Language I O) (n : Nat) :
    AtMost l n ↔ ∃ reps : Fin n → HistoryState l,
      ∀ h : HistoryState l, ∃ i, residual l (reps i) = residual l h := by
  rw [finite_cover_iff]
  constructor
  · rintro ⟨reps,cover⟩
    let chosen := fun i => Classical.choose (reps i).property
    refine ⟨chosen,?_⟩
    intro h
    obtain ⟨i,e⟩ := cover (ofHistory l h)
    refine ⟨i,?_⟩
    exact (Classical.choose_spec (reps i).property).trans
      (congrArg (fun r : ResidualState l => r.val) e)
  · rintro ⟨reps,cover⟩
    refine ⟨fun i => ofHistory l (reps i),?_⟩
    intro r
    obtain ⟨h,e⟩ := r.property
    obtain ⟨i,eq⟩ := cover h
    exact ⟨i,Subtype.ext (eq.trans e)⟩

/-- If a concrete finite table and residual certificates are supplied,
execution needs no predicate search. The field transition is the
executable value; the propositions validate its finite-state contract.

This is deliberately not a general algorithm for synthesizing a table
from an arbitrary predicate l. -/
structure CertifiedTable (l : Language I O) (n : Nat) where
  stateLanguage : Fin n → ResidualState l
  start : Fin n
  start_correct : stateLanguage start = initial l
  transition : Fin n → I → Option (O × Fin n)
  correct : ∀ q i,
    match transition q i with
    | none => ∀ o, ¬ (stateLanguage q).val [(i,o)]
    | some (o,r) => ∃ legal : (stateLanguage q).val [(i,o)],
        stateLanguage r = derivative l (stateLanguage q) i o legal

/-- The actual transition function contains only the supplied table lookup. -/
def tableMachine {l : Language I O} (t : CertifiedTable l n) : Component (Fin n) I O :=
  ⟨fun i q => t.transition q i⟩

theorem table_accepts {l : Language I O} (t : CertifiedTable l n)
    (q : Fin n) (xs : History I O) :
    accepts (tableMachine t) q xs ↔ (t.stateLanguage q).val xs := by
  induction xs generalizing q with
  | nil =>
    constructor
    · intro _; exact residual_empty l (t.stateLanguage q)
    · intro _; exact ⟨q,rfl⟩
  | cons event rest ih =>
    rcases event with ⟨i,o⟩
    have certificate := t.correct q i
    cases e : t.transition q i with
    | none =>
      rw [e] at certificate
      constructor
      · rintro ⟨f,u,step,rest⟩
        change t.transition q i = some (o,u) at step
        rw [e] at step
        contradiction
      · intro total
        exact (certificate o (residual_head l _ i o rest total)).elim
    | some out =>
      rcases out with ⟨output,next⟩
      rw [e] at certificate
      obtain ⟨legal,state⟩ := certificate
      constructor
      · rintro ⟨f,u,step,path⟩
        change t.transition q i = some (o,u) at step
        have pair := Option.some.inj (e.symm.trans step)
        have eq : output = o := congrArg Prod.fst pair
        have eq' : next = u := congrArg Prod.snd pair
        subst output; subst u
        have restLegal := (ih next).mp ⟨f,path⟩
        rw [state] at restLegal
        exact restLegal
      · intro total
        have same := residual_functional l (t.stateLanguage q) i
          output o legal (residual_head l _ i o rest total)
        subst output
        have restLegal : (t.stateLanguage next).val rest := by
          rw [state]
          exact total
        obtain ⟨f,path⟩ := (ih next).mpr restLegal
        exact ⟨f,next,e,path⟩

theorem table_realizes {l : Language I O} (t : CertifiedTable l n)
    (xs : History I O) :
    accepts (tableMachine t) t.start xs ↔ l.legal xs := by
  rw [table_accepts,t.start_correct]
  exact initial_value l xs

/-! ## A minimal two-residual example -/

def toggle : Component Bool Unit Bool := ⟨fun _ b => some (b,!b)⟩
def toggleLanguage : Language Unit Bool := behavior toggle false

def toggledHistory : HistoryState toggleLanguage :=
  ⟨[((),false)],⟨true,true,rfl,rfl⟩⟩

theorem toggle_two : AtMost toggleLanguage 2 := by
  let index : Bool → Fin 2 := fun b => if b then 1 else 0
  apply native_bound toggle false index
  intro a b e
  cases a <;> cases b <;> simp [index] at e ⊢

theorem toggle_distinct :
    initial toggleLanguage ≠ ofHistory toggleLanguage toggledHistory := by
  intro eq
  have first : (initial toggleLanguage).val [((),false)] := ⟨true,true,rfl,rfl⟩
  rw [eq] at first
  change accepts toggle false [((),false),((),false)] at first
  obtain ⟨last,u,step,v,second,_⟩ := first
  have ueq : u = true := congrArg Prod.snd (Option.some.inj step.symm)
  subst u
  cases second

theorem toggle_not_one : ¬ AtMost toggleLanguage 1 := by
  rintro ⟨index,inj⟩
  have eq : index (initial toggleLanguage) =
      index (ofHistory toggleLanguage toggledHistory) := by
    apply Fin.ext
    have a := (index (initial toggleLanguage)).isLt
    have b := (index (ofHistory toggleLanguage toggledHistory)).isLt
    omega
  exact toggle_distinct (inj eq)

#print axioms native_bound
#print axioms finite_component_bound
#print axioms quotient_accepts
#print axioms quotient_realizes
#print axioms finite_trace
#print axioms finite_realizes
#print axioms finite_residual_iff
#print axioms quotientMap_injective
#print axioms quotientMap_surjective
#print axioms finite_cover_iff
#print axioms history_cover_iff
#print axioms table_realizes
#print axioms toggle_two
#print axioms toggle_not_one
end PriorArt.FiniteResidual
