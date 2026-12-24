import LabelCutQuotient

/-! Finite separating words when all public calls complete.
The key is symmetry of one-step enabled-label inclusion. The search graph
needs only an actual store and a sink. Partition refinement bounds the
extra suffix, independently of the path to the first change of residual. -/
namespace PriorArt.Sharp
open SelectiveResidual LabelCutForward

variable {S L : Type} {D R : S → L → S → Prop}

def Same (D : S → L → S → Prop) (s t : S) : Prop :=
  ∀ h, Legal D s h ↔ Legal D t h

def Agree (D : S → L → S → Prop) (k : Nat) (s t : S) : Prop :=
  ∀ h : List L, h.length ≤ k → (Legal D s h ↔ Legal D t h)

/-- A colouring by q values which never identifies two different residuals.
It may overcount; taking one colour per language gives the sharp bound. -/
def Covers (D : S → L → S → Prop) (q : Nat) : Prop :=
  ∃ f : S → Fin q, ∀ s t, f s = f t → Same D s t

def Balanced (D : S → L → S → Prop) : Prop :=
  ∀ s t, (∀ a u, D s a u → ∃ v, D t a v) → ∀ a v, D t a v → ∃ u, D s a u

theorem cancel (fn : Functional D) {s a t} (h : D s a t) (w) :
    Legal D s (a::w) ↔ Legal D t w := by
  constructor
  · rintro ⟨u,st,tail⟩
    rw [fn _ _ _ _ h st]
    exact tail
  · exact fun tail => ⟨_,h,tail⟩

theorem agree_zero (D : S → L → S → Prop) (s t : S) : Agree D 0 s t := by
  intro h hl
  cases h with
  | nil => exact Iff.rfl
  | cons => simp at hl

