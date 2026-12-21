import Abelian

/-!
# A fixed gate has a finite return budget

In a one-marble network of independent alternating switches, every two
visits to a vertex use each outlet once. Work backwards along any path
to a terminal. This bounds all visits in every terminating run, even for
initial switch positions unrelated to the path. The graph may be infinite.

This extends the backward counting argument of Dohrau et al., ARRIVAL,
Lemma 2, https://arxiv.org/abs/1605.03546, to arbitrary graphs and a
finite quotient of gate types.
-/

namespace SingleInlet
namespace Rotor
variable {V E : Type} [DecidableEq V] [DecidableEq E]

abbrev Wires (V E : Type) := V → Bool → Position V E

def direction (n : Nat) : Bool := decide (n % 2 = 1)
def network (w : Wires V E) : Network V E := fun v k => w v (direction k)

variable {w : Wires V E} {c d : V → Nat} {p : Position V E} {e : E}

/-- A possible route in the fixed graph. It need never be taken. -/
inductive Route (w : Wires V E) : Position V E → Nat → Prop
  | done (x : E) : Route w (.inr x) 0
  | step {v i k} : Route w (w v i) k → Route w (.inl v) (k + 1)

/-- Number of uses of a given side during the first n departures. -/
private def sent (i : Bool) (n : Nat) := if i then n/2 else (n+1)/2

private theorem advance (i : Bool) (n : Nat) :
    sent i (n+1) = sent i n + if direction n = i then 1 else 0 := by
  cases i <;> simp [sent, direction] <;> split <;> omega

private def beginAt (s : V → Nat) : Position V E → Nat
  | .inl v => s v
  | .inr _ => 0

private def endAt (s : V → Nat) : Position V E → Nat
  | .inl v => s v
  | .inr _ => 1

/-- Count arrivals at a fixed successor, including the initial position.
    Extra incoming edges can only raise this count. -/
private theorem arrivals (r : Run (network w) c p d e) (v : V) (i : Bool) :
    sent i (d v) + beginAt c (w v i) + (if p = w v i then 1 else 0) ≤
      sent i (c v) + endAt d (w v i) := by
  induction r with
  | exit s x => cases h : w v i <;> simp [beginAt, endAt] <;> split <;> omega
  | @visit a z u x _ ih =>
    have arrival (q : Position V E) :
        beginAt (add a u) q = beginAt a q + if Sum.inl u = q then 1 else 0 := by
      cases q <;> simp [beginAt, add, eq_comm]
    rw [arrival] at ih
    by_cases h : v = u
    · subst u
      simp only [network, add, ite_true, advance] at ih
      by_cases hi : direction (a v) = i
      · simp only [hi, ite_true] at ih
        omega
      · rw [if_neg hi] at ih
        omega
    · simp only [add, if_neg h, Nat.add_zero] at ih
      omega

/-- Each pair of visits forces a visit to any chosen successor. -/
theorem twice (r : Run (network w) c p d e) (v : V) (i : Bool) :
    d v - c v ≤ 2 * (endAt d (w v i) - beginAt c (w v i)) + 1 := by
  have h := arrivals r v i
  cases i <;> simp only [sent, Bool.false_eq_true, if_false, if_true] at h <;> omega

omit [DecidableEq E] in
/-- A terminating run can only visit a gate with a route to a terminal. -/
theorem reachable (r : Run (network w) c p d e) :
    (∃ k, Route w p k) ∧ ∀ v, c v < d v → ∃ k, Route w (.inl v) k := by
  induction r with
  | exit s x => exact ⟨⟨0, .done x⟩, fun _ h => (Nat.lt_irrefl _ h).elim⟩
  | @visit a z u x _ ih =>
    obtain ⟨⟨k, route⟩, rest⟩ := ih
    have initial : Route w (.inl u) (k+1) := .step (i := direction (a u)) route
    refine ⟨⟨_, initial⟩, fun v h => ?_⟩
    by_cases hv : v = u
    · exact hv.symm ▸ (show ∃ k, Route w (.inl u) k from ⟨_, initial⟩)
    · exact rest v (by simpa [add,hv] using h)

