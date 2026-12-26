import CPUFramedSlice
namespace MarbleCore.CPUStateFrame
open PriorArt Certificate Common

/-- Extract two nonoverlapping physical regions without copying the
    data into the simulator. This is a proof-side decomposition of the
    single retained state, with all outside cells preserved. -/
theorem two_slice_frame (state data bank : List Nat) (base other : Nat)
    (ordered : base+data.length≤other)
    (bound : other+bank.length≤state.length)
    (dataReady : (state.drop base).take data.length=data)
    (bankReady : (state.drop other).take bank.length=bank) :
    ∃ left gap tail, left.length=base ∧
      left.length+data.length+gap.length=other ∧
      state=left++data++gap++bank++tail := by
  let left := state.take base
  let rest := state.drop (base+data.length)
  let gap := rest.take (other-base-data.length)
  let tail := state.drop (other+bank.length)
  have llen : left.length=base := by simp [left,Nat.min_eq_left (by omega : base≤state.length)]
  have rlen : rest.length=state.length-(base+data.length) := by simp [rest]
  have glen : gap.length=other-base-data.length := by
    simp [gap,rlen]; omega
  have rem : rest.drop (other-base-data.length)=state.drop other := by
    unfold rest
    rw [List.drop_drop]
    congr 1
    omega
  have split0 : state=left++data++rest := by
    rw [←dataReady,List.append_assoc]
    unfold left rest
    rw [←List.drop_drop,List.take_append_drop,List.take_append_drop]
  have split1 : rest=gap++state.drop other := by
    rw [←rem]
    exact (List.take_append_drop _ _).symm
  have split2 : state.drop other=bank++tail := by
    rw [←bankReady]
    unfold tail
    rw [←List.drop_drop,List.take_append_drop]
  refine ⟨left,gap,tail,llen,by omega,?_⟩
  rw [split0,split1,split2]
  simp [List.append_assoc]

#print axioms two_slice_frame
end MarbleCore.CPUStateFrame
