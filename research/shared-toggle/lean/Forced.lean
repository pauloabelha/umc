import UMCFormal

/-!
# A forced side entry cannot replace a separate through track

Each rocker has one ordinary read-and-toggle entrance and may also be
approached so as to force either side. The two outgoing wires are fixed.
Every departure on side i leaves the next ordinary read set to !i.

Repeated calls to the switch entrance must never reach the through exit.
We show that they consequently explore a closed part of the wiring. No
successful through call can change any bit that this part can read.
-/

namespace Forced
open UMCFormal (Entry Exit primitive)

inductive Port (V : Type) where
  | atGate (v : V) (forceSide : Option Bool)
  | out (e : Exit)

abbrev Store (V : Type) := V → Bool
abbrev Wiring (V : Type) := V → Bool → Port V

variable {V : Type} [DecidableEq V] {w : Wiring V} {S : Port V}

def side (a : Option Bool) (old : Bool) : Bool := a.getD old

def leave (c : Store V) (v : V) (i : Bool) : Store V :=
  fun u => if u = v then !i else c u

/-- A completed call, with no interventions between entrance and exit. -/
inductive Run (w : Wiring V) : Store V → Port V → Store V → Exit → Prop
  | done (c e) : Run w c (.out e) c e
  | pass {c d : Store V} {v : V} {a : Option Bool} {e : Exit} :
      Run w (leave c v (side a (c v))) (w v (side a (c v))) d e →
      Run w c (.atGate v a) d e

/-- Every represented bit must admit both calls and be reusable afterward.
    The representation may have arbitrarily much auxiliary state. -/
def Implements (w : Wiring V) (start : Entry → Port V) (ready : Store V → Bool → Prop) : Prop :=
  (∃ c, ready c false) ∧
    ∀ c b, ready c b → ∀ x, ∃ d,
      Run w c (start x) d (primitive x b).1 ∧ ready d (primitive x b).2

/-- A nonempty collection of checkpoints closed under ordinary motion and
    restarting at S after each exit. Every pending call must finish. -/
private structure Orbit (w : Wiring V) (S : Port V) where
  mem : Store V → Port V → Prop
  live : ∃ c p, mem c p
  move : ∀ {c v a}, mem c (.atGate v a) →
    mem (leave c v (side a (c v))) (w v (side a (c v)))
  restart : ∀ {c e}, mem c (.out e) → mem c S
  finish : ∀ {c p}, mem c p → ∃ d e, Run w c p d e

/-- A position is unavoidable if no orbit can exclude it. This formulation
    needs neither an infinite execution nor a choice of witnesses. -/
private def Often (w : Wiring V) (S p : Port V) : Prop :=
  ∀ K : Orbit w S, ¬ (∀ c, ¬ K.mem c p)

private theorem Orbit.follow (K : Orbit w S) {c p d e}
    (r : Run w c p d e) (h : K.mem c p) : K.mem d (.out e) := by
  induction r with
  | done => exact h
  | pass _ ih => exact ih (K.move h)

private theorem start_often : Often w S S := by
  intro K absent
  obtain ⟨c, p, h⟩ := K.live
  obtain ⟨d, e, r⟩ := K.finish h
  exact absent d (K.restart (K.follow r h))

/-- A recurrent ordinary entrance makes both of its outgoing wires
    recurrent. If side i were absent, every visit to v would leave i
    stored. Restricting to that stored bit gives a smaller orbit in
    which an ordinary visit must take the absent side. -/
private theorem both {v : V} (h : Often w S (.atGate v none)) (i : Bool) :
    Often w S (w v i) := by
  intro K missing
  have forces {c : Store V} {a : Option Bool} (m : K.mem c (.atGate v a)) :
      (!side a (c v)) = i := by
    have ne : side a (c v) ≠ i := by
      intro eq
      exact missing _ (eq ▸ K.move m)
    cases i <;> cases j : side a (c v) <;> simp_all
  apply h K
  intro c₀ m₀
  let L : Orbit w S := {
    mem := fun c p => K.mem c p ∧ c v = i
    live := ⟨_, _, K.move m₀, by simp [leave, forces m₀]⟩
    move := by
      intro c u a m
      refine ⟨K.move m.1, ?_⟩
      by_cases eq : u = v
      · subst u
        simpa [leave] using forces m.1
      · simp [leave, Ne.symm eq, m.2]
    restart := fun m => ⟨K.restart m.1, m.2⟩
    finish := fun m => K.finish m.1
  }
  apply h L
  rintro c ⟨m, b⟩
  exact missing _ (by simpa [side, b] using K.move m)

