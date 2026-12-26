import Decjz

open FixedNeighbor FixedNeighbor.SignedReplay
namespace MarbleRelay.OneBarrel.Decjz

/-- Close Continue back to the same low-bit sense entrance;
Was zero remains a genuine first terminal. -/
def feedback (width : Nat) : Pos Nat Exit → Pos Nat Exit
  | .terminal .next => entry width
  | p => p

def feedbackWires (width : Nat) : Wire Nat Exit :=
  fun c i o => feedback width (wires width c i o)

theorem feedback_trace {width n : Nat} {p q : Pos Nat Exit} {s t : Memory}
    (h : Steps (wires width) n p s q t) :
    Steps (feedbackWires width) n (feedback width p) s (feedback width q) t := by
  induction h with
  | nil => exact .nil _ _
  | @more n p s p₁ s₁ p₂ s₂ move rest ih =>
    cases p with
    | terminal e => simp [step] at move
    | inlet c port =>
      simp only [step, Option.some.injEq, Prod.mk.injEq] at move
      obtain ⟨rfl,rfl⟩ := move
      exact .more rfl ih

/-- The real closed network counts down from any finite nonempty word.
It returns the same marble on each positive result, then stops at zero
after restoring all bits. No source-controlled reentry. -/
theorem countdown (xs : List Bool) (ne : xs ≠ []) (s : Memory) :
    ∃ k ys,
      Steps (feedbackWires xs.length) k (entry xs.length) (load xs s)
        (.terminal .zero) (load ys s) ∧
      ys.length = xs.length ∧ value ys = 0 ∧
      value xs + 2*xs.length ≤ k ∧ k ≤ (value xs+2)*xs.length := by
  generalize hv : value xs = n
  induction n using Nat.strongRecOn generalizing xs with
  | ind n ih =>
    obtain ⟨k,ys,e,pos,bound,len,path,result⟩ := decjz xs ne s
    have closed := feedback_trace path
    by_cases zero : n=0
    · simp [hv,zero] at result
      obtain ⟨rfl,val,clock⟩ := result
      have start : feedback xs.length (entry xs.length) = entry xs.length := by
        cases xs <;> rfl
      rw [start] at closed
      exact ⟨k,ys,closed,len,val,by omega,by rw [zero]; omega⟩
    · simp [hv,zero] at result
      obtain ⟨rfl,val,short⟩ := result
      have ney : ys ≠ [] := by intro h; subst ys; cases xs <;> simp_all
      have start : feedback xs.length (entry xs.length) = entry xs.length := by
        cases xs <;> rfl
      rw [start] at closed
      change Steps (feedbackWires xs.length) k (entry xs.length) (load xs s)
        (entry xs.length) (load ys s) at closed
      obtain ⟨l,z,tail,zlen,zval,lo,hi⟩ := ih (value ys) (by omega) ys ney rfl
      rw [len] at tail lo hi zlen
      refine ⟨k+l,z,closed.append tail,zlen,zval,by omega,?_⟩
      have eq : (value ys+2)*xs.length + xs.length = (n+2)*xs.length := by
        calc
          (value ys+2)*xs.length + xs.length = (value ys+2+1)*xs.length := by simp [Nat.add_mul]
          _ = (n+2)*xs.length := by congr 1; omega
      omega

#print axioms feedback_trace
#print axioms countdown
end MarbleRelay.OneBarrel.Decjz
