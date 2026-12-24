import SharpBound

/-! Literal two-input machines for the lower bounds.
Input x emits an output and updates the store. Input p either exits,
returns to an input for one more visit, or loops forever in place.
The proof below derives both languages from the one-site circuit. -/
namespace PriorArt.Sharp
open SelectiveResidual LabelCutForward Common Network
inductive Input where
  | x | p
  deriving DecidableEq
open Input
abbrev Port (E : Type) := Input ⊕ E
abbrev Letter (E : Type) := Port E × Port E
def call {E : Type} (i : Input) (o : E) : Letter E := (.inl i,.inr o)
def stop {E : Type} (i : Input) : Letter E := (.inl p,.inl i)

structure Machine (S E : Type) where
  z : E
  move : S → S
  output : S → E
  reset : S
  enabled : S → Bool
  jump : S → Option (Input × S)

namespace Machine
variable {S E : Type} (m : Machine S E)
def visit (i : Input) (s : S) : Port E × S :=
  match i with
  | x => (.inr (m.output s),m.move s)
  | p => match m.jump s with
    | some (j,t) => (.inl j,t)
    | none => if m.enabled s then (.inr m.z,m.reset) else (.inl p,s)

def Good : Prop :=
  ∀ s i t, m.jump s = some (i,t) → m.enabled s = true ∧ m.visit i t = (.inr m.z,m.reset)

inductive D : S → Letter E → S → Prop
  | idle (s : S) (a : Port E) : D s (a,a) s
  | tick (s : S) : D s (call x (m.output s)) (m.move s)
  | clear (s : S) (on : m.enabled s = true) : D s (call p m.z) m.reset

inductive R : S → Letter E → S → Prop
  | strict {s a t} (h : m.D s a t) : R s a t
  | pause {s i t} (h : m.jump s = some (i,t)) : R s (stop i) t

theorem functional : Functional m.D := by
  intro s a t u h g
  cases h <;> cases g <;> rfl

def walk : Nat → (Port E × S) → Option (Port E × S)
  | 0, d => some d
  | n+1, (.inl i,s) => walk n (m.visit i s)
  | _+1, (.inr _,_) => none

theorem exit_walk (n : Nat) (o : E) (u : S) (d : Port E × S) :
    m.walk n (.inr o,u) = some d ↔ n=0 ∧ (.inr o,u)=d := by
  cases n <;> simp [walk]

theorem loop_walk (s : S) (h : m.jump s = none) (off : m.enabled s = false) (n : Nat) :
    m.walk n (.inl p,s) = some (.inl p,s) := by
  induction n with
  | zero => rfl
  | succ n ih => simpa [walk,visit,h,off] using ih

def circuit : Circuit Unit Input (Port E) E S :=
  ⟨fun _ => ⟨fun i s => some (m.visit i s)⟩,
   fun _ o => match o with
      | .inl j => .inlet () j
      | .inr e => .exit e⟩

def entry (i : Input) : Unit × Input := ((),i)
def store (s : S) : Unit → S := fun _ => s
theorem all_store (s : Unit → S) : store (s ()) = s := by
  funext j; cases j; rfl
theorem store_inj : Function.Injective (store (S := S)) := by
  intro s t eq; exact congrFun eq ()
theorem entry_inj : Function.Injective entry := by
  intro i j e; exact congrArg Prod.snd e
theorem outlet (e : E) : ∃ i o, m.circuit.wire i o = .exit e := ⟨(),.inr e,rfl⟩

def config (v : Port E × S) : Config Unit Input E S :=
  ⟨SelectiveOperational.publicPos entry v.1,store v.2⟩
theorem config_inj : Function.Injective (config (E := E) (S := S)) := by
  rintro ⟨a,s⟩ ⟨b,t⟩ h
  have e := SelectiveOperational.public_pos_injective entry entry_inj (congrArg Config.position h)
  have f := store_inj (congrArg Config.retained h)
  cases e; cases f; rfl

