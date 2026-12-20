import Capacity
namespace FixedNeighbor.SignedReplay

def q3scan (t : Int → Sym) (h : Int) : Config := ⟨h,2,t⟩

theorem q3halt (t : Int → Sym) (h : Int) (z : t h = 0) :
    instruction (output (q3scan t h)) = none := by
  simp [output, row, q3scan, z, oracle, instruction]

theorem q3y (t : Int → Sym) (h : Int) (y : t h = 1) :
    instruction (output (q3scan t h)) = some (.left,2) ∧
    successor (q3scan t h) .left 2 = q3scan t (h-1) := by
  have hw : outputSymbol (q3scan t h) = 1 := by
    apply Fin.ext
    simp [outputSymbol, row, q3scan, y, oracle]
  constructor
  · simp [output, row, q3scan, y, oracle, instruction]
  · have ht : write (q3scan t h) = t := by
      funext x
      by_cases he : x = h
      · subst x
        simpa [write, q3scan] using hw.trans y.symm
      · simp [write, q3scan, he]
    change Config.mk (h + -1) 2 (write (q3scan t h)) = q3scan t (h-1)
    rw [ht]
    rfl

/-- Reading a contiguous run of y to the left, q3 halts at its first zero
and never rewrites the tape. This is a local physical-graph source theorem,
not a claim that every tag execution reaches such a window. -/
theorem terminalYScan (t : Int → Sym) (h : Int) (n : Nat)
    (ys : ∀ i : Nat, i < n → t (h - i) = 1)
    (z : t (h - n) = 0) :
    SourceRun n (q3scan t h) (q3scan t (h-n)) ∧
    instruction (output (q3scan t (h-n))) = none := by
  constructor
  · induction n generalizing h with
    | zero => simpa using SourceRun.nil (q3scan t h)
    | succ n ih =>
      have a := q3y t h (by simpa using ys 0 (by omega))
      have e : h - 1 - (n : Int) = h - (n+1 : Nat) := by omega
      have b := ih (h-1) (fun i hi => by
        have eq : h - 1 - (i : Int) = h - (i+1 : Nat) := by omega
        rw [eq]
        exact ys (i+1) (by omega)) (by rw [e]; exact z)
      rw [e] at b
      refine SourceRun.more a.1 ?_
      rw [a.2]
      exact b
  · exact q3halt t _ z

theorem q3AIsNotTerminal (t : Int → Sym) (h : Int) (a : t h = 3) :
    instruction (output (q3scan t h)) = some (.left,3) := by
  simp [output, row, q3scan, a, oracle, instruction] <;> decide +kernel

#print axioms terminalYScan
end FixedNeighbor.SignedReplay
