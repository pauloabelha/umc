import SelectiveHardness
import SelectiveOperational

/-! Concrete one-site network realization of the fixed-neutral vertex-cover
    reduction. Each local output is a literal tag with static wire; no
    external examiner reads the state. -/
namespace PriorArt.SelectiveHardnessNetwork
open Common Network SelectiveHardness

variable {V E : Type} [DecidableEq V]
variable (a b : E → V)
variable (distinct : ∀ e, a e ≠ b e)

def entry (j : Input V E) : Unit × Input V E := ((),j)

def circuit : Circuit Unit (Input V E) (Loc V E) Bool (Store E) :=
  ⟨fun _ => ⟨fun i s => some (step a b i s)⟩,
   fun _ p => match p with
      | .inl j => .inlet () j
      | .inr o => .exit o⟩

def constStore (s : Store E) : Unit → Store E := fun _ => s

theorem all_const (s : Unit → Store E) : constStore (s ()) = s := by
  funext j; cases j; rfl

theorem const_inj : Function.Injective (constStore (E := E)) := by
  intro s t eq; exact congrFun eq ()

def config (p : Loc V E × Store E) : Config Unit (Input V E) Bool (Store E) :=
  ⟨SelectiveOperational.publicPos entry p.1,constStore p.2⟩

omit [DecidableEq V] in
theorem entry_inj : Function.Injective (entry (V := V) (E := E)) := by
  intro j k eq; exact congrArg Prod.snd eq

omit [DecidableEq V] in
theorem config_inj : Function.Injective (config (V := V) (E := E)) := by
  intro p q eq
  obtain ⟨x,s⟩ := p
  obtain ⟨y,t⟩ := q
  have h := SelectiveOperational.public_pos_injective entry entry_inj (congrArg Config.position eq)
  have ht := const_inj (congrArg Config.retained eq)
  cases h; cases ht; rfl

theorem advance_core (i : Input V E) (s : Store E) :
    advance (circuit a b) (config (.inl i,s)) = some (config (step a b i s)) := by
  cases h : step a b i s with
  | mk p t =>
    cases p <;> simp [advance,circuit,config,SelectiveOperational.publicPos,entry,constStore,h]
    all_goals
      funext j; cases j; simp [constStore]

theorem operational_run (n : Nat) (p : Loc V E × Store E) :
    run (advance (circuit a b)) n (config p) = (walk a b n p).map config := by
  induction n generalizing p with
  | zero => rfl
  | succ n ih =>
    rcases p with ⟨p,s⟩
    cases p with
    | inr o => rfl
    | inl i =>
      rw [run,advance_core]
      change run (advance (circuit a b)) n (config (step a b i s)) = _
      simpa [walk] using ih (step a b i s)

