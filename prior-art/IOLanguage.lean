import Network

/-!
# Directed deterministic traversal languages

A restricted analogue of Chung et al., *Gadgets and Gizmos* (2026),
§3.3 and the deterministic I/O question in §6.2. Unlike their unrestricted
location-pair language, input and output ports here have distinct types.
We model every completed transaction as an input/output pair. We do
NOT automatically add self-loops, arbitrary concatenation across a
joined public location, or a player choice of output.

For a deterministic component, successful traversal histories form a
prefix-closed language functional in the next input, after every history.
Conversely such a language has a stateful deterministic realization on
its legal histories. This is a behavioral representation (the history
state space may be infinite and the selector noncomputable); for finite
hardware the original component tables and their actual traces remain
the executable witnesses.

These are familiar language/automata ideas specialized to the directed
port model; no novelty claim about the language construction alone.
-/
namespace PriorArt.IOLanguage
open Network

abbrev Event (I O : Type) := I × O
abbrev History (I O : Type) := List (Event I O)

def trace (c : Component S I O) : S → History I O → S → Prop
  | s, [], t => s = t
  | s, (i,o)::rest, t =>
      ∃ u, c.cross i s = some (o,u) ∧ trace c u rest t

def accepts (c : Component S I O) (s : S) (xs : History I O) : Prop :=
  ∃ t, trace c s xs t

theorem trace_split (c : Component S I O) (s t : S) (xs ys : History I O) :
    trace c s (xs++ys) t ↔
    ∃ u, trace c s xs u ∧ trace c u ys t := by
  induction xs generalizing s with
  | nil => simp [trace]
  | cons x xs ih =>
    rcases x with ⟨i,o⟩
    constructor
    · rintro ⟨v,step,path⟩
      obtain ⟨u,first,rest⟩ := (ih v).mp path
      exact ⟨u,⟨v,step,first⟩,rest⟩
    · rintro ⟨u,⟨v,step,first⟩,rest⟩
      exact ⟨v,step,(ih v).mpr ⟨u,first,rest⟩⟩

/-- A complete history determines the local state uniquely, even when a
    different history may lead to the same state. -/
theorem trace_unique (c : Component S I O) (s : S) (xs : History I O)
    {a b : S} (pa : trace c s xs a) (pb : trace c s xs b) : a = b := by
  induction xs generalizing s with
  | nil => exact pa.symm.trans pb
  | cons x xs ih =>
    rcases x with ⟨i,o⟩
    obtain ⟨v,e,p⟩ := pa
    obtain ⟨w,f,q⟩ := pb
    have same : v = w := congrArg Prod.snd (Option.some.inj (e.symm.trans f))
    subst w
    exact ih v p q

theorem prefix_accepted (c : Component S I O) (s : S) (xs ys : History I O)
    (h : accepts c s (xs++ys)) : accepts c s xs := by
  obtain ⟨t,p⟩ := h
  obtain ⟨u,first,_⟩ := (trace_split c s t xs ys).mp p
  exact ⟨u,first⟩

/-- Determinism is at the input after EACH history, not merely the
    absence of ambiguous local syntax. -/
theorem next_functional (c : Component S I O) (s : S) (xs : History I O)
    (i : I) (a b : O)
    (ha : accepts c s (xs++[(i,a)])) (hb : accepts c s (xs++[(i,b)])) :
    a = b := by
  obtain ⟨ta,pa⟩ := ha
  obtain ⟨tb,pb⟩ := hb
  obtain ⟨u,firstA,tailA⟩ := (trace_split c s ta xs [(i,a)]).mp pa
  obtain ⟨v,firstB,tailB⟩ := (trace_split c s tb xs [(i,b)]).mp pb
  have e := trace_unique c s xs firstA firstB
  subst v
  obtain ⟨x,eA,_⟩ := tailA
  obtain ⟨y,eB,_⟩ := tailB
  exact congrArg Prod.fst (Option.some.inj (eA.symm.trans eB))

structure Language (I O : Type) where
  legal : History I O → Prop
  empty : legal []
  prefixClosed : ∀ xs ys, legal (xs++ys) → legal xs
  functional : ∀ xs i a b,
    legal (xs++[(i,a)]) → legal (xs++[(i,b)]) → a = b

def behavior (c : Component S I O) (initial : S) : Language I O where
  legal := accepts c initial
  empty := ⟨initial,rfl⟩
  prefixClosed := prefix_accepted c initial
  functional := next_functional c initial


/-- A legal history represents its residual behavior. Illegal histories
    are not states of this abstract realization. -/
