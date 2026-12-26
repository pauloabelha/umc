import Carneiro.Fixed

/-! Inhabited positive and adversarial cases against the real Mathlib model. -/
namespace Carneiro.Witnesses
open Carneiro Turing FixedNeighbor FixedNeighbor.SignedReplay

/-- Source writes at the current address and halts. Its right neighbor is
    already one, so the return phase is not free to damage it. -/
def writer : TM0.Machine Bool (Fin 2) :=
  fun q _ => if q = 0 then some (1, .write true) else none

def start : TM0.Cfg Bool (Fin 2) := ⟨0, Tape.mk₁ [false,true]⟩
def written : TM0.Cfg Bool (Fin 2) := ⟨1, start.Tape.write true⟩

theorem writer_result : written ∈ Turing.eval (TM0.step writer) start := by
  apply Turing.mem_eval.mpr
  exact ⟨Relation.ReflTransGen.single rfl,rfl⟩

theorem writer_native (d : Schedule 2) :
    ∃ u k x, Related written u ∧ marbleRun writer start 0 d k = some x ∧
      x.pos = Direct.sink u ∧ x.bits = Direct.memory u.tape :=
  barrel_complete writer start written 0 d writer_result

/-- Every actual terminal restores the correct output; a spurious
    terminal with an unchanged zero at the written address is impossible. -/
theorem writer_no_wrong_bit (d : Schedule 2) (head : Int) (state : Nat)
    (s : MarbleStore 2)
    (h : ∃ k x, marbleRun writer start 0 d k = some x ∧
      x.pos = .terminal (some (head,state)) ∧ x.bits = s) :
    Direct.inspect s head = true := by
  obtain ⟨f,u,hf,⟨p,rfl⟩,out,bits⟩ :=
    barrel_sound writer start 0 d (some (head,state)) s h
  have ef : f = written := Part.mem_unique hf writer_result
  subst f
  have ep : head = p := congrArg Prod.fst (Option.some.inj out)
  subst head
  rw [bits, Direct.inspect_memory]
  simp [place, written]

/-- Source never halts. The concrete compiled barrel therefore has
    arbitrarily long real prefixes for every admitted schedule. -/
def loop : TM0.Machine Bool (Fin 2) := fun q _ => some (q, .move .right)

theorem loop_never_halts : ¬ ∃ f, f ∈ Turing.eval (TM0.step loop) start := by
  rintro ⟨f,h⟩
  have hnone := (Turing.mem_eval.mp h).2
  cases f
  simp [TM0.step, loop] at hnone

theorem loop_native (d : Schedule 2) :
    ∀ k, ∃ x, marbleRun loop start 0 d k = some x :=
  (barrel_progress_iff loop start 0 d).mp loop_never_halts

/-- Non-vacuity for the entire imported partial-recursive compiler chain:
    the independently specified successor function has a fixed program
    and returns five on input four under every admitted barrel schedule.
    This is a kernel-checked existence proof, not a performance benchmark. -/
def succFunction (v : List.Vector Nat 1) : Part Nat := Part.some (v.head + 1)

theorem succ_partrec : Partrec succFunction :=
  Nat.Partrec'.part_iff.mp (Nat.Partrec'.prim Nat.Primrec'.succ)

def four : List.Vector Nat 1 := List.Vector.cons 4 List.Vector.nil

theorem succ_native :
    ∃ P : PartrecBridge succFunction, ∀ d : Schedule P.bridge.target.n,
      ∃ c u j x, P.bridge.relate (PartrecToTM2.halt [5]) c ∧ Related c u ∧
        P.bridge.target.run (P.bridge.input .main (PartrecToTM2.trList four.1))
          0 d j = some x ∧ x.pos = Direct.sink u ∧ x.bits = Direct.memory u.tape := by
  obtain ⟨P⟩ := partrec_bridge_exists (Nat.Partrec'.of_part succ_partrec)
  exact ⟨P, fun d => P.complete four 5 0 d (by simp [succFunction, four])⟩

/-- The same source write has a genuine fixed-line halt and decoded output
    for every schedule; both support bounds are constructed. -/
theorem writer_fixed :
    ∃ r rOut, Cocke.Ordinary.Bounded (place start 0) r ∧
      Cocke.Ordinary.Bounded (place written 0) rOut ∧
      ∀ d : Nat → MarbleRelay.OneBarrel.Delay Int MarbleRelay.Order,
        ∃ k x, fixedRun writer start 0 r d k = some x ∧
          x.pos = .terminal .halt ∧
          Seven.Decodes (lineRead x.bits) (Seven.report (Cocke.Ordinary.encode (place written 0) rOut)) := by
  obtain ⟨r,b⟩ := place_bounded start 0
  obtain ⟨rOut,bOut⟩ := place_bounded written 0
  refine ⟨r,rOut,b,bOut,fun d => ?_⟩
  exact (fixed_decode_iff writer start 0 r b d _).mpr
    ⟨written,place written 0,writer_result,⟨0,rfl⟩,Cocke.Ordinary.matches_encode bOut⟩

theorem succ_fixed :
    ∃ P : PartrecBridge succFunction,
      let B := P.bridge.target
      let c := P.bridge.input .main (PartrecToTM2.trList four.1)
      letI : Inhabited (Fin B.n) := ⟨B.startLabel⟩
      ∃ r, Cocke.Ordinary.Bounded (place c 0) r ∧
        ∀ d : Nat → MarbleRelay.OneBarrel.Delay Int MarbleRelay.Order,
          ∃ k x, fixedRun B.table c 0 r d k = some x ∧ x.pos = .terminal .halt := by
  obtain ⟨P,h⟩ := partrec_fixed_universal succ_partrec
  obtain ⟨r,b,all⟩ := h four 0
  exact ⟨P,r,b,fun d => (all d).1.mp ⟨5,by simp [succFunction,four]⟩⟩

#print axioms writer_fixed
#print axioms succ_fixed
#print axioms writer_result
#print axioms writer_native
#print axioms writer_no_wrong_bit
#print axioms loop_never_halts
#print axioms loop_native
#print axioms succ_partrec
#print axioms succ_native
end Carneiro.Witnesses
