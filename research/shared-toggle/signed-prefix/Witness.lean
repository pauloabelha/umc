import Capacity

namespace FixedNeighbor.SignedReplay
def initialDemo : Config := ⟨0,1,fun x => if x = 1 then 1 else 0⟩
def middleDemo := successor initialDemo .right 1
def finalDemo := successor middleDemo .left 0

theorem demo_prefix : Prefix 0 1 2 initialDemo finalDemo := by
  refine .more ?_ ?_ (.more ?_ ?_ (.nil ?_)) <;> (try unfold Fits) <;> decide +kernel

theorem demo_left_stop : TerminalSpec 0 1 finalDemo .leftOverflow := by
  refine .left (q := 0) ?_ ?_ <;> (try unfold Fits) <;> decide +kernel

theorem demo_symbols :
    (initialDemo.tape 0).val = 0 ∧ (initialDemo.tape 1).val = 1 ∧
    (middleDemo.tape 0).val = 1 ∧ (middleDemo.tape 1).val = 1 ∧
    (finalDemo.tape 0).val = 1 ∧ (finalDemo.tape 1).val = 0 ∧
    (write finalDemo 0).val = 0 := by decide +kernel

theorem demo_flat_run :
    ∃ k, 3 ≤ k ∧ k ≤ 4500 ∧ ∃ t,
    Steps (signedWire 0 1) k (actualInlet initialDemo demo_prefix.start)
      (initStore initialDemo.tape) (.terminal .leftOverflow) t ∧
    bankMatches (write finalDemo) t :=
  replay_to_terminal demo_prefix _ (initialized _) demo_left_stop

#print axioms demo_symbols
#print axioms demo_flat_run
end FixedNeighbor.SignedReplay
