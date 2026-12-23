import LanguageTensor

/-!
# Routing classes for directed gadgets

A connection graph's connected components are equivalence classes of
location labels. Ani et al., *Trains, Games, and Complexity* §1.2,
require at most one input location per such class. We retain this
restriction while interpreting a class with no inlet as a terminal
location. An injected public observer can subsequently distinguish
actual goal, dead-end and fault sinks.

This is a translation of directed routing classes, NOT an
identification with Chung et al.'s unrestricted quotient-language
closure. The latter admits additional self-loops and choices.
-/
namespace PriorArt.DirectedQuotient
open Network IOLanguage LanguageTensor

abbrev Port (Site I O : Type) := Site × (I ⊕ O)

structure ClassMap (Site I O C : Type) where
  inlet : Site → I → C
  outlet : Site → O → C

def ClassMap.ofPort (m : ClassMap Site I O C) : Port Site I O → C
  | (i,.inl p) => m.inlet i p
  | (i,.inr o) => m.outlet i o

/-- Equality of class labels induces precisely an equivalence relation
    on the original tagged port set. -/
def ClassMap.connected (m : ClassMap Site I O C) (a b : Port Site I O) : Prop :=
  m.ofPort a = m.ofPort b

theorem ClassMap.connection_equivalence (m : ClassMap Site I O C) :
    Equivalence m.connected where
  refl := fun _ => rfl
  symm := fun h => h.symm
  trans := fun h g => h.trans g

/-- Ani's branchless condition: distinct input locations cannot lie in
    one connected class. Nothing prevents arbitrarily many outputs in
    the same class, so deterministic merging is retained. -/
def branchless (m : ClassMap Site I O C) : Prop :=
  ∀ i p j q, m.inlet i p = m.inlet j q → i=j ∧ p=q

/-- Each physical class has an explicit routing destination. Ingress is
    equivalent to class membership, so hidden choice of another site is
    impossible. A terminal label need not name a successful output. -/
structure Admissible (Site I O E C : Type) where
  classes : ClassMap Site I O C
  destination : C → Network.Position Site I E
  ingress : ∀ k i p, destination k = .inlet i p ↔ classes.inlet i p = k

namespace Admissible

def wire (q : Admissible Site I O E C) : Site → O → Network.Position Site I E :=
  fun i o => q.destination (q.classes.outlet i o)

theorem input_destination (q : Admissible Site I O E C) (i : Site) (p : I) :
    q.destination (q.classes.inlet i p) = .inlet i p :=
  (q.ingress _ i p).mpr rfl

theorem unique_inlet (q : Admissible Site I O E C) : branchless q.classes := by
  intro i p j r h
  have a := q.input_destination i p
  have b := q.input_destination j r
  rw [h] at a
  have e := a.symm.trans b
  cases e
  exact ⟨rfl,rfl⟩

theorem terminal_no_inlet (q : Admissible Site I O E C) (k : C) (out : E) :
    q.destination k = .exit out → ∀ i p, q.classes.inlet i p ≠ k := by
  intro h i p e
  have step := (q.ingress k i p).mpr e
  rw [h] at step
  contradiction

/-- Conversely a class with no inlet necessarily has a terminal
    label in this model. The label may name a dead-end or goal. -/
theorem no_inlet_terminal (q : Admissible Site I O E C) (k : C)
    (none : ∀ i p, q.classes.inlet i p ≠ k) :
    ∃ out, q.destination k = .exit out := by
  cases h : q.destination k with
  | exit out => exact ⟨out,rfl⟩
  | inlet i p => exact (none i p ((q.ingress k i p).mp h)).elim

end Admissible

/-- Given abstract class labels and only Ani's at-most-one-inlet
    condition, reconstruct the deterministic routing function. The
    terminal label for an inlet-free class is the class itself. This
    is a mathematical construction, not an executable search for an
    arbitrary undecidable class map. -/
noncomputable def fromClasses (m : ClassMap Site I O C)
    (h : branchless m) : Admissible Site I O C C := by
  classical
  let dest : C → Network.Position Site I C := fun k =>
    if ex : ∃ pair : Site × I, m.inlet pair.1 pair.2 = k then
      .inlet (Classical.choose ex).1 (Classical.choose ex).2
    else .exit k
  refine ⟨m,dest,?_⟩
  intro k i p
  by_cases ex : ∃ pair : Site × I, m.inlet pair.1 pair.2 = k
  · have witness := Classical.choose_spec ex
    simp only [dest,dif_pos ex]
    constructor
    · intro eq
      cases eq
      exact witness
    · intro hit
      obtain ⟨a,b⟩ := h _ _ i p (witness.trans hit.symm)
      rw [a,b]
  · simp only [dest,dif_neg ex]
    constructor
    · intro impossible; contradiction
    · intro hit; exact (ex ⟨(i,p),hit⟩).elim