private theorem next_often {v : V} {a : Option Bool} (h : Often w S (.atGate v a))
    (b : Bool) : Often w S (w v (side a b)) := by
  cases a with
  | none => exact both h b
  | some i =>
    intro K missing
    apply h K
    intro c m
    exact missing _ (K.move m)

private theorem end_often {c p d e} (r : Run w c p d e)
    (h : Often w S p) : Often w S (.out e) := by
  induction r with
  | done => exact h
  | pass r ih => exact ih (next_often h _)

/-- The stores agree at every rocker that a recurring ordinary call
    can read. Forced entrances never consult their incoming bit. -/
private def Agree (w : Wiring V) (S : Port V) (c d : Store V) : Prop :=
  ∀ v, Often w S (.atGate v none) → c v = d v

private theorem line_preserves (avoid : ¬ Often w S (.out .line)) {c p d}
    (r : Run w c p d .line) : Agree w S c d := by
  generalize he : Exit.line = e at r
  induction r with
  | done => exact fun _ _ => rfl
  | @pass c d v a e tail ih =>
    intro u h
    have ne : u ≠ v := by
      intro eq
      subst u
      exact avoid (he.symm ▸ end_often tail (both h _))
    simpa [leave, ne] using ih he u h

private theorem same_exit {c p d e} (r : Run w c p d e) (h : Often w S p)
    {c' d' e'} (other : Run w c' p d' e') (eq : Agree w S c c') : e = e' := by
  induction r generalizing c' with
  | done => cases other; rfl
  | @pass c d v a e tail ih =>
    have same : side a (c v) = side a (c' v) := by
      cases a with
      | none => exact eq v h
      | some => rfl
    cases other with
    | pass r' =>
      rw [← same] at r'
      refine ih (next_often h _) r' ?_
      intro u hu
      simp [leave, eq u hu]

/-- Reusable switch calls give an orbit of their pending suffixes. Its
    only terminal observations are the two branch exits. -/
private theorem line_avoided {start : Entry → Port V} {ready : Store V → Bool → Prop}
    (impl : Implements w start ready) : ¬ Often w (start .switch) (.out .line) := by
  have safe {c b} (m : ready c b) :
      ∃ d e b', Run w c (start .switch) d e ∧ e ≠ .line ∧ ready d b' := by
    obtain ⟨d, r, next⟩ := impl.2 c b m .switch
    exact ⟨d, _, _, r, by cases b <;> decide, next⟩
  let K : Orbit w (start .switch) := {
    mem := fun c p => ∃ d e b, Run w c p d e ∧ e ≠ .line ∧ ready d b
    live := by
      obtain ⟨c, m⟩ := impl.1
      exact ⟨c, _, safe m⟩
    move := by
      rintro c v a ⟨d, e, b, r, ne, m⟩
      cases r with
      | pass tail => exact ⟨d, e, b, tail, ne, m⟩
    restart := by
      rintro c e ⟨d, f, b, r, _, m⟩
      cases r
      exact safe m
    finish := by
      rintro c p ⟨d, e, _, r, _⟩
      exact ⟨d, e, r⟩
  }
  intro h
  apply h K
  rintro c ⟨d, e, b, r, ne, _⟩
  cases r
  exact ne rfl

/-- No network of ordinary toggles with forced approaches can implement
    the shared latch if each side has just one continuation. The set of
    rockers need not be finite. -/
theorem no_implementation (w : Wiring V) (start : Entry → Port V)
    (ready : Store V → Bool → Prop) : ¬ Implements w start ready := by
  intro impl
  obtain ⟨c, initial⟩ := impl.1
  obtain ⟨_, first, _⟩ := impl.2 c false initial .switch
  obtain ⟨d, through, st⟩ := impl.2 c false initial .line
  obtain ⟨_, second, _⟩ := impl.2 d true st .switch
  have same : Exit.zero = Exit.one :=
    same_exit first start_often second (line_preserves (line_avoided impl) through)
  contradiction

#print axioms no_implementation
end Forced