theorem one_sided (fn : Functional D) (bal : Balanced D) (k : Nat) (s t : S)
    (inc : ∀ h : List L, h.length ≤ k → Legal D s h → Legal D t h) :
    Agree D k s t := by
  induction k generalizing s t with
  | zero => exact agree_zero _ _ _
  | succ k ih =>
    have front : ∀ a u, D s a u → ∃ v, D t a v := by
      intro a u ha
      obtain ⟨v,hv,_⟩ := inc [a] (by simp) ⟨u,ha,trivial⟩
      exact ⟨v,hv⟩
    intro w hw
    refine ⟨inc w hw,?_⟩
    cases w with
    | nil => exact id
    | cons a w =>
      rintro ⟨v,hv,tail⟩
      obtain ⟨u,hu⟩ := bal s t front a v hv
      have shorter : ∀ x : List L, x.length ≤ k → Legal D u x → Legal D v x :=
        fun x hx hx' => (cancel fn hv x).mp
          (inc (a::x) (by simpa using hx) ⟨_,hu,hx'⟩)
      exact ⟨u,hu,(ih u v shorter w (by simpa using hw)).mpr tail⟩

theorem stable_all (fn : Functional D) (k : Nat)
    (fixed : ∀ s t, Agree D k s t → Agree D (k+1) s t) :
    ∀ s t, Agree D k s t → Same D s t := by
  intro s t hs w
  induction w generalizing s t with
  | nil => exact Iff.rfl
  | cons a w ih =>
    have step (x y : S) (hxy : Agree D k x y) (u : S) (hu : D x a u) :
        ∃ v, D y a v ∧ Agree D k u v := by
      have more := fixed x y hxy
      obtain ⟨v,hv,_⟩ := (more [a] (by simp)).mp ⟨u,hu,trivial⟩
      refine ⟨v,hv,fun h hh => ?_⟩
      rw [← cancel fn hu,← cancel fn hv]
      exact more _ (by simpa using hh)
    constructor
    · rintro ⟨u,hu,tail⟩
      obtain ⟨v,hv,p⟩ := step _ _ hs _ hu
      exact ⟨v,hv,(ih _ _ p).mp tail⟩
    · rintro ⟨v,hv,tail⟩
      obtain ⟨u,hu,p⟩ := step _ _ (fun h hh => (hs h hh).symm) _ hv
      exact ⟨u,hu,(ih _ _ p).mp tail⟩

private theorem distinct_length {A : Type} (l b : List A) (d : l.Nodup) (sub : l ⊆ b) :
    l.length ≤ b.length := by
  classical
  induction l generalizing b with
  | nil => simp
  | cons a l ih =>
    obtain ⟨notmem,tail⟩ := List.nodup_cons.mp d
    have mem := sub (a:=a) (by simp)
    have small := ih (b.erase a) tail (by
      intro x hx
      have ne : x ≠ a := by intro e; subst x; exact notmem hx
      exact (List.mem_erase_of_ne ne).mpr (sub (by simp [hx])))
    rw [List.length_erase_of_mem mem] at small
    have pos := List.length_pos_of_mem mem
    simp; omega

private theorem same_member {k : Nat} {l : List S}
    (sep : l.Pairwise (fun s t => ¬ Agree D k s t))
    {s t} (hs : s ∈ l) (ht : t ∈ l) (same : Agree D k s t) : s=t := by
  induction l with
  | nil => simp at hs
  | cons a l ih =>
    obtain ⟨head,tail⟩ := List.pairwise_cons.mp sep
    rcases List.mem_cons.mp hs with rfl | hs2 <;>
      rcases List.mem_cons.mp ht with rfl | ht
    · rfl
    · exact (head _ ht same).elim
    · exact (head _ hs2 (fun h hh => (same h hh).symm)).elim
    · exact ih tail hs2 ht

/-- Each strict refinement increases the number of classes by at least one. -/
private theorem many_classes (fn : Functional D) (k : Nat) (s t : S)
    (atK : Agree D k s t) (diff : ¬ Same D s t) :
    ∃ l : List S, l.length = k+2 ∧ l.Pairwise (fun x y => ¬ Agree D (k+1) x y) := by
  classical
  induction k with
  | zero =>
    by_cases sep : Agree D 1 s t
    · have no : ¬ ∀ u v, Agree D 0 u v → Agree D 1 u v :=
        fun h => diff (stable_all fn _ h s t atK)
      simp only [Classical.not_forall] at no
      obtain ⟨x,y,_,h⟩ := no
      exact ⟨[x,y],rfl,by simpa using h⟩
    · exact ⟨[s,t],rfl,by simpa using sep⟩
  | succ k ih =>
    obtain ⟨l,hl,sep⟩ := ih (fun x hx => atK x (by omega))
    have no : ¬ ∀ u v, Agree D (k+1) u v → Agree D (k+2) u v :=
      fun h => diff (stable_all fn _ h s t atK)
    simp only [Classical.not_forall] at no
    obtain ⟨x,y,xy,apart⟩ := no
    have tail : l.Pairwise (fun a b => ¬ Agree D (k+2) a b) :=
      sep.imp (fun n m => n (fun w hw => m w (by omega)))
    by_cases fresh : ∀ u ∈ l, ¬ Agree D (k+2) x u
    · exact ⟨x::l,by simp [hl],List.pairwise_cons.mpr ⟨fresh,tail⟩⟩
    simp only [Classical.not_forall,Classical.not_not] at fresh
    obtain ⟨u,hu,xu⟩ := fresh
    refine ⟨y::l,by simp [hl],List.pairwise_cons.mpr ⟨?_,tail⟩⟩
    intro v hv yv
    have eq := same_member sep hu hv (fun w hw =>
      ((xu w (by omega)).symm.trans (xy w hw)).trans (yv w (by omega)))
    subst v
    exact apart (fun w hw => (xu w hw).trans (yv w hw).symm)

theorem refinement_bound (fn : Functional D) {q : Nat} (cov : Covers D q)
    (s t : S) (h : Agree D (q-1) s t) : Same D s t := by
  classical
  by_cases eq : Same D s t
  · exact eq
  obtain ⟨l,len,sep⟩ := many_classes fn _ _ _ h eq
  obtain ⟨f,hf⟩ := cov
  have d : (l.map f).Nodup := by
    apply List.pairwise_map.mpr
    exact sep.imp (fun {x y} n e => n (fun w _ => hf x y e w))
  have bound := distinct_length _ (List.finRange q) d (by intro i _; simp [List.finRange])
  rw [List.length_finRange,List.length_map,len] at bound
  omega

def Compatible (D : S → L → S → Prop) (s : S) (a : L) (t : S) : Prop :=
  ∀ w, Legal D t w ↔ Legal D s (a::w)

theorem small_suffix (fn : Functional D) (bal : Balanced D) {q : Nat} (cov : Covers D q)
    (s : S) (a : L) (t : S) (fail : ¬ Compatible D s a t) :
    ∃ w : List L, w.length ≤ q-1 ∧ Legal D t w ∧ ¬ Legal D s (a::w) := by
  classical
  apply Classical.byContradiction
  intro no
  have inc : ∀ w : List L, w.length ≤ q-1 → Legal D t w → Legal D s (a::w) :=
    fun w hw law => Classical.byContradiction (fun err => no ⟨w,hw,law,err⟩)
  obtain ⟨u,h,_⟩ := inc [] (by simp) trivial
  have eq := refinement_bound fn cov t u (one_sided fn bal _ t u
    (fun w hw law => (cancel fn h w).mp (inc w hw law)))
  exact fail (fun w => (eq w).trans (cancel fn h w).symm)

/-- One vertex per actual store, plus a rejecting sink. -/
def reduced (D R : S → L → S → Prop) : Option S → Option S → Prop
  | none, _ => False
  | some s, none => ∃ a t, R s a t ∧ ¬ Compatible D s a t
  | some s, some t => ∃ a, R s a t ∧ Compatible D s a t

theorem rejecting_path (s : S) (w : List L) (ord : Legal R s w) (bad : ¬ Legal D s w) :
    Reach (reduced D R) (some s) none := by
  classical
  induction w generalizing s with
  | nil => exact (bad trivial).elim
  | cons a w ih =>
    obtain ⟨t,st,tail⟩ := ord
    by_cases h : Compatible D s a t
    · obtain ⟨n,p⟩ := ih t tail (fun x => bad ((h w).mp x))
      exact ⟨n+1,Walk.cons (v:=some t) ⟨a,st,h⟩ p⟩
    · exact ⟨1,Walk.cons (v:=none) ⟨a,t,st,h⟩ (.nil _)⟩

theorem rejecting_word (fn : Functional D) (bal : Balanced D)
    {q : Nat} (cov : Covers D q) (ext : Extends D R)
    {u v : Option S} {n : Nat} (p : Walk (reduced D R) u n v) :
    v=none → ∀ s, u=some s → ∃ w : List L, w.length ≤ n+(q-1) ∧
      Legal R s w ∧ ¬ Legal D s w := by
  induction p with
  | nil => rintro rfl _ h; cases h
  | @cons u v n z step _ ih =>
    rintro rfl s rfl
    cases v with
    | none =>
      obtain ⟨a,t,h,fail⟩ := step
      obtain ⟨w,len,law,bad⟩ := small_suffix fn bal cov s a t fail
      exact ⟨a::w,by simp; omega,⟨t,h,legal_mono ext _ _ law⟩,bad⟩
    | some t =>
      obtain ⟨a,h,good⟩ := step
      obtain ⟨w,len,law,bad⟩ := ih rfl t rfl
      exact ⟨a::w,by simp; omega,⟨t,h,law⟩,fun x => bad ((good w).mpr x)⟩

theorem reduced_iff (fn : Functional D) (bal : Balanced D)
    {q : Nat} (cov : Covers D q) (ext : Extends D R) (s : S) :
    (∀ w, Legal R s w ↔ Legal D s w) ↔ ¬ Reach (reduced D R) (some s) none := by
  constructor
  · rintro same ⟨_,p⟩
    obtain ⟨w,_,h,b⟩ := rejecting_word fn bal cov ext p rfl s rfl
    exact b ((same w).mp h)
  · intro no w
    exact ⟨fun h => Classical.byContradiction (fun b => no (rejecting_path _ _ h b)),
      legal_mono ext _ _⟩

theorem sharp_bound (fn : Functional D) (bal : Balanced D)
    {q : Nat} (cov : Covers D q) (ext : Extends D R)
    (states : List S) (all : ∀ s, s ∈ states) (s : S)
    (bad : ¬ ∀ w, Legal R s w ↔ Legal D s w) :
    ∃ w : List L, w.length ≤ states.length + q - 1 ∧ Legal R s w ∧ ¬ Legal D s w := by
  classical
  have reach := Classical.byContradiction (fun no => bad ((reduced_iff fn bal cov ext s).mpr no))
  have covers : ∀ u v, reduced D R u v → u ∈ states.map some := by
    intro u v h
    cases u with
    | none => exact False.elim h
    | some x => exact List.mem_map.mpr ⟨x,all x,rfl⟩
  obtain ⟨n,len,p⟩ := bounded_reach _ _ covers reach
  obtain ⟨w,l,h,b⟩ := rejecting_word fn bal cov ext p rfl s rfl
  obtain ⟨f,_⟩ := cov
  have pos := (f s).isLt
  rw [List.length_map] at len
  exact ⟨w,by omega,h,b⟩

open Network SelectiveOperational OperationalQuotient IOLanguage BoundaryInsulation
variable {Site I O E J : Type} [DecidableEq Site]
variable (c : Circuit Site I O E S) (entry : J → Site × I)

/-- Totality concerns completed calls, not just primitive rows. -/
def Completes : Prop :=
  ∀ s i, ∃ o t, (DirectedWiring.hidden c entry).cross i s = some (o,t)

theorem completed_balanced (total : Completes c entry) : Balanced (strict c entry) := by
  intro s t inc a v st
  rcases (strict_step_iff c entry t v a).mp st with h | ⟨j,o,rfl,ht⟩
  · exact ⟨s,Or.inl ⟨h.1,rfl⟩⟩
  · obtain ⟨e,u,hu⟩ := total s j
    have orig := (strict_step_iff c entry s u (.inl j,.inr e)).mpr (Or.inr ⟨j,e,rfl,hu⟩)
    obtain ⟨r,hr⟩ := inc _ _ orig
    have eq := (strict_step_iff c entry t r (.inl j,.inr e)).mp hr
    rcases eq with ⟨h,_⟩ | ⟨k,y,eq,hk⟩
    · cases h
    · cases eq
      rw [ht] at hk
      cases hk
      exact ⟨u,orig⟩

theorem sharp_quotient_bound [DecidableEq J] (total : Completes c entry)
    (inject : Function.Injective entry)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (protect : J → Bool) (r : J → S) (s : Site → S)
    (states : List (Site → S)) (all : ∀ x, x ∈ states)
    {q : Nat} (cov : Covers (strict c entry) q)
    (bad : ¬ ∀ h, wrappedQuotient c entry protect r s h ↔
      ∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) s calls) :
    ∃ h, h.length ≤ states.length + q - 1 ∧
      wrappedQuotient c entry protect r s h ∧
      ¬ (∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) s calls) := by
  let D := strict c entry
  let R := WithExtra D (extra c entry) protect
  have obs (h) : wrappedQuotient c entry protect r s h ↔ Legal R s h := by
    have eq := wrapped_quotient_iff c entry inject outlet protect r s h
    rw [actual_eq c entry inject protect r] at eq
    exact eq
  have fail : ¬ ∀ h, Legal R s h ↔ Legal D s h := fun ok => bad
    (fun h => (obs h).trans ((ok h).trans (strict_legal_iff c entry s h)))
  obtain ⟨w,len,law,b⟩ := sharp_bound (LabelCutQuotient.strict_functional c entry)
    (completed_balanced c entry total) cov (fun _ _ _ h => Or.inl h) states all s fail
  exact ⟨w,len,(obs _).mpr law,fun x => b ((strict_legal_iff c entry s _).mpr x)⟩