/-- Starting from the actual equivalence relation used to connect
    tagged physical locations, not a preexisting routing function. -/
def quotientClasses (r : Setoid (Port Site I O)) :
    ClassMap Site I O (Quotient r) :=
  ⟨fun i p => Quotient.mk r (i,.inl p),
   fun i o => Quotient.mk r (i,.inr o)⟩

theorem quotient_branchless_iff (r : Setoid (Port Site I O)) :
    branchless (quotientClasses r) ↔
      ∀ i p j q, r.r (i,.inl p) (j,.inl q) → i=j ∧ p=q := by
  constructor
  · intro h i p j q e
    exact h i p j q (Quotient.sound e)
  · intro h i p j q eq
    exact h i p j q (Quotient.exact eq)

/-- Every input/output equivalence-class wiring meeting the at-most-one
    input condition yields a deterministic routing model. The terminal
    class remains fully identified rather than collapsing all dead ends. -/
noncomputable def fromEquivalence (r : Setoid (Port Site I O))
    (h : ∀ i p j q, r.r (i,.inl p) (j,.inl q) → i=j ∧ p=q) :
    Admissible Site I O (Quotient r) (Quotient r) :=
  fromClasses (quotientClasses r) ((quotient_branchless_iff r).mpr h)

theorem quotient_connections_exact (r : Setoid (Port Site I O))
    (x y : Port Site I O) :
    (quotientClasses r).connected x y ↔ r.r x y := by
  rcases x with ⟨i,px⟩
  rcases y with ⟨j,py⟩
  cases px <;> cases py <;>
    exact ⟨Quotient.exact,Quotient.sound⟩

/-- A path built only from original tagged visits and class membership.
    It ends at a class with no inlet, identified by its declared terminal
    label. Intermediate class membership is not arbitrary equivalence
    closure over paths; it must name the unique matching inlet. -/
inductive ClassRoute (q : Admissible Site I O E C) :
    C → List (Visit Site I O) → E → Prop where
  | done (k : C) (out : E) (h : q.destination k = .exit out) :
    ClassRoute q k [] out
  | more (k : C) (i : Site) (p : I) (o : O)
      (h : q.classes.inlet i p = k)
      (tail : ClassRoute q (q.classes.outlet i o) xs out) :
      ClassRoute q k (⟨i,p,o⟩::xs) out

/-- The class-adjacency path notion implies the static-wire route grammar. -/
theorem class_route_wire (q : Admissible Site I O E C) (k : C)
    (xs : List (Visit Site I O)) (out : E) (h : ClassRoute q k xs out) :
    Routed q.wire (q.destination k) xs out := by
  induction h with
  | done k out h =>
    rw [h]
    exact .done out
  | more k i p o hit tail ih =>
    rw [(q.ingress k i p).mpr hit]
    exact .more i p o ih

/-- Every directed route in the induced static-wire circuit lifts back
    to precisely a class-adjacency route. This inverse does not choose
    a different hidden continuation, because ingress is an iff. -/
theorem wire_route_class (q : Admissible Site I O E C)
    (k : C) (xs : List (Visit Site I O)) (out : E)
    (h : Routed q.wire (q.destination k) xs out) : ClassRoute q k xs out := by
  generalize e : q.destination k = start at h
  induction h generalizing k with
  | done out => exact .done k out e
  | more i p o tail ih =>
    exact .more k i p o ((q.ingress k i p).mp e) (ih _ rfl)

theorem class_route_iff (q : Admissible Site I O E C)
    (k : C) (xs : List (Visit Site I O)) (out : E) :
    ClassRoute q k xs out ↔ Routed q.wire (q.destination k) xs out :=
  ⟨class_route_wire q k xs out,wire_route_class q k xs out⟩

/-- A public class label for an entry is the class of its named input.
    Its inverse route is unique; one may add injectivity of entry for
    the literal distinct-port version of Ani's definition. -/
