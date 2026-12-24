import OperationalQuotient

/-!
The two operations at a cut are distinct. Taking a finer first-return
section and then following its unaltered continuations leaves the coarser
return unchanged, even with the exact sum of costs. Allowing a fresh call
can alter the language. With at most one inlet even this extra freedom
is harmless, including with divergence or several distinct exits.
-/
namespace PriorArt.BoundaryCuts

variable {X : Type}

/-- A weighted step can represent a finite route. No determinism is needed
for the coarsening law. The first cut is after at least one step. -/
inductive Hit (R : X → Nat → X → Prop) (A : X → Prop) : X → Nat → X → Prop where
  | last {x y k} (step : R x k y) (atCut : A y) : Hit R A x k y
  | pass {x y z k l} (step : R x k y) (privatePoint : ¬ A y)
      (tail : Hit R A y l z) : Hit R A x (k+l) z

variable {R : X → Nat → X → Prop} {A B : X → Prop}
variable {x y z : X} {k l : Nat}

theorem forget (sub : ∀ u, B u → A u) (p : Hit R A x k y) (b : B y) :
    Hit R B x k y := by
  induction p with
  | last e _ => exact .last e b
  | pass e h _ ih => exact .pass e (fun v => h (sub _ v)) (ih b)

theorem join (sub : ∀ u, B u → A u) (p : Hit R A x k y)
    (h : ¬ B y) (q : Hit R B y l z) : Hit R B x (k+l) z := by
  induction p with
  | last e _ => exact .pass e h q
  | pass e v _ ih =>
    rw [Nat.add_assoc]
    exact .pass e (fun t => v (sub _ t)) (ih h q)

theorem nested (sub : ∀ u, B u → A u) :
    Hit (Hit R A) B x k y ↔ Hit R B x k y := by
  constructor
  · intro p
    induction p with
    | last e h => exact forget sub e h
    | pass e h _ ih => exact join sub e h ih
  · intro p
    induction p with
    | last e h => exact .last (.last e (sub _ h)) h
    | @pass u v w m n e h _ ih =>
      by_cases a : A v
      · exact .pass (.last e a) h ih
      cases ih with
      | last p hb => exact .last (.pass e a p) hb
      | pass p hb q =>
        rw [← Nat.add_assoc]
        exact .pass (.pass e a p) hb q

/-- A fine section need not contain the target section. Intersecting
the observed cuts gives the right common coarsening. -/
theorem common_section (R : X → Nat → X → Prop) (A B : X → Prop) (x y : X) (k : Nat) :
    Hit (Hit R A) (fun u => A u ∧ B u) x k y ↔
    Hit (Hit R B) (fun u => A u ∧ B u) x k y :=
  (nested (fun _ h => h.1)).trans (nested (fun _ h => h.2)).symm

open Common Network SelectiveOperational OperationalQuotient SelectiveResidual
variable {J I O E P S : Type} [DecidableEq J]
variable (c : Circuit J I O E S) (entry : P → J × I)
variable {s t u : J → S} {a : (P ⊕ E) × (P ⊕ E)}

theorem origin (v : moved c entry s a t) : ∃ p, a.1 = .inl p := by
  obtain ⟨n,hp,v⟩ := v
  cases n with
  | zero => omega
  | succ n =>
    cases e : a.1 with
    | inl p => exact ⟨p,rfl⟩
    | inr o => simp [e,publicPos,run,advance] at v

/-- After a return to the same inlet, resuming there produces a path
that was already available by uninterrupted continuation. -/
theorem resume {p : P} {b : P ⊕ E}
    (r : moved c entry s (.inl p,.inl p) t)
    (v : moved c entry t (.inl p,b) u) : moved c entry s (.inl p,b) u := by
  obtain ⟨i,hi,ri⟩ := r
  obtain ⟨j,_,rj⟩ := v
  exact ⟨i+j,by omega,by rw [run_append,ri]; exact rj⟩

/-- The only possible discrepancy after a self-return comes from
a future call at some *other* inlet. -/
def OtherStable (p : P) (s t : J → S) : Prop :=
  ∀ i : P, i ≠ p → ∀ o : E, ∀ u,
    moved c entry t (.inl i,.inr o) u → moved c entry s (.inl i,.inr o) u

theorem suffix {p : P} (r : moved c entry s (.inl p,.inl p) t)
    (other : OtherStable c entry p s t) (w) :
    Legal (strict c entry) t w → Legal (strict c entry) s w := by
  induction w with
  | nil => exact id
  | cons b w ih =>
    rintro ⟨u,(⟨eq,h⟩|⟨o,ho,v⟩),tail⟩
    · subst u
      exact ⟨s,Or.inl ⟨eq,rfl⟩,ih tail⟩
    · obtain ⟨i,hi⟩ := origin c entry v
      have e : b = (.inl i,.inr o) := Prod.ext hi ho
      subst b
      refine ⟨u,Or.inr ⟨o,rfl,?_⟩,tail⟩
      by_cases h : i = p
      · subst i
        exact resume c entry r v
      exact other i h o u v

theorem one_inlet [Subsingleton P] [DecidableEq P]
    (names : Function.Injective entry)
    (outlets : ∀ o, ∃ i j, c.wire i j = .exit o)
    (W : P → Bool) (aux : P → S) :
    ∀ s w, wrappedQuotient c entry W aux s w ↔ Legal (strict c entry) s w := by
  rw [quotient_uniform_iff c entry names outlets W aux]
  rintro p ⟨s,a,t,⟨dest,v⟩,w,tail,bad⟩
  obtain ⟨i,hi⟩ := origin c entry v
  have eq : a = (.inl p,.inl p) := Prod.ext (hi.trans (congrArg Sum.inl (Subsingleton.elim i p))) dest
  subst a
  have st : OtherStable c entry p s t := fun j ne => False.elim (ne (Subsingleton.elim j p))
  exact False.elim (bad ⟨s,Or.inl ⟨rfl,rfl⟩,suffix c entry v st w tail⟩)

#print axioms nested
#print axioms common_section
#print axioms one_inlet
end PriorArt.BoundaryCuts