theorem moved_iff (s t : Store E) (l : Loc V E × Loc V E) :
    SelectiveOperational.moved (circuit a b) entry (constStore s) l (constStore t) ↔
    ∃ i n, l.1=.inl i ∧ walk a b (n+1) (.inl i,s) = some (l.2,t) := by
  constructor
  · rintro ⟨n,hn,h⟩
    have h' : run (advance (circuit a b)) n (config (l.1,s)) =
        some (config (l.2,t)) := h
    rw [operational_run] at h'
    cases q : walk a b n (l.1,s) with
    | none => simp [q] at h'
    | some p =>
      have eq := config_inj (Option.some.inj (by simpa [q] using h'))
      cases n with
      | zero => omega
      | succ k =>
        cases hl : l.1 with
        | inr o => simp [hl,walk] at q
        | inl i =>
          exact ⟨i,k,rfl,by rw [← hl,q,eq]⟩
  · rintro ⟨i,n,hl,h⟩
    refine ⟨n+1,by omega,?_⟩
    change run (advance (circuit a b)) (n+1) (config (l.1,s)) = some (config (l.2,t))
    rw [operational_run,hl,h]; rfl

include distinct in
theorem strict_iff (s t : Store E) (l : Loc V E × Loc V E) :
    SelectiveOperational.strict (circuit a b) entry (constStore s) l (constStore t) ↔
    Strict a b s l t := by
  constructor
  · rintro (⟨hl,hs⟩ | ⟨o,ho,h⟩)
    · obtain ⟨x,y⟩:=l
      change x=y at hl
      subst y
      have eq := const_inj hs
      subst t; exact .idle _ _
    · obtain ⟨i,n,hi,hw⟩ := (moved_iff a b s t l).mp h
      obtain ⟨x,y⟩:=l
      change x=.inl i at hi; subst x
      change y=.inr o at ho; subst y
      rcases positive_routes a b distinct i s n (.inr o,t) hw with ⟨_,he⟩|⟨_,he⟩
      · apply Strict.call
        unfold finish
        rw [← he]
      · exact .call i s o t he.symm
  · intro h
    cases h with
    | idle p s => exact Or.inl ⟨rfl,rfl⟩
    | call i s o t eq =>
      refine Or.inr ⟨o,rfl,(moved_iff a b _ _ _).mpr ?_⟩
      cases hstep : step a b i s with
      | mk p u =>
        cases p with
        | inr r =>
          have he : finish a b i s = (.inr r,u) := by simp [finish,hstep]
          rw [eq] at he
          cases he
          exact ⟨i,0,rfl,by simp [walk,hstep]⟩
        | inl j =>
          have he : step a b j u = (.inr o,t) := by simpa [finish,hstep] using eq
          exact ⟨i,1,rfl,by simp [walk,hstep,he]⟩

include distinct in
theorem extra_iff (j : Input V E) (s t : Store E) (l : Loc V E × Loc V E) :
    SelectiveOperational.extra (circuit a b) entry j (constStore s) l (constStore t) ↔
      ∃ v, j=.vertex v ∧ l=(.inl (.vertex v),.inl (.vertex v)) ∧
        step a b (.vertex v) s = (.inl (.vertex v),t) := by
  constructor
  · rintro ⟨hj,m⟩
    obtain ⟨i,n,hi,w⟩ := (moved_iff a b s t l).mp m
    obtain ⟨x,y⟩:=l
    change x=.inl i at hi; subst x
    change y=.inl j at hj; subst y
    rcases positive_routes a b distinct i s n (.inl j,t) w with ⟨_,h⟩|⟨_,h⟩
    · obtain ⟨v,eq,jeq⟩:=feedback_is_vertex a b distinct i j s t h.symm
      subst i; subst j
      exact ⟨v,rfl,rfl,h.symm⟩
    · obtain ⟨o,u,eq⟩:= finish_terminal a b distinct i s
      rw [eq] at h; cases h
  · rintro ⟨v,rfl,rfl,h⟩
    exact ⟨rfl,(moved_iff a b _ _ _).mpr ⟨_,0,rfl,by simp [walk,h]⟩⟩

def Protected (mask : Input V E → Bool) (v : V) : Prop := mask (.vertex v)=true

include distinct in
theorem ordinary_iff (mask : Input V E → Bool) (s t : Store E)
    (l : Loc V E × Loc V E) :
    SelectiveResidual.WithExtra (SelectiveOperational.strict (circuit a b) entry) (SelectiveOperational.extra (circuit a b) entry)
        mask (constStore s) l (constStore t) ↔
    Ordinary a b (Protected mask) s l t := by
  constructor
  · rintro (h | ⟨j,hj,h⟩)
    · exact .strict ((strict_iff a b distinct _ _ _).mp h)
    · obtain ⟨v,rfl,rfl,hv⟩ := (extra_iff a b distinct j s t l).mp h
      exact .stopFeedback _ _ _ hv (by simp [Protected,hj])
  · intro h
    cases h with
    | strict h => exact Or.inl ((strict_iff a b distinct _ _ _).mpr h)
    | stopFeedback v s t h unprotected =>
      refine Or.inr ⟨.vertex v,?_,(extra_iff a b distinct _ _ _ _).mpr ⟨v,rfl,rfl,h⟩⟩
      cases hp : mask (.vertex v) <;> simp_all [Protected]

omit [DecidableEq V] in
/-- State encoding preserves languages in either direction; Unit means
    every network store is in the image of the encoding. -/
theorem legal_trace_iff
    (R : Store E → (Loc V E × Loc V E) → Store E → Prop)
    (Q : (Unit → Store E) → (Loc V E × Loc V E) → (Unit → Store E) → Prop)
    (corr : ∀ s l t, Q (constStore s) l (constStore t) ↔ R s l t)
    (s : Store E) (ls : List (Loc V E × Loc V E)) :
    SelectiveResidual.Legal Q (constStore s) ls ↔ ∃ t, Trace R s ls t := by
  induction ls generalizing s with
  | nil => exact ⟨fun _=>⟨s,.nil s⟩,fun _=>trivial⟩
  | cons l ls ih =>
    constructor
    · rintro ⟨t,h,tail⟩
      rw [← all_const t] at h tail
      obtain ⟨u,hu⟩ := (ih (t ())).mp tail
      exact ⟨u,.cons ((corr _ _ _).mp h) hu⟩
    · rintro ⟨u,h⟩
      cases h with
      | cons h rest =>
        exact ⟨constStore _,(corr _ _ _).mpr h,(ih _).mpr ⟨u,rest⟩⟩

include distinct in
theorem literal_wrapper_iff [DecidableEq (Input V E)]
    (mask : Input V E → Bool) (r : Input V E → Store E) :
    (∀ h, SelectiveResidual.Legal (SelectiveOperational.actual (circuit a b) entry mask r) (constStore .neutral) h ↔
      SelectiveResidual.Legal (SelectiveOperational.strict (circuit a b) entry) (constStore .neutral) h) ↔
    ∀ e, mask (.vertex (a e)) = true ∨ mask (.vertex (b e)) = true := by
  rw [SelectiveOperational.actual_eq _ _ entry_inj]
  have hStrict := legal_trace_iff (Strict a b) (SelectiveOperational.strict (circuit a b) entry)
      (fun s l t => strict_iff a b distinct s t l) .neutral
  have hOrd := legal_trace_iff (Ordinary a b (Protected mask))
      (SelectiveResidual.WithExtra (SelectiveOperational.strict (circuit a b) entry) (SelectiveOperational.extra (circuit a b) entry) mask)
      (fun s l t => ordinary_iff a b distinct mask s t l) .neutral
  change _ ↔ Cover a b (Protected mask)
  rw [← sound_iff_cover a b distinct]
  constructor
  · intro same ls t ht
    exact (hStrict ls).mp ((same ls).mp ((hOrd ls).mpr ⟨t,ht⟩))
  · intro hs ls
    constructor
    · intro h
      obtain ⟨t,ht⟩ := (hOrd ls).mp h
      exact (hStrict ls).mpr (hs ls t ht)
    · exact SelectiveResidual.legal_mono (fun _ _ _ h => Or.inl h) _ _

#print axioms operational_run
#print axioms literal_wrapper_iff
end PriorArt.SelectiveHardnessNetwork
