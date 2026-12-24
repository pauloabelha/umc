import OperationalQuotient

/-!
# One-site tables that reset after at most two visits

The wire carried by an output tag points to that input or the single exit.
The correspondence with ordinary tensor/quotient semantics specializes
the one-site proof in LabelCutNetwork to arbitrary constant-reset tables.
-/
namespace PriorArt.ResetTable
open Common Network

abbrev Loc (C : Type) := C ⊕ Unit

def complete {C S : Type} (row : C → S → Loc C × S) (i : C) (s : S) : Loc C × S :=
  match row i s with
  | (.inl j,t) => row j t
  | (.inr o,t) => (.inr o,t)

structure Table (C : Type) where
  State : Type
  root : State
  row : C → State → Loc C × State
  resets : ∀ i s, complete row i s = (.inr (),root)

variable {C : Type} (g : Table C)

abbrev step := g.row
abbrev finish := complete g.row

theorem finish_exit (i : C) (s : g.State) :
    ∃ t, finish g i s = (.inr (),t) := ⟨g.root,g.resets i s⟩

abbrev Letter (C : Type) := Loc C × Loc C

inductive Strict : g.State → Letter C → g.State → Prop
  | idle (q s) : Strict s (q,q) s
  | call (i s t) (h : finish g i s = (.inr (),t)) :
    Strict s (.inl i,.inr ()) t

inductive Ordinary (W : C → Bool) : g.State → Letter C → g.State → Prop
  | strict (h : Strict g s a t) : Ordinary W s a t
  | stop (i j s t) (h : step g i s = (.inl j,t)) (openPort : W j = false) :
    Ordinary W s (.inl i,.inl j) t

def Allowed (a : Letter C) : Prop := a.1=a.2 ∨ ∃ i, a = (.inl i,.inr ())

theorem strict_allowed {s t} {l : Letter C} (h : Strict g s l t) : Allowed l := by
  cases h
  · exact Or.inl rfl
  · exact Or.inr ⟨_,rfl⟩

theorem strict_exists (s : g.State) (l : Letter C) (h : Allowed l) :
    ∃ t, Strict g s l t := by
  rcases h with he | ⟨i,rfl⟩
  · obtain ⟨p,q⟩:=l
    change p=q at he; subst q
    exact ⟨s,.idle _ _⟩
  · obtain ⟨t,h⟩ := finish_exit g i s
    exact ⟨t,.call i s t h⟩

theorem strict_words (s : g.State) (ls : List (Letter C)) :
    SelectiveResidual.Legal (Strict g) s ls ↔ ∀ l ∈ ls, Allowed l := by
  induction ls generalizing s with
  | nil => simp [SelectiveResidual.Legal]
  | cons l ls ih =>
    constructor
    · rintro ⟨t,h,tail⟩ x hx
      rcases List.mem_cons.mp hx with rfl|hm
      · exact strict_allowed g h
      · exact (ih t).mp tail x hm
    · intro h
      obtain ⟨t,ht⟩ := strict_exists g s l (h l (by simp))
      exact ⟨t,ht,(ih t).mpr (fun x hx => h x (by simp [hx]))⟩

/-- Every positive run is either one visit or a feedback plus the
second visit. No implicit stop, timeout, or third step is assumed. -/
def walk : Nat → Loc C × g.State → Option (Loc C × g.State)
  | 0,p => some p
  | _+1,(.inr _,_) => none
  | n+1,(.inl i,s) => walk n (step g i s)

theorem positive_routes (i : C) (s : g.State) (n : Nat)
    (p : Loc C × g.State) (h : walk g (n+1) (.inl i,s) = some p) :
    (n=0 ∧ p=step g i s) ∨
      (n=1 ∧ p=finish g i s) := by
  cases n with
  | zero => exact Or.inl ⟨rfl,(Option.some.inj h).symm⟩
  | succ n =>
    cases hstep : g.row i s with
    | mk loc t =>
      cases loc with
      | inr o => simp [walk,step,hstep] at h
      | inl j =>
        have hf : finish g i s = step g j t := by simp [finish,complete,step,hstep]
        obtain ⟨u,ho⟩ := finish_exit g i s
        have hj : step g j t = (.inr (),u) := hf.symm.trans ho
        cases n with
        | zero =>
          simp [walk,step,hstep,hj] at h
          exact Or.inr ⟨rfl,by rw [ho]; exact h.symm⟩
        | succ n => simp [walk,step,hstep,hj] at h

theorem reset_in_two (i : C) (s : g.State) :
    ∃ n, 0 < n ∧ n ≤ 2 ∧ walk g n (.inl i,s) = some (.inr (),g.root) := by
  have reset := g.resets i s
  cases hs : g.row i s with
  | mk p t =>
    cases p with
    | inr o =>
      cases o
      have ht : t = g.root := by simpa [complete,hs] using reset
      exact ⟨1, by decide, by decide, by simp [walk,step,hs,ht]⟩
    | inl j =>
      have he : g.row j t = (.inr (),g.root) := by simpa [complete,hs] using reset
      exact ⟨2, by decide, by decide, by simp [walk,step,hs,he]⟩

