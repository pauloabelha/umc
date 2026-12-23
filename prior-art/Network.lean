import Common

/-!
# Components and composition

A network is a collection of local machines and a static output-to-input
wiring function. This is an ideal discrete model, not a mechanical claim.
No external controller sees the global state to decide a transition.

The sole composition operation is connecting ports (including feedback and
merges). A composed component is observed at an external port; its contract
must be derived from the primitive trace. The Common.Simulation theorem
then iterates these transactions. Disjoint state products and frame lemmas
make memory ownership explicit.
-/
namespace PriorArt.Network

open Common

/-- An ideal component owned by one site, with its own typed state and ports. -/
structure Component (State Input Output : Type) where
  cross : Input → State → Option (Output × State)

/-- A transient route is either a literal component inlet or an external exit. -/
inductive Position (Site Input Exit : Type) where
  | inlet (site : Site) (port : Input)
  | exit (port : Exit)

structure Config (Site Input Exit State : Type) where
  position : Position Site Input Exit
  retained : Site → State

/-- Reusing the same vocabulary at every site is allowed; every instance
    owns its own state. Merging and self-feedback are permitted; the
    destination of each output is fixed and cannot inspect global state. -/
structure Circuit (Site Input Output Exit State : Type) where
  component : Site → Component State Input Output
  wire : Site → Output → Position Site Input Exit

def update [DecidableEq Site] (s : Site → State) (i : Site) (new : State) :
    Site → State := fun j => if j = i then new else s j

@[simp] theorem update_at [DecidableEq Site] (s : Site → State) (i : Site)
    (new : State) : update s i new i = new := by simp [update]

theorem update_frame [DecidableEq Site] (s : Site → State) {i j : Site}
    (new : State) (other : j ≠ i) : update s i new j = s j := by
  simp [update, other]

/-- One primitive crossing and its fixed output wire. -/
def advance [DecidableEq Site] (c : Circuit Site Input Output Exit State) :
    Step (Config Site Input Exit State)
  | ⟨.exit _, _⟩ => none
  | ⟨.inlet i p, s⟩ =>
    ((c.component i).cross p (s i)).map
      (fun (o,new) => ⟨c.wire i o, update s i new⟩)

theorem cross_wire [DecidableEq Site] (c : Circuit Site Input Output Exit State)
    (s : Site → State) (i : Site) (p : Input) (o : Output) (new : State)
    (h : (c.component i).cross p (s i) = some (o,new)) :
    advance c ⟨.inlet i p,s⟩ = some ⟨c.wire i o,update s i new⟩ := by
  simp [advance,h]

/-- No primitive traversal writes anywhere but the visited site. -/
theorem cross_frame [DecidableEq Site] (c : Circuit Site Input Output Exit State)
    (s : Site → State) (i j : Site) (p : Input)
    (t : Config Site Input Exit State)
    (h : advance c ⟨.inlet i p,s⟩ = some t) (other : j ≠ i) :
    t.retained j = s j := by
  cases e : (c.component i).cross p (s i) with
  | none => simp [advance,e] at h
  | some v =>
    rcases v with ⟨o,new⟩
    have ht := Option.some.inj ((cross_wire c s i p o new e).symm.trans h)
    rw [← ht]
    exact update_frame s new other

def exposed (q : Config Site Input Exit State) : Prop :=
  match q.position with
  | .exit _ => True
  | .inlet _ _ => False

/-- Internal composition wires may be redirected to a local inlet or
    exposed as public exits. Closing a feedback wire changes topology only,
    never the primitive local behavior. -/
def rewire (c : Circuit Site Input Output Exit State)
    (w : Site → Output → Position Site Input Exit') :
    Circuit Site Input Output Exit' State := ⟨c.component,w⟩

theorem rewire_components (c : Circuit Site Input Output Exit State)
    (w : Site → Output → Position Site Input Exit') :
    (rewire c w).component = c.component := rfl

/-- Disjoint composition is a sum of site identities. Wiring is provided
    explicitly: any interconnection is an output port linked to an inlet.
    There is no state-sharing-by-name or copying of a component instance. -/
def assemble (left : A → Component State Input Output)
    (right : B → Component State Input Output)
    (wires : A ⊕ B → Output → Position (A ⊕ B) Input Exit) :
    Circuit (A ⊕ B) Input Output Exit State :=
  ⟨Sum.elim left right,wires⟩

def storeSum (l : A → State) (r : B → State) : A ⊕ B → State :=
  Sum.elim l r

/-- A move through the left subsystem cannot mutate right-subsystem state. -/
theorem assemble_left_frame [DecidableEq A] [DecidableEq B]
    (l : A → Component State Input Output) (r : B → Component State Input Output)
    (w : A ⊕ B → Output → Position (A ⊕ B) Input Exit)
    (ls : A → State) (rs : B → State) (i : A) (j : B) (p : Input)
    (q : Config (A ⊕ B) Input Exit State)
    (h : advance (assemble l r w) ⟨.inlet (.inl i) p,storeSum ls rs⟩ = some q) :
    q.retained (.inr j) = rs j :=
  cross_frame (assemble l r w) (storeSum ls rs) (.inl i) (.inr j) p q h
    (by intro e; cases e)

/-- Finite traces compose without introducing a higher-level transition.
    Feedback has no special executor: the next state may be the original
    inlet, with altered retained bits. -/
theorem transaction_compose [DecidableEq Site]
    (c : Circuit Site Input Output Exit State)
    (a b d : Config Site Input Exit State) (m n : Nat)
    (first : run (advance c) m a = some b)
    (second : run (advance c) n b = some d) :
    run (advance c) (m+n) a = some d := by
  rw [run_append, first]
  exact second

/-- After two histories merge at the same port, their entire future is
    identical if their retained states are equal. This is a consequence of
    deterministic local execution, not a claim about particular geometry. -/
theorem merged_histories [DecidableEq Site]
    (c : Circuit Site Input Output Exit State) (a b : Config Site Input Exit State)
    (p : a.position = b.position) (s : a.retained = b.retained) (n : Nat) :
    run (advance c) n a = run (advance c) n b := by
  cases a; cases b; cases p; cases s; rfl

/-- If a common downstream traversal must produce distinguishable
    results, merged entries must differ in retained state. -/
theorem merge_requires_memory [DecidableEq Site]
    (c : Circuit Site Input Output Exit State) (a b : Config Site Input Exit State)
    (p : a.position = b.position) (n : Nat)
    (distinct : run (advance c) n a ≠ run (advance c) n b) :
    a.retained ≠ b.retained :=
  fun s => distinct (merged_histories c a b p s n)

/-- Three callers merged into a single inlet cannot be reconstructed
    from only one Boolean, even by an arbitrarily elaborate deterministic
    decoder. A count of other retained degrees of freedom is essential. -/
theorem three_callers_one_bit (mark : Fin 3 → Bool) (decode : Bool → Fin 3) :
    ¬ (∀ i, decode (mark i) = i) := by
  intro h
  have h0 := h 0
  have h1 := h 1
  have h2 := h 2
  cases m0 : mark 0 <;> cases m1 : mark 1 <;> cases m2 : mark 2 <;>
    rw [m0] at h0 <;> rw [m1] at h1 <;> rw [m2] at h2 <;> omega

#print axioms merged_histories
#print axioms merge_requires_memory
#print axioms three_callers_one_bit
#print axioms cross_wire
#print axioms cross_frame
#print axioms rewire_components
#print axioms assemble_left_frame
#print axioms transaction_compose
end PriorArt.Network