theorem advance_core (i : Input) (s : S) :
    advance m.circuit (config (.inl i,s)) = some (config (m.visit i s)) := by
  cases h : m.visit i s with
  | mk a t =>
    cases a <;> simp [advance,circuit,config,SelectiveOperational.publicPos,entry,store,h]
    all_goals funext j; cases j; simp [store]

theorem operational (n : Nat) (v : Port E × S) :
    run (advance m.circuit) n (config v) = (m.walk n v).map config := by
  induction n generalizing v with
  | zero => rfl
  | succ n ih =>
    rcases v with ⟨a,s⟩
    cases a with
    | inr o => rfl
    | inl i =>
      rw [run,advance_core]
      exact ih (m.visit i s)

theorem two_visits (good : m.Good) (total : ∀ s, m.enabled s = true)
    (s : Unit → S) (i : Input) :
    ∃ n e t, 0 < n ∧ n ≤ 2 ∧
      run (advance m.circuit) n (DirectedWiring.entryState entry i s) = some ⟨.exit e,t⟩ := by
  have finish : ∃ n e t, 0 < n ∧ n ≤ 2 ∧
      m.walk n (.inl i,s ()) = some (.inr e,t) := by
    cases i with
    | x => exact ⟨1,_,_,by decide,by decide,rfl⟩
    | p =>
      cases h : m.jump (s ()) with
      | none => exact ⟨1,m.z,m.reset,by decide,by decide,by simp [walk,visit,h,total]⟩
      | some v =>
        obtain ⟨j,t⟩ := v
        refine ⟨2,m.z,m.reset,by decide,by decide,?_⟩
        have hp : m.visit p (s ()) = (.inl j,t) := by simp [visit,h]
        rw [walk,hp,walk,(good _ _ _ h).2,walk]
  obtain ⟨n,e,t,h1,h2,w⟩ := finish
  refine ⟨n,e,store t,h1,h2,?_⟩
  rw [← all_store s]
  change run (advance m.circuit) n (config (.inl i,s ())) = some (config (.inr e,t))
  rw [operational,w]; rfl