#print axioms sharp_quotient_bound
#print axioms reduced_iff
end PriorArt.Sharp

namespace PriorArt.Sharp
open SelectiveResidual LabelCutForward
variable {S L J : Type} {D : S → L → S → Prop}

theorem finite_cover (D : S → L → S → Prop) (states : List S)
    (all : ∀ x, x ∈ states) : Covers D states.length := by
  have mem (s : S) := List.mem_iff_get.mp (all s)
  let f := fun s => Classical.choose (mem s)
  have pick (s : S) : states.get (f s) = s := Classical.choose_spec (mem s)
  refine ⟨f,?_⟩
  intro s t eq
  have e : s=t := (pick s).symm.trans ((congrArg states.get eq).trans (pick t))
  cases e; exact fun _ => Iff.rfl

/-- This graph is fixed before seeing the mask. Every D step is free;
each interruption is labelled by its own destination. -/
def smallGraph (D : S → L → S → Prop) (X : J → S → L → S → Prop)
    (u : Option S) (tag : Option J) (v : Option S) : Prop :=
  reduced D (localEdge D X tag) u v

theorem small_permitted (X : J → S → L → S → Prop) (protect : J → Bool) :
    permitted (smallGraph D X) protect = reduced D (WithExtra D X protect) := by
  funext u v
  apply propext
  cases u with
  | none => simp [permitted,smallGraph,reduced]
  | some s =>
    cases v with
    | none =>
      constructor
      · rintro ⟨tag,⟨a,t,h,b⟩,on⟩
        exact ⟨a,t,(permitted_local_iff _ _ _ _ _ _).mp ⟨tag,h,on⟩,b⟩
      · rintro ⟨a,t,h,b⟩
        obtain ⟨tag,st,on⟩ := (permitted_local_iff _ _ _ _ _ _).mpr h
        exact ⟨tag,⟨a,t,st,b⟩,on⟩
    | some t =>
      constructor
      · rintro ⟨tag,⟨a,h,b⟩,on⟩
        exact ⟨a,(permitted_local_iff _ _ _ _ _ _).mp ⟨tag,h,on⟩,b⟩
      · rintro ⟨a,h,b⟩
        obtain ⟨tag,st,on⟩ := (permitted_local_iff _ _ _ _ _ _).mpr h
        exact ⟨tag,⟨a,st,b⟩,on⟩

