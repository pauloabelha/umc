import Std
/-!
Two lemmas used by the decision procedure. The site type can be infinite.
The rest of the proof is in the strip modules, including Projection and Decide.
-/
namespace Cuts
variable {V : Type} [DecidableEq V]

structure Stacks (V : Type) where
  pred : V → List V
  route : V → Nat → Option V
  batch : V → Nat
  positive : ∀ v, 0 < batch v

-- An absorbing departure has destination none. Predecessors enumerate
-- incoming sites once each. The inequality below needs no degree bound.
def sent (G : Stacks V) (u v : V) (k : Nat) : Nat :=
  ((List.range k).filter (fun j => G.route u j == some v)).length * G.batch u

def incoming (G : Stacks V) (w : List V) (v : V) : Nat :=
  ((G.pred v).map fun u => sent G u v (w.count u)).sum

theorem more {G : Stacks V} {w z : List V}
    (h : ∀ u, w.count u ≤ z.count u) (v : V) :
    incoming G w v ≤ incoming G z v := by
  unfold incoming
  induction G.pred v with
  | nil => exact Nat.le_refl _
  | cons u us ih =>
    simp only [List.map_cons, List.sum_cons]
    have e := List.range_sublist.mpr (h u)
    exact Nat.add_le_add (Nat.mul_le_mul_right _ (List.Sublist.length_le (List.Sublist.filter _ e))) ih

-- Newest departure at the front. Additional input is available from the start.
inductive Legal (G : Stacks V) (a : V → Nat) : List V → Prop where
  | nil : Legal G a []
  | fire {v w} : Legal G a w →
      (w.count v + 1) * G.batch v ≤ a v + incoming G w v → Legal G a (v :: w)

def Stable (G : Stacks V) (b : V → Nat) (z : List V) : Prop :=
  ∀ v, b v + incoming G z v < (z.count v + 1) * G.batch v

theorem least_action {G : Stacks V} {a b : V → Nat} {w z : List V}
    (supply : ∀ v, a v ≤ b v) (legal : Legal G a w) (done : Stable G b z) :
    ∀ v, w.count v ≤ z.count v := by
  induction legal with
  | nil => intro v; simp
  | @fire u xs _ fire ih =>
    intro v
    rw [List.count_cons]
    by_cases e : u = v
    · subst v
      have bound := Nat.add_le_add (supply u) (more (G := G) ih u)
      simp only [BEq.rfl, if_true]
      apply Classical.byContradiction
      intro h
      have c := Nat.mul_le_mul_right (G.batch u) (show z.count u + 1 ≤ xs.count u + 1 by omega)
      have bad := Nat.lt_of_le_of_lt (Nat.le_trans fire bound) (done u)
      exact Nat.not_le.mpr bad c
    · simpa [e] using ih v

theorem totals {w z : List V} (h : ∀ v, w.count v ≤ z.count v) :
    w.length ≤ z.length := by
  induction w generalizing z with
  | nil => simp
  | cons v w ih =>
    have e := h v
    simp only [List.count_cons, BEq.rfl, if_true] at e
    have mem : v ∈ z := List.count_pos_iff.mp (by omega)
    have f : w.length ≤ (z.erase v).length := by
      apply ih
      intro u
      have a := h u
      rw [List.count_cons] at a
      rw [List.count_erase]
      omega
    rw [List.length_erase_of_mem mem] at f
    have := List.length_pos_of_mem mem
    simp only [List.length_cons]
    omega

-- At aligned cuts, w is the completed outer projection. The inner projection
-- z is strictly shorter and has stabilised. Even its legality
-- is unnecessary for this implication.
theorem nested {G : Stacks V} {a b : V → Nat} {w z : List V}
    (legal : Legal G a w) (done : Stable G b z) (shorter : z.length < w.length) :
    ¬ (∀ v, a v ≤ b v) := by
  intro h
  exact Nat.not_le.mpr shorter (totals (least_action h legal done))

-- An elementary form of Dickson's lemma for any list of boundary ports.
private theorem suffix (f : Nat → Nat) (m : Nat) :
    ∃ i, m ≤ i ∧ ∀ j, m ≤ j → f i ≤ f j := by
  suffices p : ∀ n i, m ≤ i → f i = n → ∃ k, m ≤ k ∧ ∀ j, m ≤ j → f k ≤ f j from
    p (f m) m (Nat.le_refl _) rfl
  intro n
  induction n using Nat.strongRecOn with
  | ind n ih =>
    intro i hi h
    by_cases e : ∃ j, m ≤ j ∧ f j < n
    · obtain ⟨j,hj,hlt⟩ := e
      exact ih (f j) hlt j hj rfl
    · refine ⟨i,hi,?_⟩
      intro j hj
      rw [h]
      exact Nat.le_of_not_lt (fun lt => e ⟨j,hj,lt⟩)

private theorem monoSeq (f : Nat → Nat) :
    ∃ g : Nat → Nat, ∀ i j, i < j → g i < g j ∧ f (g i) ≤ f (g j) := by
  let a (n : Nat) := Classical.choose (suffix f n)
  have spec (n : Nat) : n ≤ a n ∧ ∀ j, n ≤ j → f (a n) ≤ f j :=
    Classical.choose_spec (suffix f n)
  let g := Nat.rec (motive := fun _ => Nat) (a 0) (fun _ u => a (u+1))
  have step (i : Nat) : g i < g (i+1) := (spec (g i + 1)).1
  have low (i : Nat) : ∀ j, g i ≤ j → f (g i) ≤ f j := by
    cases i with
    | zero => exact fun j _ => (spec 0).2 j (Nat.zero_le j)
    | succ i => exact fun j h => (spec (g i + 1)).2 j (Nat.le_trans (step i) h)
  refine ⟨g, ?_⟩
  intro i j h
  have inc : g i < g j := by
    induction j with
    | zero => omega
    | succ j ih =>
      by_cases e : i = j
      · subst i; exact step j
      · exact Nat.lt_trans (ih (by omega)) (step j)
  exact ⟨inc,low i _ (Nat.le_of_lt inc)⟩

private theorem chain {P : Type} (ports : List P) (f : Nat → P → Nat) :
    ∃ g : Nat → Nat, ∀ i j, i < j →
      g i < g j ∧ ∀ p ∈ ports, f (g i) p ≤ f (g j) p := by
  induction ports with
  | nil => exact ⟨id,fun _ _ lt => ⟨lt,by simp⟩⟩
  | cons v vs ih =>
    obtain ⟨g,hg⟩ := ih
    obtain ⟨r,hr⟩ := monoSeq (fun i => f (g i) v)
    refine ⟨fun i => g (r i),?_⟩
    intro i j lt
    obtain ⟨a,b⟩ := hr i j lt
    obtain ⟨c,d⟩ := hg _ _ a
    refine ⟨c,?_⟩
    intro p hp
    rcases List.mem_cons.mp hp with eq|mem
    · subst p; exact b
    · exact d p mem

theorem dickson {P : Type} (ports : List P) (f : Nat → P → Nat) :
    ∃ i j, i < j ∧ ∀ p ∈ ports, f i p ≤ f j p := by
  obtain ⟨g,hg⟩ := chain ports f
  exact ⟨g 0,g 1,hg 0 1 (by decide)⟩

#print axioms least_action
#print axioms nested
#print axioms dickson
end Cuts
