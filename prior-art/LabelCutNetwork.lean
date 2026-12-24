import LabelCutNative
import OperationalQuotient

/-! Concrete one-site network realization of the fixed-start directed label-cut
    reduction. Each local output is a literal tag with static wire; no
    external examiner reads the state. -/
namespace PriorArt.LabelCutNetwork
open Common Network LabelCutNative

variable {V C : Type} [DecidableEq V] [DecidableEq C]
variable (g : Graph V C)

def entry (j : C) : Unit × C := ((),j)

def circuit : Circuit Unit (C) (Loc C) Unit (Store g.degree) :=
  ⟨fun _ => ⟨fun i s => some (step g i s)⟩,
   fun _ p => match p with
      | .inl j => .inlet () j
      | .inr o => .exit o⟩

def constStore (s : Store g.degree) : Unit → Store g.degree := fun _ => s

omit [DecidableEq V] [DecidableEq C] in
theorem all_const (s : Unit → Store g.degree) : constStore g (s ()) = s := by
  funext j; cases j; rfl

omit [DecidableEq V] [DecidableEq C] in
theorem const_inj : Function.Injective (constStore g) := by
  intro s t eq; exact congrFun eq ()

def config (p : Loc C × Store g.degree) : Config Unit (C) Unit (Store g.degree) :=
  ⟨SelectiveOperational.publicPos entry p.1,constStore g p.2⟩

omit [DecidableEq V] [DecidableEq C] in
theorem entry_inj : Function.Injective (entry (C := C)) := by
  intro j k eq; exact congrArg Prod.snd eq

omit [DecidableEq V] [DecidableEq C] in
theorem config_inj : Function.Injective (config g) := by
  intro p q eq
  obtain ⟨x,s⟩ := p
  obtain ⟨y,t⟩ := q
  have h := SelectiveOperational.public_pos_injective entry entry_inj (congrArg Config.position eq)
  have ht := const_inj g (congrArg Config.retained eq)
  cases h; cases ht; rfl

theorem advance_core (i : C) (s : Store g.degree) :
    advance (circuit g) (config g (.inl i,s)) = some (config g (step g i s)) := by
  cases h : step g i s with
  | mk p t =>
    cases p <;> simp [advance,circuit,config,SelectiveOperational.publicPos,entry,constStore,h]
    all_goals
      funext j; cases j; simp [constStore]

theorem operational_run (n : Nat) (p : Loc C × Store g.degree) :
    run (advance (circuit g)) n (config g p) = (walk g n p).map (config g) := by
  induction n generalizing p with
  | zero => rfl
  | succ n ih =>
    rcases p with ⟨p,s⟩
    cases p with
    | inr o => rfl
    | inl i =>
      rw [run,advance_core]
      change run (advance (circuit g)) n (config g (step g i s)) = _
      simpa [walk] using ih (step g i s)