theorem visit_bound (r : Run (network w) c p d e) {q k} (path : Route w q k) :
    endAt d q - beginAt c q < 2 ^ (k+1) := by
  induction path with
  | done x => simp [endAt, beginAt]
  | @step v i k _ ih =>
    have le := twice r v i
    rw [Nat.pow_succ]
    simp only [endAt,beginAt]
    omega

/-- The bound at any given gate is independent of the initial inscription,
    launch point and duration of the computation. -/
theorem fixed_gate (w : Wires V E) (v : V) :
    ∃ B, ∀ {a b p e}, Run (network w) a p b e → b v - a v < B := by
  by_cases possible : ∃ k, Route w (.inl v) k
  · obtain ⟨k,path⟩ := possible
    exact ⟨_, fun r => visit_bound r path⟩
  · refine ⟨1, fun {a b p e} r => ?_⟩
    have h := mt ((reachable r).2 v) possible
    omega

variable {Q : Type}

def label (f : V → Q) : Position V E → Option Q
  | .inl v => some (f v)
  | .inr _ => none

/-- Copies of a gate type have the same outlet types. Their coordinates
    and any terminal identities are discarded. -/
def Repeats (w : Wires V E) (f : V → Q) :=
  ∀ x y, f x = f y → ∀ i, label f (w x i) = label f (w y i)

omit [DecidableEq V] [DecidableEq E] in
private theorem transfer {f : V → Q} (periodic : Repeats w f)
    {q k} (path : Route w q k) {q'} (same : label f q = label f q') :
    Route w q' k := by
  induction path generalizing q' with
  | done x =>
    cases q' with
    | inl v => cases same
    | inr y => exact .done y
  | @step v i k _ ih =>
    cases q' with
    | inr y => cases same
    | inl u => exact .step (i := i) (ih (periodic v u (Option.some.inj same) i))

/-- A single bound now holds simultaneously at all copies of every type.
    For example, take vertices Int × Q in a repeating line and f = Prod.snd.
    The initial switch positions are still completely arbitrary. -/
theorem uniform {f : V → Q} (periodic : Repeats w f) (types : List Q)
    (complete : ∀ v, f v ∈ types) :
    ∃ B, ∀ {a b p e}, Run (network w) a p b e → ∀ v, b v - a v < B := by
  have one (t : Q) :
      ∃ B, ∀ {a b p e}, Run (network w) a p b e → ∀ v, f v = t → b v - a v < B := by
    by_cases yes : ∃ u k, f u = t ∧ Route w (.inl u) k
    · obtain ⟨u,k,hu,path⟩ := yes
      refine ⟨2 ^ (k+1), fun r v hv => ?_⟩
      have lifted : Route w (.inl v) k :=
        transfer periodic path (congrArg some (hu.trans hv.symm))
      exact visit_bound r lifted
    · refine ⟨1, fun {a b p e} r v hv => ?_⟩
      have small : ¬ a v < b v := by
        intro h
        obtain ⟨k,path⟩ := (reachable r).2 v h
        exact yes ⟨v,k,hv,path⟩
      omega
  have many (ts : List Q) :
      ∃ B, ∀ {a b p e}, Run (network w) a p b e → ∀ v, f v ∈ ts → b v - a v < B := by
    induction ts with
    | nil => exact ⟨1, fun _ v h => (List.not_mem_nil h).elim⟩
    | cons t ts ih =>
      obtain ⟨B,first⟩ := one t
      obtain ⟨C,rest⟩ := ih
      refine ⟨B+C, fun r v h => ?_⟩
      rcases List.mem_cons.mp h with head | tail
      · have := first r v head
        omega
      · have := rest r v tail
        omega
  obtain ⟨B,bounded⟩ := many types
  exact ⟨B, fun r v => bounded r v (complete v)⟩

#print axioms visit_bound
#print axioms fixed_gate
#print axioms uniform
end Rotor
end SingleInlet
