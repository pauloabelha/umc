import BoundaryCapacity
import OperationalQuotient

/-!
# Common terminal under injective dynamics

At most one predecessor on admitted routes forces all runs to the same
full endpoint into a single chain. No latency bound is assumed. A second
result decides whether one of two gates suffices to restore the interface
under an invariant admitting arbitrary finite call times.
-/
namespace PriorArt.BoundaryInjective
open Common BoundaryCapacity Network IOLanguage BoundaryInsulation
open SelectiveOperational SelectiveResidual OperationalQuotient

section Chain
variable {X : Type} {f : Step X} {A : X → Prop} {x y z : X} {m n : Nat}

/-- The extra time paid by the longer run is exactly a prefix to the
    shorter run's initial configuration. -/
theorem prefix_of_le (one : BoundedPred f A 1)
    (rx : OnRoute f A x) (ry : OnRoute f A y)
    (px : run f m x = some z) (py : run f n y = some z) (le : n ≤ m) :
    run f (m-n) x = some y := by
  rw [show m=(m-n)+n by omega,run_append] at px
  cases h : run f (m-n) x with
  | none => simp [h] at px
  | some u =>
    rw [h] at px
    obtain ⟨xs,bound,cover⟩ := exact_cover one [z] n
    have yu := cover y ry z (by simp) py
    have uu := cover u (onRoute_run rx h) z (by simp) px
    cases xs with
    | nil => simp at yu
    | cons a tail =>
      have empty : tail=[] := by simpa using bound
      subst tail
      simp at yu uu
      exact congrArg some (uu.trans yu.symm)

theorem chain (one : BoundedPred f A 1)
    (rx : OnRoute f A x) (ry : OnRoute f A y) (ne : x ≠ y)
    (px : run f m x = some z) (py : run f n y = some z) :
    (n < m ∧ run f (m-n) x = some y) ∨ (m < n ∧ run f (n-m) y = some x) := by
  rcases Nat.lt_trichotomy n m with lt|eq|gt
  · exact .inl ⟨lt,prefix_of_le one rx ry px py (Nat.le_of_lt lt)⟩
  · have h := prefix_of_le one rx ry px py (Nat.le_of_eq eq)
    rw [eq,Nat.sub_self] at h
    exact False.elim (ne (Option.some.inj h))
  · exact .inr ⟨gt,prefix_of_le one ry rx py px (Nat.le_of_lt gt)⟩
end Chain

variable {Site I O E S J : Type} [DecidableEq Site]
    (c : Circuit Site I O E S) (entry : J → Site × I)

abbrev Letter (J E : Type) := (J ⊕ E) × (J ⊕ E)
def cross (i j : J) : Letter J E := (.inl i,.inl j)

