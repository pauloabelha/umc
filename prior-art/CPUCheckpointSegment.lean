import Common

/-! A micro-instruction proof composes local call/return runs, but must
    not call every internal boundary an instruction checkpoint. This lemma
    preserves the *external* PC/HALT checkpoint exclusion across each
    proved microsegment. No transition or circuit correctness is assumed
    beyond the explicit segment evidence supplied by the caller. -/
namespace MarbleCore.CPUCheckpointSegment
open PriorArt.Common

structure Segment (step : Step S) (checkpoint : S → Prop)
    (start finish : S) (n : Nat) : Prop where
  result : run step n start = some finish
  interior : ∀ i, 0 < i → i < n →
    ∃ u, run step i start = some u ∧ ¬ checkpoint u

theorem append {step : Step S} {checkpoint : S → Prop}
    {s mid f : S} {n m : Nat} (a : Segment step checkpoint s mid n)
    (b : Segment step checkpoint mid f m) (midInternal : ¬ checkpoint mid) :
    Segment step checkpoint s f (n+m) := by
  refine ⟨?_,?_⟩
  · rw [run_append,a.result]
    exact b.result
  · intro i pos lt
    by_cases h : i < n
    · exact a.interior i pos h
    · by_cases heq : i = n
      · subst i
        exact ⟨mid,a.result,midInternal⟩
      · have ip : 0 < i-n := by omega
        have il : i-n < m := by omega
        obtain ⟨u,hu,hc⟩ := b.interior (i-n) ip il
        refine ⟨u,?_,hc⟩
        have eq : i = n+(i-n) := by omega
        rw [eq,run_append,a.result]
        exact hu

theorem firstExit {step : Step S} {checkpoint : S → Prop}
    {s f : S} {n : Nat} (seg : Segment step checkpoint s f n)
    (positive : 0 < n) (ready : checkpoint f) :
    FirstExit step checkpoint s f n :=
  ⟨positive,seg.result,ready,seg.interior⟩

/-- Each local call's exact primitive run can be joined to the remaining
    control program, provided its return port is not an architectural PC. -/
theorem continueExit {step : Step S} {checkpoint : S → Prop}
    {s mid f : S} {n m : Nat} (localRun : Segment step checkpoint s mid n)
    (continuation : FirstExit step checkpoint mid f m)
    (midInternal : ¬ checkpoint mid) :
    FirstExit step checkpoint s f (n+m) :=
  firstExit (append localRun ⟨continuation.result,continuation.internal⟩ midInternal)
    (by have := continuation.positive; omega) continuation.finishReady

#print axioms append
#print axioms firstExit
#print axioms continueExit
end MarbleCore.CPUCheckpointSegment