def Safe (W : C → Bool) (s : g.State) : Prop :=
  ∀ w, SelectiveResidual.Legal (Ordinary g W) s w ↔ SelectiveResidual.Legal (Strict g) s w

theorem safe_of_invariant (W : C → Bool) (inv : g.State → Prop) (hr : inv g.root)
    (hs : ∀ s i j t, inv s → g.row i s = (.inl j,t) → W j = false → i = j ∧ inv t)
    (s : g.State) (init : inv s) : Safe g W s := by
  intro w
  constructor
  · rw [strict_words]
    induction w generalizing s with
    | nil => simp
    | cons a w ih =>
      rintro ⟨t,st,tail⟩ l hl
      have h : Allowed a ∧ inv t := by
        cases st with
        | strict h =>
          refine ⟨strict_allowed g h,?_⟩
          cases h with
          | idle => exact init
          | call i s t eq =>
            have ht := (g.resets i s).symm.trans eq
            cases ht
            exact hr
        | stop i j s t fb op =>
          obtain ⟨rfl,ht⟩ := hs _ _ _ _ init fb op
          exact ⟨Or.inl rfl,ht⟩
      rcases List.mem_cons.mp hl with rfl|hm
      · exact h.1
      · exact ih t h.2 tail l hm
  · exact SelectiveResidual.legal_mono (fun _ _ _ h => .strict h) _ _

theorem safe_stop (W : C → Bool) {s t : g.State} {i j : C}
    (safe : Safe g W s) (fb : g.row i s = (.inl j,t)) (op : W j = false) :
    i = j ∧ Safe g W t := by
  let a : Letter C := (.inl i,.inl j)
  have st : Ordinary g W s a t := .stop _ _ _ _ fb op
  have pre : ∀ w, SelectiveResidual.Legal (Ordinary g W) t w →
      ∀ l ∈ a :: w, Allowed l :=
    fun w h => (strict_words g s _).mp ((safe _).mp ⟨t,st,h⟩)
  constructor
  · rcases pre [] trivial a (by simp) with eq|⟨k,eq⟩
    · exact Sum.inl.inj eq
    · have he := congrArg Prod.snd eq
      simp [a] at he
  · intro w
    constructor
    · exact fun hw => (strict_words g t w).mpr (fun l hl => pre w hw l (List.mem_cons_of_mem _ hl))
    · exact SelectiveResidual.legal_mono (fun _ _ _ h => .strict h) _ _

def entry (j : C) : Unit × C := ((),j)

def circuit : Circuit Unit (C) (Loc C) Unit (g.State) :=
  ⟨fun _ => ⟨fun i s => some (step g i s)⟩,
   fun _ p => match p with
      | .inl j => .inlet () j
      | .inr o => .exit o⟩

def constStore (s : g.State) : Unit → g.State := fun _ => s

theorem all_const (s : Unit → g.State) : constStore g (s ()) = s := by
  funext j; cases j; rfl

theorem const_inj : Function.Injective (constStore g) := by
  intro s t eq; exact congrFun eq ()

def config (p : Loc C × g.State) : Config Unit (C) Unit (g.State) :=
  ⟨SelectiveOperational.publicPos entry p.1,constStore g p.2⟩

theorem entry_inj : Function.Injective (entry (C := C)) := by
  intro j k eq; exact congrArg Prod.snd eq

theorem config_inj : Function.Injective (config g) := by
  intro p q eq
  obtain ⟨x,s⟩ := p
  obtain ⟨y,t⟩ := q
  have h := SelectiveOperational.public_pos_injective entry entry_inj (congrArg Config.position eq)
  have ht := const_inj g (congrArg Config.retained eq)
  cases h; cases ht; rfl

theorem advance_core (i : C) (s : g.State) :
    advance (circuit g) (config g (.inl i,s)) = some (config g (step g i s)) := by
  cases h : step g i s with
  | mk p t =>
    cases p <;> simp [advance,circuit,config,SelectiveOperational.publicPos,entry,constStore,h]
    all_goals
      funext j; cases j; simp [constStore]

theorem operational_run (n : Nat) (p : Loc C × g.State) :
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

theorem moved_iff (s t : g.State) (l : Loc C × Loc C) :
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

theorem strict_iff (s t : g.State) (l : Loc C × Loc C) :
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
        unfold finish complete
        unfold step at he
        rw [← he]
      · exact .call i s t he.symm
  · intro h
    cases h with
    | idle p s => exact Or.inl ⟨rfl,rfl⟩
    | call i s t eq =>
      refine Or.inr ⟨(),rfl,(moved_iff g _ _ _).mpr ?_⟩
      cases hstep : g.row i s with
      | mk p u =>
        cases p with
        | inr r =>
          have he : finish g i s = (.inr r,u) := by simp [finish,complete,hstep]
          rw [eq] at he
          cases he
          exact ⟨i,0,rfl,by simp [walk,step,hstep]⟩
        | inl j =>
          have he : step g j u = (.inr (),t) := by simpa [finish,complete,step,hstep] using eq
          exact ⟨i,1,rfl,by simp [walk,step,hstep,he]⟩


