import UMCFormal

/-!
# An obstruction for uncoupled, single-inlet marble networks

A track element has its own fixed stack of successive destinations. This
allows arbitrary local state at a single inlet, including a fixed wire,
an alternator, or a nonperiodic stack. Distinct inlets cannot change each
other's stacks. Inputs and exits are positions, not additional signals that
can modify a track. There is no bound on the number of positions.

This is a special case of the abelian network principle. See Bond and
Levine, *Abelian Networks I. Foundations and Examples* (arXiv:1309.3445).

The auxiliary bag of waiting visits is only a proof device. Both orders in
`serial_exchange` are ordinary serial experiments with one marble.
-/

namespace SingleInlet

abbrev Position (V E : Type) := V ⊕ E
abbrev Network (V E : Type) := V → Nat → Position V E

variable {V E : Type} [DecidableEq V] [DecidableEq E]
variable {N : Network V E}

def add {X : Type} [DecidableEq X] (f : X → Nat) (x : X) : X → Nat :=
  fun i => f i + if i = x then 1 else 0

private theorem swap_add {X : Type} [DecidableEq X] (f : X → Nat) (x y : X) :
    add (add f x) y = add (add f y) x := by
  funext i
  simp only [add]
  omega

/-- Follow the marble to an exit. The stack at v advances exactly once
    when the marble enters v. A run is finite by construction. -/
inductive Run (N : Network V E) : (V → Nat) → Position V E → (V → Nat) → E → Prop
  | exit (c : V → Nat) (e : E) : Run N c (.inr e) c e
  | visit {c d : V → Nat} {v : V} {e : E} :
      Run N (add c v) (N v (c v)) d e → Run N c (.inl v) d e

private structure State (V E : Type) where
  count : V → Nat
  bag : Position V E → Nat

private def fire (N : Network V E) (s : State V E) (v : V) : State V E :=
  ⟨add s.count v,
   add (fun i => s.bag i - if i = .inl v then 1 else 0) (N v (s.count v))⟩

private inductive Step (N : Network V E) : State V E → State V E → Prop
  | atVertex {s : State V E} (v : V) (ready : 0 < s.bag (.inl v)) :
      Step N s (fire N s v)

private inductive Path (N : Network V E) : State V E → State V E → Prop
  | nil (s : State V E) : Path N s s
  | more {a b c : State V E} : Step N a b → Path N b c → Path N a c

private theorem trans {a b c : State V E}
    (p : Path N a b) (q : Path N b c) : Path N a c := by
  induction p with
  | nil => exact q
  | more step _ ih => exact .more step (ih q)

private theorem still_ready (N : Network V E) (s : State V E) {v w : V}
    (ne : v ≠ w) (h : 0 < s.bag (.inl v)) :
    0 < (fire N s w).bag (.inl v) := by
  simp only [fire, add, Sum.inl.injEq, if_neg ne, Nat.sub_zero]
  omega

private theorem commute (N : Network V E) (s : State V E) {v w : V}
    (ne : v ≠ w) (hv : 0 < s.bag (.inl v)) (hw : 0 < s.bag (.inl w)) :
    fire N (fire N s v) w = fire N (fire N s w) v := by
  unfold fire
  congr 1
  · exact swap_add _ _ _
  · funext i
    simp only [add, if_neg ne, if_neg (Ne.symm ne), Nat.add_zero]
    by_cases a : i = .inl v
    · subst i
      simp only [ite_true, Sum.inl.injEq, if_neg ne]
      omega
    · by_cases b : i = .inl w
      · subst i
        simp only [ite_true, Sum.inl.injEq, if_neg (Ne.symm ne)]
        omega
      · simp only [if_neg a, if_neg b]
        omega

private theorem diamond {a b c : State V E} (p : Step N a b) (q : Step N a c) :
    b = c ∨ ∃ d, Step N b d ∧ Step N c d := by
  cases p with
  | atVertex v hv =>
    cases q with
    | atVertex w hw =>
      by_cases ne : v = w
      · subst w
        exact .inl rfl
      refine .inr ⟨_, .atVertex w (still_ready N _ (Ne.symm ne) hw), ?_⟩
      rw [commute N _ ne hv hw]
      exact .atVertex v (still_ready N _ ne hv)

/-- Move a chosen legal step to the front of a terminating path.
    The argument never assumes that every schedule terminates. -/
private theorem strip {a b t : State V E} (p : Path N a t)
    (done : ∀ u, ¬Step N t u) (s : Step N a b) : Path N b t := by
  induction p generalizing b with
  | nil => exact False.elim (done _ s)
  | more q tail ih =>
    rcases diamond s q with h | ⟨d, l, r⟩
    · exact h.symm ▸ tail
    · exact .more l (ih done r)