inductive ClassExpands (q : Admissible Site I O E C)
    (entry : J → Site × I) : History J E → List (Visit Site I O) → Prop where
  | nil : ClassExpands q entry [] []
  | cons (input : J) (out : E)
      (route : ClassRoute q (q.classes.inlet (entry input).1 (entry input).2)
        segment out)
      (rest : ClassExpands q entry hist tail) :
      ClassExpands q entry ((input,out)::hist) (segment++tail)

theorem class_expands_iff (q : Admissible Site I O E C)
    (entry : J → Site × I) (h : History J E) (xs : List (Visit Site I O)) :
    ClassExpands q entry h xs ↔ Expands q.wire entry h xs := by
  constructor
  · intro exp
    induction exp with
    | nil => exact .nil
    | cons i o r t ih =>
      have route := class_route_wire q _ _ _ r
      rw [q.input_destination] at route
      exact .cons i o route ih
  · intro exp
    induction exp with
    | nil => exact .nil
    | cons i o route rest ih =>
      refine .cons i o (wire_route_class q _ _ _ ?_) ih
      rwa [q.input_destination]

/-- The class-space counterpart of the language-only composition formula.
    All finite traversals through the tensor are checked independently
    in the projected component languages. -/
def classPublic [DecidableEq Site] (q : Admissible Site I O E C)
    (entry : J → Site × I) (l : Site → Language I O) (h : History J E) : Prop :=
  ∃ xs, ClassExpands q entry h xs ∧ tensor l xs

theorem class_public_iff [DecidableEq Site] (q : Admissible Site I O E C)
    (entry : J → Site × I) (l : Site → Language I O) (h : History J E) :
    classPublic q entry l h ↔ publicLanguage q.wire entry l h := by
  constructor
  · rintro ⟨xs,exp,t⟩
    exact ⟨xs,(class_expands_iff q entry h xs).mp exp,t⟩
  · rintro ⟨xs,exp,t⟩
    exact ⟨xs,(class_expands_iff q entry h xs).mpr exp,t⟩

/-- Exact operational bridge for every finite observed public history
    under the unique-inlet class condition. -/
theorem class_execution_iff [DecidableEq Site] (q : Admissible Site I O E C)
    (components : Site → Component S I O)
    (entry : J → Site × I) (s : Site → S) (h : History J E) :
    accepts (DirectedWiring.hidden ⟨components,q.wire⟩ entry) s h ↔
      classPublic q entry (fun j => behavior (components j) (s j)) h :=
  (public_language_iff ⟨components,q.wire⟩ entry s h).trans
    (class_public_iff q entry _ h).symm

/-- Conversely, a deterministic wire function determines a canonical
    branchless class map: a tagged inlet is its own destination class,
    and each outlet's class is its wire destination. Exit classes carry
    their declared external label. -/
def fromWire (w : Site → O → Network.Position Site I E) :
    Admissible Site I O E (Network.Position Site I E) where
  classes := ⟨fun i p => .inlet i p,w⟩
  destination := id
  ingress := by
    intro k i p
    exact ⟨Eq.symm,Eq.symm⟩

theorem wire_roundtrip (w : Site → O → Network.Position Site I E) :
    (fromWire w).wire = w := rfl

theorem wire_branchless (w : Site → O → Network.Position Site I E) :
    branchless (fromWire w).classes := (fromWire w).unique_inlet

/-- A counterexample to removing the unique-inlet condition: two
    different inlets connected to the same class cannot both be
    faithfully represented by a deterministic destination. -/
def badClasses : ClassMap Bool Unit Unit Unit :=
  ⟨fun _ _ => (),fun _ _ => ()⟩

theorem bad_not_branchless : ¬ branchless badClasses := by
  intro h
  have e := (h false () true () rfl).1
  cases e

theorem bad_no_destination :
    ¬ ∃ q : Admissible Bool Unit Unit Unit Unit, q.classes = badClasses := by
  rintro ⟨q,e⟩
  have valid := q.unique_inlet
  rw [e] at valid
  exact bad_not_branchless valid

#print axioms ClassMap.connection_equivalence
#print axioms Admissible.unique_inlet
#print axioms Admissible.no_inlet_terminal
#print axioms fromClasses
#print axioms quotient_branchless_iff
#print axioms fromEquivalence
#print axioms quotient_connections_exact
#print axioms class_route_iff
#print axioms class_expands_iff
#print axioms class_execution_iff
#print axioms wire_roundtrip
#print axioms bad_no_destination
end PriorArt.DirectedQuotient
