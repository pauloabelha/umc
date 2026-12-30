import BatchCuts

/-!
Projecting a firing prefix onto an embedded region. The local initial stock
is zero at the embedded sites. Every firing from outside that contributes to
an embedded site gets counted in the preload, including re-entries.

The ambient network G and the local network H may have different boundary
rules. The restriction is only on edges with both ends inside the image.
-/
namespace BatchCuts

variable {U V : Type} [DecidableEq U] [DecidableEq V]
variable {G : Network V} {H : Network U}

structure Region (G : Network V) (H : Network U) where
  up : U → V
  down : V → Option U
  down_iff : ∀ v u, down v = some u ↔ v = up u
  external : U → List V
  load : ∀ u, G.load (up u) = H.load u
  mass : ∀ u v j, G.mass (up u) (up v) j = H.mass u v j
  pred : ∀ u, G.pred (up u) = (H.pred u).map up ++ external u

namespace Region

variable (R : Region G H)

/-- Keep the original relative order of all internal firings. -/
def project (w : List V) : List U := w.filterMap R.down

/-- Count all arrivals from outside, including multiple visits. -/
def preload (w : List V) (u : U) : Nat :=
  fromSites G (count w) (R.up u) (R.external u)

theorem count_project (w : List V) (u : U) :
    count (R.project w) u = count w (R.up u) := by
  induction w with
  | nil => simp [count, project]
  | cons v w ih =>
    unfold count project at *
    rw [List.filterMap_cons]
    cases e : R.down v with
    | none =>
      have ne : v ≠ R.up u := fun h => by
        have e' := (R.down_iff v u).mpr h
        rw [e] at e'
        contradiction
      simpa [ne]
    | some x =>
      have eq : (v = R.up u) ↔ x = u := by rw [← R.down_iff, e, Option.some.injEq]
      simp [List.count_cons,ih, show (v == R.up u) = (x == u) from by
        apply Bool.eq_iff_iff.mpr
        simpa using eq]

omit [DecidableEq U] [DecidableEq V] in
theorem sent_up (u v : U) (n : Nat) :
    sent G (R.up u) (R.up v) n = sent H u v n := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [sent,ih,R.mass]

theorem from_up (w : List V) (u : U) (us : List U) :
    fromSites G (count w) (R.up u) (us.map R.up) =
      fromSites H (count (R.project w)) u us := by
  induction us with
  | nil => rfl
  | cons v us ih =>
    simp only [List.map_cons, fromSites, ih, R.count_project, R.sent_up]

theorem split (w : List V) (u : U) :
    incoming G (count w) (R.up u) =
      incoming H (count (R.project w)) u + R.preload w u := by
  unfold incoming preload
  rw [R.pred]
  induction H.pred u with
  | nil => simp [fromSites]
  | cons v us ih =>
    simp only [List.map_cons,List.cons_append,fromSites,R.count_project,R.sent_up,ih,Nat.add_assoc]

omit [DecidableEq U] in
theorem preload_mono {w z : List V} (h : ∀ v, count w v ≤ count z v) :
    ∀ u, R.preload w u ≤ R.preload z u := by
  intro u
  exact from_mono h _ _

theorem enabled_iff {a : V → Nat} (empty : ∀ u, a (R.up u) = 0)
    (w : List V) (u : U) :
    Enabled G a (count w) (R.up u) ↔
    Enabled H (R.preload w) (count (R.project w)) u := by
  unfold Enabled
  rw [R.load, R.count_project, empty, R.split, Nat.zero_add, Nat.add_comm (R.preload w u)]

/-- The projected word is legal even if the preload includes inputs
    arriving after the word was observed. -/
theorem legal {a : V → Nat} (empty : ∀ u, a (R.up u) = 0)
    {w : List V} (run : Legal G a w) {b : U → Nat} (cap : ∀ u, R.preload w u ≤ b u) :
    Legal H b (R.project w) := by
  induction run with
  | nil => exact Legal.nil
  | @fire v w _ en ih =>
    have le : ∀ u, R.preload w u ≤ b u :=
      fun u => Nat.le_trans (R.preload_mono
        (w := w) (z := v::w) (by intro t; simp [count,List.count_cons]) u) (cap u)
    have later := ih le
    change Legal H b ((v::w).filterMap R.down)
    rw [List.filterMap_cons]
    cases e : R.down v with
    | none => exact later
    | some u =>
      have eq := (R.down_iff v u).mp e
      rw [eq] at en
      refine Legal.fire later ?_
      have earlier := (R.enabled_iff empty w u).mp en
      exact Nat.le_trans earlier (Nat.add_le_add_right (le u) _)

/-- Restrict any quiet global budget, even one not given as a legal run. -/
theorem quiet {a : V → Nat} (empty : ∀ u, a (R.up u) = 0) {z : List V}
    (cap : Quiet G a (count z)) :
    Quiet H (R.preload z) (count (R.project z)) :=
  fun u en => cap _ ((R.enabled_iff empty z u).mpr en)

theorem nonempty {w : List V} {u : U} (h : R.up u ∈ w) : R.project w ≠ [] := by
  have pos := List.count_pos_iff.mpr h
  change 0 < count w (R.up u) at pos
  rw [← R.count_project] at pos
  intro e
  simp [e,count] at pos

theorem obstruction {a : V → Nat} (empty : ∀ u, a (R.up u) = 0)
    {w z : List V} (run : Legal G a w) (used : R.project w ≠ [])
    (C : Cone H) (le : ∀ u, R.preload w u ≤ entries C (R.project w) u)
    (cap : Quiet G a (count z)) : False := by
  have grow := least_action (fun v => Nat.le_refl (a v)) run cap
  exact nested C (R.legal empty run (fun _ => Nat.le_refl _)) used le (R.preload_mono grow)
    ⟨_, R.quiet empty cap⟩

end Region
end BatchCuts