private theorem unique {s a b : State V E} (p : Path N s a) (q : Path N s b)
    (da : ∀ u, ¬Step N a u) (db : ∀ u, ¬Step N b u) : a = b := by
  induction p with
  | nil =>
    cases q with
    | nil => rfl
    | more step _ => exact False.elim (da _ step)
  | more step _ ih => exact ih (strip q db step) da

private theorem lift {c d : V → Nat} {x : Position V E} {e : E}
    (p : Run N c x d e) (extra : Position V E → Nat) :
    Path N ⟨c, add extra x⟩ ⟨d, add extra (.inr e)⟩ := by
  induction p with
  | exit => exact .nil _
  | @visit c d v e _ ih =>
    have h : fire N ⟨c, add extra (.inl v)⟩ v =
        ⟨add c v, add extra (N v (c v))⟩ := by
      simp [fire, add]
    refine .more (.atVertex v ?_) ?_
    · simp [add]
    · rw [h]
      exact ih

/-- Multiset of two observations, represented by its multiplicity function. -/
def pair {X : Type} [DecidableEq X] (x y : X) : X → Nat := add (add (fun _ => 0) x) y

private theorem serial {c d f : V → Nat} {x y : Position V E} {e g : E}
    (p : Run N c x d e) (q : Run N d y f g) :
    Path N ⟨c, pair x y⟩ ⟨f, pair (.inr e) (.inr g)⟩ := by
  unfold pair
  rw [swap_add _ x y]
  refine trans (lift p (add (fun _ => 0) y)) ?_
  rw [swap_add _ y (.inr e)]
  exact lift q _

private theorem terminal (N : Network V E) (f : V → Nat) (e g : E) :
    ∀ u, ¬ Step N ⟨f, pair (.inr e) (.inr g)⟩ u := by
  intro u h
  cases h with
  | atVertex v ready => simp [pair, add] at ready

/-- If both serial orders terminate, exchanging the inputs preserves
    every vertex's visit count and the multiplicity of every exit. -/
theorem serial_exchange {c d d' f f' : V → Nat} {x y : Position V E} {e g j k : E}
    (p : Run N c x d e) (q : Run N d y f g)
    (r : Run N c y d' j) (s : Run N d' x f' k) :
    f = f' ∧ pair e g = pair j k := by
  have u := serial p q
  have v := serial r s
  have eq : pair y x = pair x y := swap_add _ _ _
  rw [eq] at v
  have same := unique u v (terminal N f e g) (terminal N f' j k)
  refine ⟨congrArg State.count same, ?_⟩
  funext a
  have ha := congrArg (fun z => z.bag (.inr a)) same
  simpa only [pair, add, Sum.inr.injEq] using ha

/-- Start in state zero. S branches on the old bit and toggles it.
    T also toggles it but always leaves through the same exit.
    Even these two length-two tests already rule out every such network. -/
theorem no_shared_toggle (N : Network V E) (initial : V → Nat)
    (S T : Position V E) (s₀ s₁ t : E) (distinct : s₀ ≠ s₁) :
    ¬ ∃ a b c d,
      Run N initial S a s₀ ∧ Run N a T b t ∧
      Run N initial T c t ∧ Run N c S d s₁ := by
  rintro ⟨a, b, c, d, p, q, r, s⟩
  have h := congrFun (serial_exchange p q r s).2 s₀
  simp only [pair, add, if_neg distinct, ite_true] at h
  omega

open UMCFormal

/-- An implementation may use any representation of the shared bit. Each
    admitted call has to reach the specified outlet and leave a representation
    of the next bit. Extra memory, even if it changes, is allowed. -/
def Implements {V : Type} [DecidableEq V] (N : Network V Exit)
    (inlet : Entry → Position V Exit) (ready : (V → Nat) → Bool → Prop) : Prop :=
  (∃ start, ready start false) ∧
  ∀ c b, ready c b → ∀ input, ∃ d,
    Run N c (inlet input) d (primitive input b).1 ∧ ready d (primitive input b).2

/-- No rewiring of independent single-inlet stacks realizes UMC's primitive.
    Two calls in either order, starting at zero, already give a contradiction. -/
theorem no_implementation {V : Type} [DecidableEq V] (N : Network V Exit)
    (inlet : Entry → Position V Exit) (ready : (V → Nat) → Bool → Prop) :
    ¬ Implements N inlet ready := by
  rintro ⟨⟨c, initial⟩, call⟩
  obtain ⟨s, firstS, hs⟩ := call c false initial .switch
  obtain ⟨t, firstT, ht⟩ := call c false initial .line
  obtain ⟨st, lastT, _⟩ := call s true hs .line
  obtain ⟨ts, lastS, _⟩ := call t true ht .switch
  exact no_shared_toggle N c (inlet .switch) (inlet .line) .zero .one .line
    (by decide) ⟨s, st, t, ts, firstS, lastT, firstT, lastS⟩

#print axioms serial_exchange
#print axioms no_shared_toggle
#print axioms no_implementation
end SingleInlet