variable [DecidableEq J] (inj : Function.Injective entry)
    (out : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (W : J → Bool) (r : J → S) (s : Site → S)

def Bad (w : List (Letter J E)) : Prop :=
  wrappedQuotient c entry W r s w ∧
  ¬ ∃ calls, Decorated w calls ∧ accepts (DirectedWiring.hidden c entry) s calls

def Safe : Prop := ∀ w, wrappedQuotient c entry W r s w ↔
  ∃ calls, Decorated w calls ∧ accepts (DirectedWiring.hidden c entry) s calls

include inj out in
theorem bad_iff (w : List (Letter J E)) :
    Bad c entry W r s w ↔
      Legal (WithExtra (strict c entry) (extra c entry) W) s w ∧ ¬ Legal (strict c entry) s w := by
  unfold Bad
  rw [wrapped_quotient_iff _ _ inj out,actual_eq _ _ inj,← strict_legal_iff]

include inj out in
theorem safe_iff :
    Safe c entry W r s ↔ ∀ w, ¬ Bad c entry W r s w := by
  unfold Safe Bad
  constructor
  · intro safe w h
    exact h.2 ((safe w).mp h.1)
  · intro no w
    constructor
    · exact fun h => Classical.byContradiction fun hn => no w ⟨h,hn⟩
    · rw [wrapped_quotient_iff _ _ inj out,actual_eq _ _ inj,← strict_legal_iff]
      exact legal_mono (fun _ _ _ t => Or.inl t) _ _

omit [DecidableEq J] in
theorem no_strict_cross {i j : J} (ne : i ≠ j) :
    ¬ Legal (strict c entry) s [cross i j] := by
  rintro ⟨_,(⟨eq,_⟩|⟨_,eq,_⟩),_⟩
  · exact ne (Sum.inl.inj eq)
  · cases eq

include inj out in
theorem bad_cross {i j : J} {t : Site → S} (ne : i ≠ j)
    (openJ : W j = false) (go : moved c entry s (cross i j) t) :
    Bad c entry W r s [cross i j] :=
  (bad_iff c entry inj out W r s _).mpr
    ⟨⟨t,.inr ⟨j,openJ,rfl,go⟩,trivial⟩,no_strict_cross c entry s ne⟩

include inj out in
/-- Either the first or the second public gate is a forced endpoint of a
    one-letter counterexample. The common end store can differ from s. -/
theorem forced_gate {A : Config Site I E S → Prop}
    (one : BoundedPred (advance c) A 1)
    {i j : J} (ne : i ≠ j)
    (ai : A (DirectedWiring.entryState entry i s))
    (aj : A (DirectedWiring.entryState entry j s))
    {o : E} {t : Site → S}
    (ci : DirectedWiring.completes c entry i s o t)
    (cj : DirectedWiring.completes c entry j s o t) :
    (moved c entry s (cross i j) s ∧
      ∀ W, W j = false → Bad c entry W r s [cross i j]) ∨
    (moved c entry s (cross j i) s ∧
      ∀ W, W i = false → Bad c entry W r s [cross j i]) := by
  obtain ⟨_,pi⟩ := ci
  obtain ⟨_,pj⟩ := cj
  have distinct : DirectedWiring.entryState (E := E) entry i s ≠
      DirectedWiring.entryState entry j s := by
    intro eq
    exact ne (Sum.inl.inj (public_pos_injective (E := E) entry inj
      (a₁ := .inl i) (a₂ := .inl j) (congrArg Config.position eq)))
  rcases chain one ⟨_,0,ai,rfl⟩ ⟨_,0,aj,rfl⟩ distinct pi pj with ⟨lt,h⟩|⟨lt,h⟩
  · have go : moved c entry s (cross i j) s := ⟨_,Nat.sub_pos_of_lt lt,h⟩
    exact .inl ⟨go,fun W openJ => bad_cross c entry inj out W r s ne openJ go⟩
  · have go : moved c entry s (cross j i) s := ⟨_,Nat.sub_pos_of_lt lt,h⟩
    exact .inr ⟨go,fun W openI => bad_cross c entry inj out W r s (Ne.symm ne) openI go⟩

section SingleMask
variable (g : Bool → Site × I) (far near : Bool)
    (aux : Bool → S) (mask : Bool → Bool)

/-- Allowing only the far endpoint means that all safe non-idle prefixes
    after the last completion can be concatenated at that endpoint. -/
def Context (u : Site → S) := u=s ∨ moved c g s (cross far far) u

theorem extend_context {u v : Site → S}
    (h : Context c s g far u) (go : moved c g u (cross far far) v) :
    Context c s g far v := by
  right
  rcases h with rfl|⟨m,pos,p⟩
  · exact go
  · obtain ⟨n,_,q⟩ := go
    exact ⟨m+n,Nat.add_pos_left pos _,transaction_compose _ _ _ _ _ _ p q⟩

variable (ginj : Function.Injective g)
    (diff : near ≠ far) (covered : mask near = true) (free : mask far = false)

include ginj out diff free in
/-- The self-stop may change the retained store. The following cross
    remains forbidden under every strict interpretation of that stop. -/
theorem short_failure {u v : Site → S}
    (h : Context c s g far u) (go : moved c g u (cross near far) v) :
    Bad c g mask aux s [cross near far] ∨
    Bad c g mask aux s [cross far far,cross near far] := by
  rcases h with rfl|path
  · exact .inl (bad_cross c g ginj out mask aux _ diff free go)
  · right
    apply (bad_iff c g ginj out mask aux s _).mpr
    refine ⟨⟨u,.inr ⟨far,free,rfl,path⟩,v,.inr ⟨far,free,rfl,go⟩,trivial⟩,?_⟩
    rintro ⟨t,(idle|⟨_,eq,_⟩),tail⟩
    · exact no_strict_cross c g t diff tail
    · cases eq

include ginj out diff free covered in
/-- It suffices that the reset promise hold on the indicated contexts.
    No predecessor bound is needed for this second result. -/
theorem singleton_iff (o : E)
    (reset : ∀ u, Context c s g far u → ∀ i,
      (DirectedWiring.hidden c g).cross i u = some (o,s)) :
    Safe c g mask aux s ↔
      ¬ (Bad c g mask aux s [cross near far] ∨
         Bad c g mask aux s [cross far far,cross near far]) := by
  rw [safe_iff c g ginj out]
  constructor
  · intro no h
    exact h.elim (no _) (no _)
  · intro ok w h
    obtain ⟨steps,impossible⟩ := (bad_iff c g ginj out _ _ _ _).mp h
    apply impossible
    suffices recover : ∀ u, Context c s g far u →
        Legal (WithExtra (strict c g) (extra c g) mask) u w → Legal (strict c g) s w from
      recover s (.inl rfl) steps
    clear steps impossible h
    induction w with
    | nil => intro _ _ _; trivial
    | cons a w ih =>
      rintro u hu ⟨v,(st|⟨j,pub,dst,mv⟩),tail⟩
      · rw [strict_step_iff] at st
        rcases st with ⟨eq,rfl⟩|⟨i,o',rfl,done⟩
        · exact ⟨s,.inl ⟨eq,rfl⟩,ih _ hu tail⟩
        · rw [reset u hu i] at done
          cases Option.some.inj done
          exact ⟨s,(strict_step_iff _ _ _ _ _).mpr
            (.inr ⟨i,o,rfl,reset s (.inl rfl) i⟩),ih _ (.inl rfl) tail⟩
      · have eq : j=far := by
          by_cases hj : j=near
          · rw [hj,covered] at pub; contradiction
          cases near <;> cases far <;> cases j <;> first | rfl | contradiction
        subst j
        rcases a with ⟨src,tgt⟩
        change tgt = .inl far at dst
        subst tgt
        cases src with
        | inr e =>
          obtain ⟨n,pos,p⟩ := mv
          cases n with
          | zero => omega
          | succ n => simp [run,publicPos,advance] at p
        | inl i =>
          by_cases hi : i=near
          · subst i
            exact False.elim (ok (short_failure c out s g far near aux mask ginj diff free hu mv))
          have eqi : i=far := by
            cases near <;> cases far <;> cases i <;> first | rfl | contradiction
          subst i
          exact ⟨s,.inl ⟨rfl,rfl⟩,ih _ (extend_context c s g far hu mv) tail⟩
end SingleMask

include inj out in
theorem unsafe_empty {A : Config Site I E S → Prop}
    (one : BoundedPred (advance c) A 1)
    {i j : J} (ne : i ≠ j)
    (ai : A (DirectedWiring.entryState entry i s))
    (aj : A (DirectedWiring.entryState entry j s))
    {o : E} {t : Site → S}
    (ci : DirectedWiring.completes c entry i s o t)
    (cj : DirectedWiring.completes c entry j s o t) :
    ¬ Safe c entry (fun _ => false) r s := by
  rw [safe_iff c entry inj out]
  intro none
  rcases forced_gate c entry inj out r s one ne ai aj ci cj with ⟨_,h⟩|⟨_,h⟩
  · exact none _ (h _ rfl)
  · exact none _ (h _ rfl)

namespace Both
/-! A fully injective example in which both gates are necessary.
    Its chain is B₁ → A₀ → B₀ → A₁ → exit₀. -/

def board : Circuit Unit Bool (Bool ⊕ Unit) Unit Bool where
  component _ := ⟨fun i b =>
    match i,b with
    | true,true   => some (.inl false,false)
    | false,false => some (.inl true,false)
    | true,false  => some (.inl false,true)
    | false,true  => some (.inr (),false)⟩
  wire _ w := match w with
    | .inl i => .inlet () i
    | .inr _ => .exit ()

def gate (i : Bool) := ((),i)
def state (b : Bool) := fun _ : Unit => b
def start (i b : Bool) : Config Unit Bool Unit Bool :=
  DirectedWiring.entryState gate i (state b)

def prev (y : Config Unit Bool Unit Bool) : Config Unit Bool Unit Bool :=
  match y.position with
  | .exit _ => start false true
  | .inlet _ true => start false false
  | .inlet _ false => start true (!y.retained ())

theorem inverse {x y} (h : advance board x = some y) : prev y = x := by
  rcases x with ⟨p,u⟩
  have eq : u = state (u ()) := by funext i; cases i; rfl
  rw [eq] at h ⊢
  cases p with
  | exit e => contradiction
  | inlet j i =>
    cases j
    cases i <;> cases b : u () <;> rw [b] at h <;> exact (congrArg prev (Option.some.inj h)).symm

theorem one : BoundedPred (advance board) (fun _ => True) 1 := by
  intro y
  exact ⟨[prev y],by simp,fun x _ h => by simp [inverse h]⟩

theorem restored (i b : Bool) : DirectedWiring.completes board gate i (state b) () (state false) := by
  cases i <;> cases b
  · exact ⟨3,rfl⟩
  · exact ⟨1,rfl⟩
  · exact ⟨2,rfl⟩
  · exact ⟨4,rfl⟩

theorem outlet (o : Unit) : ∃ i p, board.wire i p = .exit o :=
  ⟨(),.inr (),rfl⟩

theorem injective : Function.Injective gate := fun _ _ eq => congrArg Prod.snd eq

theorem necessary (mask : Bool → Bool) (aux : Bool → Bool)
    (ok : Safe board gate mask aux (state false)) : mask true = true ∧ mask false = true := by
  rw [safe_iff board gate injective outlet] at ok
  constructor
  · cases e : mask true with
    | true => rfl
    | false => exact False.elim (ok _ (bad_cross board gate injective outlet mask aux _
        (i := false) (j := true) (t := state false) (by decide) e ⟨1,by decide,rfl⟩))
  · cases e : mask false with
    | true => rfl
    | false => exact False.elim (ok _ (bad_cross board gate injective outlet mask aux _
        (i := true) (j := false) (t := state true) (by decide) e ⟨1,by decide,rfl⟩))

end Both

#print axioms chain
#print axioms forced_gate
#print axioms unsafe_empty
#print axioms singleton_iff
#print axioms Both.one
#print axioms Both.restored
#print axioms Both.necessary
end PriorArt.BoundaryInjective
