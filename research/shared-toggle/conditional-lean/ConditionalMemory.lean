import Certificates

namespace UMC.ConditionalMemory

/-- Both old values reach the same inlet, but only the requested tag
    and captured old-value replica pair differ from the entry bits. -/
theorem mergeInvariant (word : Word) (r : Request) :
    run none (toMerge (word.at r)) (entry word r) =
      some ⟨Table.common, atMerge word r, marker r.address⟩ := by
  rcases word with ⟨b,c⟩
  cases b <;> cases c <;> cases r
  · exact Certificates.m000
  · exact Certificates.m001
  · exact Certificates.m002
  · exact Certificates.m003
  · exact Certificates.m010
  · exact Certificates.m011
  · exact Certificates.m012
  · exact Certificates.m013
  · exact Certificates.m100
  · exact Certificates.m101
  · exact Certificates.m102
  · exact Certificates.m103
  · exact Certificates.m110
  · exact Certificates.m111
  · exact Certificates.m112
  · exact Certificates.m113

/-- Starting at the common inlet, report the original caller and old
    bit, update just the requested bit, and restore all auxiliary bits.
    No payload leaf at all is traversed in the old-one continuation. -/
theorem continuation (word : Word) (r : Request) :
    run none (toOutput (word.at r) r) ⟨Table.common, atMerge word r, 0⟩ =
      some ⟨completion word r, initBits (word.set r),
        if word.at r then 0 else marker r.address⟩ := by
  rcases word with ⟨b,c⟩
  cases b <;> cases c <;> cases r
  · exact Certificates.c000
  · exact Certificates.c001
  · exact Certificates.c002
  · exact Certificates.c003
  · exact Certificates.c010
  · exact Certificates.c011
  · exact Certificates.c012
  · exact Certificates.c013
  · exact Certificates.c100
  · exact Certificates.c101
  · exact Certificates.c102
  · exact Certificates.c103
  · exact Certificates.c110
  · exact Certificates.c111
  · exact Certificates.c112
  · exact Certificates.c113

/-- The observer starts a new contact count at the common inlet.
    Position and all 188 bits are passed on unchanged, with no reset. -/
def continueObserved (word : Word) (r : Request) : Option State :=
  (run none (toMerge (word.at r)) (entry word r)).bind fun arrived =>
    run none (toOutput (word.at r) r) {arrived with touched := 0}

/-- One entire conditional call, from entry to a reusable boundary. -/
theorem publicContract (word : Word) (r : Request) :
    continueObserved word r = some ⟨completion word r, initBits (word.set r),
      if word.at r then 0 else marker r.address⟩ := by
  unfold continueObserved
  rw [mergeInvariant]
  exact continuation word r

/-- If a positive-length suffix reaches a checkpoint, its starting
    position cannot already be at any public exit. -/
theorem internalBeforeCheckpoint {cut : Option Nat} {n m : Nat}
    {initial reached finish : State}
    (before : run cut n initial = some reached)
    (after : run cut (n + (m + 1)) initial = some finish) :
    reached.pos < 2 * Table.size := by
  by_cases internal : reached.pos < 2 * Table.size
  · exact internal
  · rw [run_add, before] at after
    simp [run, step, internal] at after

#print axioms mergeInvariant
#print axioms continuation
#print axioms publicContract
#print axioms internalBeforeCheckpoint

end UMC.ConditionalMemory