theorem moved_iff (s t : S) (a : Letter E) :
    SelectiveOperational.moved m.circuit entry (store s) a (store t) ↔
    ∃ i n, a.1=.inl i ∧ m.walk (n+1) (.inl i,s) = some (a.2,t) := by
  constructor
  · rintro ⟨n,hn,h⟩
    have h' : run (advance m.circuit) n (config (a.1,s)) =
        some (config (a.2,t)) := h
    rw [operational] at h'
    cases q : m.walk n (a.1,s) with
    | none => simp [q] at h'
    | some v =>
      have eq := config_inj (Option.some.inj (by simpa [q] using h'))
      cases n with
      | zero => omega
      | succ k =>
        cases hl : a.1 with
        | inr o => simp [hl,walk] at q
        | inl i => exact ⟨i,k,rfl,by rw [← hl,q,eq]⟩
  · rintro ⟨i,n,hl,h⟩
    refine ⟨n+1,by omega,?_⟩
    change run (advance m.circuit) (n+1) (config (a.1,s)) = some (config (a.2,t))
    rw [operational,hl,h]; rfl

theorem classify (good : m.Good) (s t : S) (a : Letter E)
    (mv : SelectiveOperational.moved m.circuit entry (store s) a (store t)) :
    m.D s a t ∨ ∃ i, a = stop i ∧ m.jump s = some (i,t) := by
  obtain ⟨i,n,hi,w⟩ := (m.moved_iff s t a).mp mv
  rcases a with ⟨b,c⟩
  change b = .inl i at hi; subst b
  change m.walk (n+1) (.inl i,s) = some (c,t) at w
  cases i with
  | x =>
    rw [walk,visit,exit_walk] at w
    obtain ⟨_,h⟩ := w; cases h; exact Or.inl (.tick s)
  | p =>
    cases h : m.jump s with
    | none =>
      cases e : m.enabled s with
      | false =>
        rw [m.loop_walk s h e] at w
        cases w; exact Or.inl (.idle _ _)
      | true =>
        have hp : m.visit p s = (.inr m.z,m.reset) := by simp [visit,h,e]
        rw [walk,hp,exit_walk] at w
        obtain ⟨_,eq⟩ := w; cases eq; exact Or.inl (.clear _ e)
    | some v =>
      obtain ⟨j,u⟩ := v
      obtain ⟨on,next⟩ := good _ _ _ h
      have hp : m.visit p s = (.inl j,u) := by simp [visit,h]
      rw [walk,hp] at w
      cases n with
      | zero =>
        rw [walk] at w
        cases w; exact Or.inr ⟨j,rfl,rfl⟩
      | succ k =>
        rw [walk,next,exit_walk] at w
        obtain ⟨_,eq⟩ := w; cases eq; exact Or.inl (.clear _ on)

open SelectiveOperational OperationalQuotient IOLanguage BoundaryInsulation
theorem strict_iff (good : m.Good) (s t : S) (a : Letter E) :
    strict m.circuit entry (store s) a (store t) ↔ m.D s a t := by
  constructor
  · rintro (⟨eq,e⟩ | ⟨o,ho,mv⟩)
    · rcases a with ⟨b,c⟩
      change b=c at eq; subst c
      have st := store_inj e; subst t
      exact .idle _ _
    · rcases m.classify good s t a mv with d | ⟨i,rfl,_⟩
      · exact d
      · cases ho
  · intro h
    cases h with
    | idle => exact Or.inl ⟨rfl,rfl⟩
    | tick => exact Or.inr ⟨_,rfl,(m.moved_iff _ _ _).mpr ⟨x,0,rfl,rfl⟩⟩
    | clear on =>
      refine Or.inr ⟨_,rfl,(m.moved_iff _ _ _).mpr ?_⟩
      cases h : m.jump s with
      | none => exact ⟨p,0,rfl,by simp [walk,visit,h,on,call]⟩
      | some v =>
        obtain ⟨j,u⟩ := v
        have hp : m.visit p s = (.inl j,u) := by simp [visit,h]
        exact ⟨p,1,rfl,by rw [walk,hp,walk,(good _ _ _ h).2,walk]; rfl⟩

theorem ordinary_iff (good : m.Good) (s t : S) (a : Letter E) :
    WithExtra (strict m.circuit entry) (extra m.circuit entry)
      (fun _ => false) (store s) a (store t) ↔ m.R s a t := by
  constructor
  · rintro (d | ⟨_,_,_,mv⟩)
    · exact .strict ((m.strict_iff good _ _ _).mp d)
    · rcases m.classify good s t a mv with d | ⟨i,rfl,h⟩
      · exact .strict d
      · exact .pause h
  · intro h
    cases h with
    | strict h => exact Or.inl ((m.strict_iff good _ _ _).mpr h)
    | pause h =>
      rename_i i
      exact Or.inr ⟨i,rfl,rfl,(m.moved_iff _ _ _).mpr ⟨p,0,rfl,by simp [walk,visit,h,stop]⟩⟩

theorem lift_legal (T : S → Letter E → S → Prop)
    (Q : (Unit → S) → Letter E → (Unit → S) → Prop)
    (corr : ∀ s t a, Q (store s) a (store t) ↔ T s a t)
    (s : S) (ls : List (Letter E)) : Legal Q (store s) ls ↔ Legal T s ls := by
  induction ls generalizing s with
  | nil => exact Iff.rfl
  | cons l ls ih =>
    constructor
    · rintro ⟨t,h,tail⟩
      rw [← all_store t] at h tail
      exact ⟨t (),(corr _ _ _).mp h,(ih _).mp tail⟩
    · rintro ⟨t,h,tail⟩
      exact ⟨store t,(corr _ _ _).mpr h,(ih _).mpr tail⟩

theorem strict_language (good : m.Good) (s : S) (w : List (Letter E)) :
    (∃ calls, Decorated w calls ∧ accepts (DirectedWiring.hidden m.circuit entry)
      (store s) calls) ↔ Legal m.D s w := by
  rw [← strict_legal_iff]
  exact lift_legal _ _ (m.strict_iff good) _ _

theorem ordinary_language (good : m.Good) (r : Input → S) (s : S) (w : List (Letter E)) :
    wrappedQuotient m.circuit entry (fun _ => false) r (store s) w ↔ Legal m.R s w := by
  rw [wrapped_quotient_iff _ _ entry_inj m.outlet, actual_eq _ _ entry_inj]
  exact lift_legal _ _ (m.ordinary_iff good) _ _

end Machine

variable {S L : Type} {D R : S → L → S → Prop}

def BadAt (D R : S → L → S → Prop) (s t : S) (n : Nat) : Prop :=
  ∃ w : List L, w.length=n ∧ Legal R s w ∧ ¬ Legal D t w

theorem prepend_bad (fn : Functional D) {s t u v : S} {a : L} {n : Nat}
    (h : R s a t) (g : D u a v) (b : BadAt D R t v n) : BadAt D R s u (n+1) := by
  obtain ⟨w,l,x,y⟩ := b
  exact ⟨a::w,by simp [l],⟨t,h,x⟩,fun same => y ((cancel fn g w).mp same)⟩

theorem immediate {s t u : S} {a : L} (h : R s a t) (b : ∀ v, ¬ D u a v) :
    BadAt D R s u 1 := by
  refine ⟨[a],rfl,⟨_,h,trivial⟩,?_⟩
  rintro ⟨v,g,_⟩; exact b _ g

/-- Remaining-budget simulation. Bounds are strict: budget k certifies
    agreement for all ordinary words of length less than k. -/
theorem shorter (inv : Nat → S → S → Prop)
    (step : ∀ k s u, 0 < k → inv (k+1) s u → ∀ a t, R s a t → ∃ v, D u a v ∧ inv k t v)
    {k s u} (init : inv k s u) (w : List L) (lt : w.length < k) :
    Legal R s w → Legal D u w := by
  induction w generalizing k s u with
  | nil => exact id
  | cons a w ih =>
    cases k with
    | zero => omega
    | succ k =>
      rintro ⟨t,h,tail⟩
      obtain ⟨v,g,next⟩ := step k s u (by simp at lt; omega) init a t h
      exact ⟨v,g,ih next (by simpa using lt) tail⟩

def Exact (D R : S → L → S → Prop) (s : S) (n : Nat) : Prop :=
  BadAt D R s s n ∧ ∀ w : List L, w.length < n → Legal R s w → Legal D s w

open OperationalQuotient IOLanguage BoundaryInsulation Machine
variable {E : Type}
def LiteralExact (m : Machine S E) (s : S) (n : Nat) : Prop :=
  ∀ r : Input → S,
    let ord := wrappedQuotient m.circuit entry (fun _ => false) r (store s)
    let target := fun w => ∃ calls, Decorated w calls ∧
      accepts (DirectedWiring.hidden m.circuit entry) (store s) calls
    (∃ w, w.length=n ∧ ord w ∧ ¬target w) ∧
      ∀ w, w.length<n → (ord w ↔ target w)

theorem to_literal {m : Machine S E} {s n} (good : m.Good) (h : Exact m.D m.R s n) :
    LiteralExact m s n := by
  intro r
  obtain ⟨⟨w,len,ho,hb⟩,short⟩ := h
  refine ⟨⟨w,len,(m.ordinary_language good _ _ _).mpr ho,
    fun t => hb ((m.strict_language good _ _).mp t)⟩,?_⟩
  intro l hl
  exact (m.ordinary_language good _ _ _).trans
    ((Iff.intro (short _ hl) (legal_mono (fun _ _ _ st => R.strict st) _ _)).trans
      (m.strict_language good _ _).symm)

#print axioms to_literal
#print axioms Machine.two_visits
end PriorArt.Sharp
