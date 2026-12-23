import CompareSources
import BickfordObservable
import PittObservable

/-!
# Same program, same halted tape, two different machines

The two native models choose different final control conventions. The
common observable here is head position plus tape contents on the common
finite interval. Pitt additionally identifies the final source state;
Bickford's reconstructed halt outlet does not. We do not fabricate it.
-/
namespace PriorArt.CompareHalts
open Common CompareSources

theorem halted_source (table : BTable n) (i : Fin width) (q : Fin n)
    (t : Fin width → Bool)
    (edge : table q (t i) = ⟨t i,.halt⟩) :
    toPittTable table q.val (extendTape t i.val) = none := by
  simp [toPittTable,q.isLt,edge]

/-- Independently produce the two native terminal executions for the same
    source run. Their physical observations have the same head and tape
    on the common board interval; Pitt's observer additionally reports q.
    Exact phase and resource counts for Pitt; an upper bound for
    Bickford's primitive/wire events. -/
theorem both_halt (table : BTable n) (k : Nat)
    (a : BickfordRefinement.Tape n width)
    (i : Fin width) (q : Fin n) (t : Fin width → Bool)
    (path : run (BickfordRefinement.tapeStep table) k a =
      some ⟨.running i q,t⟩)
    (stop : table q (t i) = ⟨t i,.halt⟩)
    (remaining : Nat) :
    ∃ u visits b p,
      view a = some u ∧
      visits ≤ (2*BickfordRefinement.tau n+4)*(k+1) ∧
      run (BickfordSchema.boardAdvance table) visits
        (.ready (BickfordRefinement.compile a)) = some (.ready b) ∧
      BickfordObservable.readout (.ready b) =
        some (.halted i ((List.finRange width).map t)) ∧
      run (PittRefinement.advance (Pitt.compileTable (toPittTable table) n) n width)
        (5*k+4) ⟨.readyQuery,Pitt.encode u,.reservoir (2*k+(remaining+2))⟩ =
        some p ∧
      PittObservable.readout width p =
        some ⟨q.val,i.val,extendTape t⟩ := by
  let f : BickfordRefinement.Tape n width := ⟨.running i q,t⟩
  let v : Pitt.Configuration := ⟨q.val,i.val,extendTape t⟩
  have initial : BickfordRefinement.replay (BickfordRefinement.tapeStep table) k a = some f :=
    (native_run_eq _ _ _).trans path
  obtain ⟨u,uv,source⟩ := prefix_native table k a f v initial rfl
  have halt := (halt_tape table i q t stop).2
  have haltedRun : run (BickfordRefinement.tapeStep table) (k+1) a =
      some (⟨.halted i,t⟩ : BickfordRefinement.Tape n width) := by
    rw [run_append,path]
    simp [run,halt]
  obtain ⟨visits,b,_,ub,tr,rel⟩ :=
    BickfordSchema.board_primitive_prefix table a ⟨.halted i,t⟩ (k+1) haltedRun
  have positive := q.isLt
  have positiveN : 0 < n := by omega
  have bro := BickfordObservable.agrees positiveN
    (⟨.halted i,t⟩ : BickfordRefinement.Tape n width) (.ready b)
    ⟨b,rfl,rel⟩
  have vs : v.state < n := q.isLt
  have vh : v.head < width := i.isLt
  have hs : toPittTable table v.state (v.tape v.head) = none :=
    halted_source table i q t stop
  let p : PittRefinement.Target :=
    ⟨.stopped v.state,
      {Pitt.encode v with q := (Pitt.destructiveScan (Pitt.encode v).q 0 n).2},
      .reservoir remaining⟩
  have pTrace := PittRefinement.finite_prefix_halts (toPittTable table) n width k
    u v source vs vh hs remaining
  have pro : PittObservable.readout width p = some ⟨q.val,i.val,extendTape t⟩ := by
    simp [p,PittObservable.readout,Pitt.encode,v,
      Pitt.scan_from_zero _ _ i.isLt]
  exact ⟨u,visits,b,p,uv,ub,tr,bro,pTrace,pro⟩

#print axioms halted_source
#print axioms both_halt
end PriorArt.CompareHalts
