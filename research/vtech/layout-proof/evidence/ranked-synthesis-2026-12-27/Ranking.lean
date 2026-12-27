import Std

/-! A decreasing natural-valued certificate for a deterministic
    transition graph with terminal labels.  The certificate is separate
    from execution and cannot route a token. -/
namespace Ranking

variable {State Label : Type}

def run (step : State → Sum State Label) : Nat → State → Option Label
  | 0, _ => none
  | n+1, s =>
    match step s with
    | .inl t => run step n t
    | .inr l => some l

def Valid (step : State → Sum State Label)
    (rank : State → Nat) (label : State → Label) : Prop :=
  ∀ s, 0 < rank s →
    match step s with
    | .inl t => 0 < rank t ∧ rank t < rank s ∧ label t = label s
    | .inr l => l = label s

/-- Every positively ranked state exits with its certified label within
    the assigned number of transitions, for any adequate fuel. -/
theorem ranked_run (step : State → Sum State Label)
    (rank : State → Nat) (label : State → Label)
    (h : Valid step rank label) (fuel : Nat) (s : State)
    (pos : 0 < rank s) (enough : rank s ≤ fuel) :
    run step fuel s = some (label s) := by
  induction fuel generalizing s with
  | zero => omega
  | succ n ih =>
    have hs := h s pos
    cases he : step s with
    | inl t =>
      rw [he] at hs
      simp only [run, he]
      rw [ih t hs.1 (by have := hs.2.1; omega), hs.2.2]
    | inr l =>
      rw [he] at hs
      simp [run, he, hs]

/-- A certificate does not require termination from unreachable,
    zero-ranked states. The initial-state positivity condition matters. -/
theorem zero_rank_not_progress :
    Valid (fun (_ : Unit) => Sum.inl ()) (fun _ => 0)
      (fun _ => true) ∧
    run (fun (_ : Unit) => (Sum.inl () : Sum Unit Bool)) 4 () = none := by
  constructor
  · intro _ h
    exact (Nat.not_lt_zero _ h).elim
  · rfl

#print axioms ranked_run
#print axioms zero_rank_not_progress

end Ranking