theorem small_cut (fn : Functional D) (bal : Balanced D)
    {q : Nat} (cov : Covers D q) (X : J → S → L → S → Prop)
    (protect : J → Bool) (s : S) :
    (∀ w, Legal (WithExtra D X protect) s w ↔ Legal D s w) ↔
      ¬ Reach (cutEdge (smallGraph D X) protect) (some s) none := by
  have noFree : ¬ free (smallGraph D X) (some s) none := by
    have eq : WithExtra D X (fun _ => true) = D := by
      funext x a y; simp [WithExtra]
    intro p
    have path : Reach (permitted (smallGraph D X) (fun _ => true)) (some s) none :=
      reach_mono (fun _ _ st => ⟨none,st,trivial⟩) p
    rw [small_permitted,eq] at path
    exact (reduced_iff fn bal cov (fun _ _ _ st => st) s).mp (fun _ => Iff.rfl) path
  rw [← compression_iff _ _ noFree,small_permitted]
  exact reduced_iff fn bal cov (fun _ _ _ st => Or.inl st) s

open Network SelectiveOperational OperationalQuotient IOLanguage BoundaryInsulation
variable {Site I O E : Type} [DecidableEq Site]
variable (c : Circuit Site I O E S) (entry : J → Site × I)

theorem one_class [Subsingleton E] (total : Completes c entry) :
    Covers (strict c entry) 1 := by
  have inc (s t : Site → S) (w) : Legal (strict c entry) s w → Legal (strict c entry) t w := by
    induction w generalizing s t with
    | nil => exact id
    | cons a w ih =>
      rintro ⟨u,st,tail⟩
      rcases (strict_step_iff c entry s u a).mp st with h | ⟨j,o,rfl,_⟩
      · exact ⟨t,Or.inl ⟨h.1,rfl⟩,ih _ _ tail⟩
      · obtain ⟨e,v,hv⟩ := total t j
        have eq := Subsingleton.elim e o
        subst e
        exact ⟨v,(strict_step_iff c entry t v _).mpr (Or.inr ⟨j,o,rfl,hv⟩),ih _ _ tail⟩
  exact ⟨fun _ => 0, fun s t _ w => ⟨inc s t w,inc t s w⟩⟩