theorem extra_iff (j : C) (s t : g.State) (l : Letter C) :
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


theorem ordinary_iff (mask : C → Bool) (s t : g.State) (l : Letter C) :
    SelectiveResidual.WithExtra (SelectiveOperational.strict (circuit g) entry)
      (SelectiveOperational.extra (circuit g) entry) mask (constStore g s) l (constStore g t) ↔
    Ordinary g mask s l t := by
  constructor
  · rintro (h | ⟨j,hj,h⟩)
    · exact .strict ((strict_iff g _ _ _).mp h)
    · obtain ⟨i,rfl,hv⟩ := (extra_iff g j s t l).mp h
      exact .stop _ _ _ _ hv hj
  · intro h
    cases h with
    | strict h => exact Or.inl ((strict_iff g _ _ _).mpr h)
    | stop i j s t h unprotected =>
      refine Or.inr ⟨j,?_,(extra_iff g _ _ _ _).mpr ⟨i,rfl,h⟩⟩
      exact unprotected

theorem legal_iff
    (R : g.State → Letter C → g.State → Prop)
    (Q : (Unit → g.State) → Letter C → (Unit → g.State) → Prop)
    (corr : ∀ s l t, Q (constStore g s) l (constStore g t) ↔ R s l t)
    (s : g.State) (ls : List (Letter C)) :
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

variable [DecidableEq C]

theorem literal_wrapper_iff
    (mask : C → Bool) (r : C → g.State) (s : g.State) :
    (∀ h, SelectiveResidual.Legal (SelectiveOperational.actual (circuit g) entry mask r)
        (constStore g s) h ↔
      SelectiveResidual.Legal (SelectiveOperational.strict (circuit g) entry)
        (constStore g s) h) ↔ Safe g mask s := by
  rw [SelectiveOperational.actual_eq _ _ entry_inj]
  have hStrict := legal_iff g (Strict g) (SelectiveOperational.strict (circuit g) entry)
      (fun s l t => strict_iff g s t l) s
  have hOrd := legal_iff g (Ordinary g mask)
      (SelectiveResidual.WithExtra (SelectiveOperational.strict (circuit g) entry)
        (SelectiveOperational.extra (circuit g) entry) mask)
      (fun s l t => ordinary_iff g mask s t l) s
  unfold Safe
  constructor
  · intro same ls
    exact (hOrd ls).symm.trans ((same ls).trans (hStrict ls))
  · intro same ls
    exact (hOrd ls).trans ((same ls).trans (hStrict ls).symm)

omit [DecidableEq C] in
theorem terminal_rep (o : Unit) : ∃ i p, (circuit g).wire i p = .exit o :=
  ⟨(),.inr o,rfl⟩

open OperationalQuotient IOLanguage BoundaryInsulation in
theorem safe_quotient_iff (mask : C → Bool) (r : C → g.State) (s : g.State) :
    (∀ h, wrappedQuotient (circuit g) entry mask r (constStore g s) h ↔
      ∃ calls, Decorated h calls ∧
        accepts (DirectedWiring.hidden (circuit g) entry) (constStore g s) calls) ↔
    Safe g mask s := by
  refine Iff.trans ?_ (literal_wrapper_iff g mask r s)
  constructor
  · intro same h
    exact (wrapped_quotient_iff _ _ entry_inj (terminal_rep g) mask r _ h).symm.trans
      ((same h).trans (strict_legal_iff _ _ _ h).symm)
  · intro same h
    exact (wrapped_quotient_iff _ _ entry_inj (terminal_rep g) mask r _ h).trans
      ((same h).trans (strict_legal_iff _ _ _ h))

omit [DecidableEq C] in
theorem network_reset_in_two (i : C) (s : Unit → g.State) :
    ∃ n, 0 < n ∧ n ≤ 2 ∧
      run (advance (circuit g)) n (DirectedWiring.entryState entry i s) =
        some ⟨.exit (),constStore g g.root⟩ := by
  obtain ⟨n,hp,hb,walked⟩ := reset_in_two g i (s ())
  refine ⟨n,hp,hb,?_⟩
  rw [← all_const g s]
  change run (advance (circuit g)) n (config g (.inl i,s ())) =
    some (config g (.inr (),g.root))
  rw [operational_run,walked]
  rfl

omit [DecidableEq C] in
theorem hidden_constant (i : C) (s : Unit → g.State) :
    (DirectedWiring.hidden (circuit g) entry).cross i s =
      some ((),constStore g g.root) := by
  obtain ⟨n,_,_,h⟩ := network_reset_in_two g i s
  exact (DirectedWiring.hidden_iff _ _ _ _ _ _).mpr ⟨n,h⟩

#print axioms safe_quotient_iff
#print axioms network_reset_in_two
#print axioms hidden_constant
end PriorArt.ResetTable