theorem moved_iff (s t : Store g.degree) (l : Loc C × Loc C) :
    SelectiveOperational.moved (circuit g) entry (constStore g s) l (constStore g t) ↔
    ∃ i n, l.1=.inl i ∧ walk g (n+1) (.inl i,s) = some (l.2,t) := by
  constructor
  · rintro ⟨n,hn,h⟩
    have h' : run (advance (circuit g)) n (config g (l.1,s)) =
        some (config g (l.2,t)) := h
    rw [operational_run] at h'
    cases q : walk g n (l.1,s) with
    | none => simp [q] at h'
    | some p =>
      have eq := config_inj g (Option.some.inj (by simpa [q] using h'))
      cases n with
      | zero => omega
      | succ k =>
        cases hl : l.1 with
        | inr o => simp [hl,walk] at q
        | inl i =>
          exact ⟨i,k,rfl,by rw [← hl,q,eq]⟩
  · rintro ⟨i,n,hl,h⟩
    refine ⟨n+1,by omega,?_⟩
    change run (advance (circuit g)) (n+1) (config g (l.1,s)) = some (config g (l.2,t))
    rw [operational_run,hl,h]; rfl

theorem strict_iff (s t : Store g.degree) (l : Loc C × Loc C) :
    SelectiveOperational.strict (circuit g) entry (constStore g s) l (constStore g t) ↔
    Strict g s l t := by
  constructor
  · rintro (⟨hl,hs⟩ | ⟨o,ho,h⟩)
    · obtain ⟨x,y⟩:=l
      change x=y at hl
      subst y
      have eq := const_inj g hs
      subst t; exact .idle _ _
    · obtain ⟨i,n,hi,hw⟩ := (moved_iff g s t l).mp h
      obtain ⟨x,y⟩:=l
      change x=.inl i at hi; subst x
      change y=.inr o at ho; subst y
      cases o
      rcases positive_routes g i s n (.inr (),t) hw with ⟨_,he⟩|⟨_,he⟩
      · apply Strict.call
        unfold finish
        rw [← he]
      · exact .call i s t he.symm
  · intro h
    cases h with
    | idle p s => exact Or.inl ⟨rfl,rfl⟩
    | call i s t eq =>
      refine Or.inr ⟨(),rfl,(moved_iff g _ _ _).mpr ?_⟩
      cases hstep : step g i s with
      | mk p u =>
        cases p with
        | inr r =>
          have he : finish g i s = (.inr r,u) := by simp [finish,hstep]
          rw [eq] at he
          cases he
          exact ⟨i,0,rfl,by simp [walk,hstep]⟩
        | inl j =>
          have he : step g j u = (.inr (),t) := by simpa [finish,hstep] using eq
          exact ⟨i,1,rfl,by simp [walk,hstep,he]⟩


theorem extra_iff (j : C) (s t : Store g.degree) (l : Letter C) :
    SelectiveOperational.extra (circuit g) entry j (constStore g s) l (constStore g t) ↔
      ∃ i, l=(.inl i,.inl j) ∧ step g i s = (.inl j,t) := by
  constructor
  · rintro ⟨hj,m⟩
    obtain ⟨i,n,hi,w⟩ := (moved_iff g s t l).mp m
    obtain ⟨x,y⟩:=l
    change x=.inl i at hi; subst x
    change y=.inl j at hj; subst y
    rcases positive_routes g i s n (.inl j,t) w with ⟨_,h⟩|⟨_,h⟩
    · exact ⟨i,rfl,h.symm⟩
    · obtain ⟨u,eq⟩:= finish_exit g i s
      rw [eq] at h; cases h
  · rintro ⟨i,rfl,h⟩
    exact ⟨rfl,(moved_iff g _ _ _).mpr ⟨_,0,rfl,by simp [walk,h]⟩⟩

def Protected (mask : C → Bool) (v : C) : Prop := mask v=true

theorem ordinary_iff (mask : C → Bool) (s t : Store g.degree) (l : Letter C) :
    SelectiveResidual.WithExtra (SelectiveOperational.strict (circuit g) entry)
      (SelectiveOperational.extra (circuit g) entry) mask (constStore g s) l (constStore g t) ↔
    Ordinary g (Protected mask) s l t := by
  constructor
  · rintro (h | ⟨j,hj,h⟩)
    · exact .strict ((strict_iff g _ _ _).mp h)
    · obtain ⟨i,rfl,hv⟩ := (extra_iff g j s t l).mp h
      exact .stop _ _ _ _ hv (by simp [Protected,hj])
  · intro h
    cases h with
    | strict h => exact Or.inl ((strict_iff g _ _ _).mpr h)
    | stop i j s t h unprotected =>
      refine Or.inr ⟨j,?_,(extra_iff g _ _ _ _).mpr ⟨i,rfl,h⟩⟩
      cases hp : mask j <;> simp_all [Protected]

omit [DecidableEq V] [DecidableEq C] in
theorem legal_iff
    (R : Store g.degree → Letter C → Store g.degree → Prop)
    (Q : (Unit → Store g.degree) → Letter C → (Unit → Store g.degree) → Prop)
    (corr : ∀ s l t, Q (constStore g s) l (constStore g t) ↔ R s l t)
    (s : Store g.degree) (ls : List (Letter C)) :
    SelectiveResidual.Legal Q (constStore g s) ls ↔ SelectiveResidual.Legal R s ls := by
  induction ls generalizing s with
  | nil => exact Iff.rfl
  | cons l ls ih =>
    constructor
    · rintro ⟨t,h,tail⟩
      rw [← all_const g t] at h tail
      exact ⟨t (),(corr _ _ _).mp h,(ih _).mp tail⟩
    · rintro ⟨t,h,tail⟩
      exact ⟨constStore g t,(corr _ _ _).mpr h,(ih _).mpr tail⟩

theorem literal_wrapper_iff
    (mask : C → Bool) (r : C → Store g.degree) :
    (∀ h, SelectiveResidual.Legal (SelectiveOperational.actual (circuit g) entry mask r)
        (constStore g (initial g)) h ↔
      SelectiveResidual.Legal (SelectiveOperational.strict (circuit g) entry)
        (constStore g (initial g)) h) ↔ Cut g (Protected mask) := by
  rw [SelectiveOperational.actual_eq _ _ entry_inj]
  have hStrict := legal_iff g (Strict g) (SelectiveOperational.strict (circuit g) entry)
      (fun s l t => strict_iff g s t l) (initial g)
  have hOrd := legal_iff g (Ordinary g (Protected mask))
      (SelectiveResidual.WithExtra (SelectiveOperational.strict (circuit g) entry)
        (SelectiveOperational.extra (circuit g) entry) mask)
      (fun s l t => ordinary_iff g mask s t l) (initial g)
  rw [← sound_iff_cut g]
  constructor
  · intro same ls
    exact (hOrd ls).symm.trans ((same ls).trans (hStrict ls))
  · intro same ls
    exact (hOrd ls).trans ((same ls).trans (hStrict ls).symm)

theorem terminal_rep (o : Unit) : ∃ i p, (circuit g).wire i p = .exit o :=
  ⟨(),.inr o,rfl⟩

open OperationalQuotient IOLanguage BoundaryInsulation in
theorem quotient_iff_cut (mask : C → Bool) (r : C → Store g.degree) :
    (∀ h, wrappedQuotient (circuit g) entry mask r (constStore g (initial g)) h ↔
      ∃ calls, Decorated h calls ∧
        accepts (DirectedWiring.hidden (circuit g) entry) (constStore g (initial g)) calls) ↔
    Cut g (Protected mask) := by
  refine Iff.trans ?_ (literal_wrapper_iff g mask r)
  constructor
  · intro same h
    exact (wrapped_quotient_iff _ _ entry_inj (terminal_rep g) mask r _ h).symm.trans
      ((same h).trans (strict_legal_iff _ _ _ h).symm)
  · intro same h
    exact (wrapped_quotient_iff _ _ entry_inj (terminal_rep g) mask r _ h).trans
      ((same h).trans (strict_legal_iff _ _ _ h))

theorem uniform_literal_iff
    (mask : C → Bool) (r : C → Store g.degree) :
    (∀ s h, SelectiveResidual.Legal (SelectiveOperational.actual (circuit g) entry mask r) s h ↔
      SelectiveResidual.Legal (SelectiveOperational.strict (circuit g) entry) s h) ↔
    TargetCovered g (Protected mask) := by
  rw [SelectiveOperational.actual_eq _ _ entry_inj,← uniform_iff_target_colors g]
  have hStrict := legal_iff g (Strict g) (SelectiveOperational.strict (circuit g) entry)
      (fun s l t => strict_iff g s t l)
  have hOrd := legal_iff g (Ordinary g (Protected mask))
      (SelectiveResidual.WithExtra (SelectiveOperational.strict (circuit g) entry)
        (SelectiveOperational.extra (circuit g) entry) mask)
      (fun s l t => ordinary_iff g mask s t l)
  constructor
  · intro same s ls
    exact (hOrd s ls).symm.trans ((same (constStore g s) ls).trans (hStrict s ls))
  · intro same s ls
    rw [← all_const g s]
    exact (hOrd (s ()) ls).trans ((same (s ()) ls).trans (hStrict (s ()) ls).symm)

open OperationalQuotient IOLanguage BoundaryInsulation in
theorem uniform_quotient_iff_target_colors (mask : C → Bool) (r : C → Store g.degree) :
    (∀ s h, wrappedQuotient (circuit g) entry mask r s h ↔
      ∃ calls, Decorated h calls ∧
        accepts (DirectedWiring.hidden (circuit g) entry) s calls) ↔
    TargetCovered g (Protected mask) := by
  refine Iff.trans ?_ (uniform_literal_iff g mask r)
  constructor
  · intro same s h
    exact (wrapped_quotient_iff _ _ entry_inj (terminal_rep g) mask r s h).symm.trans
      ((same s h).trans (strict_legal_iff _ _ _ h).symm)
  · intro same s h
    exact (wrapped_quotient_iff _ _ entry_inj (terminal_rep g) mask r s h).trans
      ((same s h).trans (strict_legal_iff _ _ _ h))

#print axioms uniform_quotient_iff_target_colors
#print axioms operational_run
#print axioms literal_wrapper_iff
#print axioms quotient_iff_cut
end PriorArt.LabelCutNetwork