variable [DecidableEq J]
theorem small_quotient_cut (total : Completes c entry)
    (inject : Function.Injective entry)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (protect : J → Bool) (r : J → S) (s : Site → S)
    (states : List (Site → S)) (all : ∀ x, x ∈ states) :
    (∀ h, wrappedQuotient c entry protect r s h ↔
      ∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) s calls) ↔
    ¬ Reach (cutEdge (smallGraph (strict c entry) (extra c entry)) protect) (some s) none := by
  rw [← small_cut (LabelCutQuotient.strict_functional c entry)
    (completed_balanced c entry total) (finite_cover _ states all)]
  apply forall_congr'
  intro h
  rw [wrapped_quotient_iff _ _ inject outlet,actual_eq _ _ inject,strict_legal_iff]

theorem one_terminal_bound [Subsingleton E] (total : Completes c entry)
    (inject : Function.Injective entry)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (protect : J → Bool) (r : J → S) (s : Site → S)
    (states : List (Site → S)) (all : ∀ x, x ∈ states)
    (bad : ¬ ∀ h, wrappedQuotient c entry protect r s h ↔
      ∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) s calls) :
    ∃ h, h.length ≤ states.length ∧
      wrappedQuotient c entry protect r s h ∧
      ¬ (∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) s calls) := by
  simpa using sharp_quotient_bound c entry total inject outlet protect r s states all
    (one_class c entry total) bad

theorem twice_bound (total : Completes c entry)
    (inject : Function.Injective entry)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (protect : J → Bool) (r : J → S) (s : Site → S)
    (states : List (Site → S)) (all : ∀ x, x ∈ states)
    (bad : ¬ ∀ h, wrappedQuotient c entry protect r s h ↔
      ∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) s calls) :
    ∃ h, h.length ≤ 2 * states.length - 1 ∧
      wrappedQuotient c entry protect r s h ∧
      ¬ (∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) s calls) := by
  rw [Nat.two_mul]
  exact sharp_quotient_bound c entry total inject outlet protect r s states all
    (finite_cover _ states all) bad

#print axioms small_quotient_cut
#print axioms one_terminal_bound
#print axioms twice_bound
end PriorArt.Sharp