abbrev HistoryState (l : Language I O) := {h : History I O // l.legal h}

def residual (l : Language I O) (h : HistoryState l) : History I O → Prop :=
  fun tail => l.legal (h.val++tail)

/-- Exact correspondence between the derivative by a physical history
    and the behavior of the unique resulting local state. -/
theorem residual_native (c : Component S I O) (s t : S)
    (h tail : History I O) (path : trace c s h t) :
    (behavior c s).legal (h++tail) ↔ (behavior c t).legal tail := by
  constructor
  · rintro ⟨f,p⟩
    obtain ⟨u,first,last⟩ := (trace_split c s f h tail).mp p
    have e := trace_unique c s h first path
    subst u
    exact ⟨f,last⟩
  · rintro ⟨f,p⟩
    exact ⟨f,(trace_split c s f h tail).mpr ⟨t,path,p⟩⟩

/-- Abstract language realization. Selection is logically unique.
    This is NOT the executable code of an arbitrary physical component:
    the existence test may be undecidable for an arbitrary language. -/
noncomputable def realize (l : Language I O) : Component (HistoryState l) I O := by
  classical
  exact ⟨fun i h =>
    if ex : ∃ o, l.legal (h.val++[(i,o)]) then
      let out := Classical.choose ex
      some (out,⟨h.val++[(i,out)],Classical.choose_spec ex⟩)
    else none⟩

theorem realize_one (l : Language I O) (h : HistoryState l) (i : I) (o : O)
    (legal : l.legal (h.val++[(i,o)])) :
    (realize l).cross i h = some (o, ⟨h.val++[(i,o)],legal⟩) := by
  classical
  have ex : ∃ o, l.legal (h.val++[(i,o)]) := ⟨o,legal⟩
  simp only [realize,dif_pos ex]
  have eq := l.functional h.val i (Classical.choose ex) o
    (Classical.choose_spec ex) legal
  cases eq
  rfl

theorem realize_one_inv (l : Language I O) (h t : HistoryState l) (i : I) (o : O)
    (step : (realize l).cross i h = some (o,t)) :
    t.val = h.val++[(i,o)] := by
  classical
  by_cases ex : ∃ o, l.legal (h.val++[(i,o)])
  · simp only [realize,dif_pos ex] at step
    have eq := Option.some.inj step
    have out : Classical.choose ex = o := congrArg Prod.fst eq
    have state := congrArg (fun p : O × HistoryState l => p.2.val) eq
    simpa [out] using state.symm
  · simp [realize,ex] at step

theorem realizes_residual (l : Language I O) (h : HistoryState l)
    (tail : History I O) :
    accepts (realize l) h tail ↔ l.legal (h.val++tail) := by
  induction tail generalizing h with
  | nil =>
    constructor
    · intro _
      simpa using h.property
    · intro _
      exact ⟨h,rfl⟩
  | cons event rest ih =>
    rcases event with ⟨i,o⟩
    constructor
    · rintro ⟨f,mid,step,remainder⟩
      have lh := (ih mid).mp ⟨f,remainder⟩
      rw [realize_one_inv l h mid i o step] at lh
      simpa [List.append_assoc] using lh
    · intro all
      have legal : l.legal (h.val++[(i,o)]) := by
        apply l.prefixClosed _ rest
        simpa [List.append_assoc] using all
      let mid : HistoryState l := ⟨h.val++[(i,o)],legal⟩
      have remaining : l.legal (mid.val++rest) := by simpa [mid,List.append_assoc] using all
      obtain ⟨f,tail⟩ := (ih mid).mpr remaining
      exact ⟨f,mid,realize_one l h i o legal,tail⟩

/-- Every deterministic prefix-closed I/O language is represented by
    its residual-state machine, observed from the empty history. -/
theorem realize_language (l : Language I O) (xs : History I O) :
    (behavior (realize l) ⟨[],l.empty⟩).legal xs ↔ l.legal xs := by
  simpa [behavior] using realizes_residual l ⟨[],l.empty⟩ xs

/-- Equality of residual traversal behavior, rather than equality of
    private state representations. -/
def Equivalent (c : Component S I O) (d : Component T I O) (s : S) (t : T) : Prop :=
  ∀ history, accepts c s history ↔ accepts d t history

/-- Equal traversal languages force the same next output and the same
    residual language. This is the bridge from language equivalence to
    deterministic state refinement. -/
theorem equivalent_step (c : Component S I O) (d : Component T I O)
    (s : S) (t : T) (e : Equivalent c d s t) (i : I) (o : O) (s' : S)
    (step : c.cross i s = some (o,s')) :
    ∃ t', d.cross i t = some (o,t') ∧ Equivalent c d s' t' := by
  have first : trace c s [(i,o)] s' := ⟨s',step,rfl⟩
  obtain ⟨f,t',next,remaining⟩ := (e [(i,o)]).mp ⟨s',first⟩
  refine ⟨t',next,?_⟩
  intro xs
  have second : trace d t [(i,o)] t' := ⟨t',next,rfl⟩
  have left := residual_native c s s' [(i,o)] xs first
  have right := residual_native d t t' [(i,o)] xs second
  exact left.symm.trans ((e ([(i,o)]++xs)).trans right)

theorem equivalent_blocked (c : Component S I O) (d : Component T I O)
    (s : S) (t : T) (e : Equivalent c d s t) (i : I)
    (blocked : c.cross i s = none) : d.cross i t = none := by
  cases h : d.cross i t with
  | none => rfl
  | some p =>
    rcases p with ⟨o,t'⟩
    have reverse : Equivalent d c t s := fun history => (e history).symm
    obtain ⟨s',step,_⟩ := equivalent_step d c t s reverse i o t' h
    rw [blocked] at step
    contradiction

/-- The product relation of local residual languages at each installed
    site, with one common control-token position. It never identifies
    input/output ports or changes the fixed routing function. -/
def ContextEquivalent (c : Circuit Site I O Exit S) (d : Circuit Site I O Exit T)
    (a : Config Site I Exit S) (b : Config Site I Exit T) : Prop :=
  a.position = b.position ∧
  ∀ site, Equivalent (c.component site) (d.component site)
    (a.retained site) (b.retained site)

theorem context_step [DecidableEq Site] (c : Circuit Site I O Exit S)
    (d : Circuit Site I O Exit T) (wiring : c.wire = d.wire)
    (a : Config Site I Exit S) (b : Config Site I Exit T)
    (rel : ContextEquivalent c d a b) :
    match advance c a, advance d b with
    | some a', some b' => ContextEquivalent c d a' b'
    | none, none => True
    | _, _ => False := by
  rcases a with ⟨pos,mem⟩
  rcases b with ⟨pos',mem'⟩
  obtain ⟨eq,loc⟩ := rel
  change pos = pos' at eq
  subst pos'
  cases pos with
  | exit out => trivial
  | inlet i p =>
    cases step : (c.component i).cross p (mem i) with
    | none =>
      have block := equivalent_blocked _ _ _ _ (loc i) p step
      simp [advance,step,block]
    | some value =>
      rcases value with ⟨o,s'⟩
      obtain ⟨t',next,local'⟩ := equivalent_step _ _ _ _ (loc i) p o s' step
      simp only [advance,step,next,Option.map_some]
      constructor
      · change c.wire i o = d.wire i o
        rw [wiring]
      · intro j
        by_cases same : j = i
        · subst j
          simpa using local'
        · simp [update,same,loc j]

/-- Behavioral language equivalence is a congruence for all fixed
    branchless contexts, including feedback. Exact network step counts
    here count **completed component transactions**, not refined internal
    primitive events (the Substitution theorem handles the latter). -/
theorem context_run [DecidableEq Site] (c : Circuit Site I O Exit S)
    (d : Circuit Site I O Exit T) (wiring : c.wire = d.wire)
    (k : Nat) (a : Config Site I Exit S) (b : Config Site I Exit T)
    (rel : ContextEquivalent c d a b) :
    match Common.run (advance c) k a, Common.run (advance d) k b with
    | some a', some b' => ContextEquivalent c d a' b'
    | none, none => True
    | _, _ => False := by
  induction k generalizing a b with
  | zero => exact rel
  | succ k ih =>
    have one := context_step c d wiring a b rel
    cases h : advance c a <;> cases e : advance d b <;> simp [h,e] at one
    · simp [Common.run,h,e]
    · rename_i a' b'
      simpa [Common.run,h,e] using ih a' b' one

/-- Put strict directed ports into a single location sum solely to compare
    against the published unrestricted location-pair language. -/
def strictTraversal (e : Event I O) : (I ⊕ O) × (I ⊕ O) :=
  (.inl e.1,.inr e.2)

def strictLegal (l : Language I O) (xs : List ((I ⊕ O) × (I ⊕ O))) : Prop :=
  ∃ h, l.legal h ∧ h.map strictTraversal = xs

theorem strict_empty (l : Language I O) : strictLegal l [] :=
  ⟨[],l.empty,rfl⟩

theorem no_strict_selfloop (l : Language I O) (p : I ⊕ O) :
    ¬ strictLegal l [(p,p)] := by
  rintro ⟨h,_,eq⟩
  cases h with
  | nil => simp at eq
  | cons e rest =>
    have head := congrArg List.head? eq
    simp [strictTraversal] at head
    cases p <;> simp_all

/-- The raw directed language is not a gizmo under Definition 3.6's
    unrestricted self-loop insertion axiom. This is a genuine semantic
    obstruction, not a contradiction in the published framework: that
    axiom models an agent who can stay put. A deterministic marble
    must not gain an extra legal output merely because a route ended at
    a location. Directed public transactions need a restricted notion. -/
theorem not_unrestricted_selfloop (l : Language I O) (p : I ⊕ O) :
    ¬ (∀ x y : List ((I ⊕ O) × (I ⊕ O)),
      strictLegal l (x++y) → strictLegal l (x++[(p,p)]++y)) := by
  intro insertion
  exact no_strict_selfloop l p (by simpa using insertion [] [] (strict_empty l))

#print axioms no_strict_selfloop
#print axioms not_unrestricted_selfloop
#print axioms equivalent_step
#print axioms equivalent_blocked
#print axioms context_step
#print axioms context_run
#print axioms trace_split
#print axioms trace_unique
#print axioms next_functional
#print axioms residual_native
#print axioms realize_language
end PriorArt.IOLanguage
