import Carneiro.BinaryTM0
import OneBarrelDirect

/-! Compose with the checked UMC barrel implementation, not a fresh
    interpreter or a hypothetical working device. -/
namespace Carneiro
open Turing Cocke.Ordinary
open FixedNeighbor FixedNeighbor.SignedReplay
open MarbleRelay.OneBarrel

theorem run_iff_reaches (M : Cocke.Machine m) (u v : Cocke.Ordinary.Config m) :
    (∃ k, Run M k u v) ↔ Turing.Reaches (next M) u v := by
  constructor
  · rintro ⟨_, path⟩
    induction path with
    | nil => exact Relation.ReflTransGen.refl
    | @more t u a k h rest ih =>
      apply Relation.ReflTransGen.head _ ih
      simp [next, h]
  · intro h
    refine Relation.ReflTransGen.head_induction_on h ⟨0, .nil _⟩ ?_
    intro a b hab _ ih
    obtain ⟨k, rest⟩ := ih
    cases e : M a.state (a.tape a.head) with
    | none => simp [next, e] at hab
    | some act =>
      have he : step a act = b := by simpa [next, e] using hab
      subst b
      exact ⟨k+1, .more e rest⟩

theorem eval_iff_run (M : Cocke.Machine m) (u v : Cocke.Ordinary.Config m) :
    v ∈ Turing.eval (next M) u ↔
      ∃ k, Run M k u v ∧ M v.state (v.tape v.head) = none := by
  rw [Turing.mem_eval, ← run_iff_reaches]
  cases e : M v.state (v.tape v.head) <;> simp [next, e]

variable {n : Nat} [Inhabited (Fin n)]
abbrev Schedule (n : Nat) := Nat → Delay (Direct.Cell (2*(n+n))) MarbleRelay.Order
abbrev MarbleStore (n : Nat) := Store (Direct.Cell (2*(n+n)))

/-- The physical-model runner follows the compiled graph and preserves the
    pending-helper boundary state. The schedule is a genuine argument. -/
def marbleRun (M : TM0.Machine Bool (Fin n)) (c : TM0.Cfg Bool (Fin n))
    (p : Int) (d : Schedule n) (k : Nat) :=
  run pair (Direct.board (compile M)) d k
    (ready (Direct.inlet (place c p)) (Direct.memory (place c p).tape))

/-- Completeness: every Mathlib terminal configuration has an actual native
    terminal trace for every admitted schedule and every initial placement. -/
theorem barrel_complete (M : TM0.Machine Bool (Fin n))
    (c f : TM0.Cfg Bool (Fin n)) (p : Int) (d : Schedule n)
    (h : f ∈ Turing.eval (TM0.step M) c) :
    ∃ u k x, Related f u ∧ marbleRun M c p d k = some x ∧
      x.pos = Direct.sink u ∧ x.bits = Direct.memory u.tape := by
  obtain ⟨u, rel, eval⟩ := source_to_ordinary M c f p h
  obtain ⟨j, path, halt⟩ := (eval_iff_run _ _ _).mp eval
  obtain ⟨k,x,walk,out,bits⟩ :=
    (pair_terminal_exact (compile M) d (place c p)
      (some (u.head, u.state.val)) (Direct.memory u.tape)).mpr
      ⟨j,u,path,halt,rfl,rfl⟩
  exact ⟨u,k,x,rel,walk,out,bits⟩

/-- Soundness at the raw terminal, including the invalid-sink possibility.
    An arbitrary terminal trace must give a Mathlib terminal result; the
    actual final store is the canonical encoding of its complete tape. -/
theorem barrel_sound (M : TM0.Machine Bool (Fin n))
    (c : TM0.Cfg Bool (Fin n)) (p : Int) (d : Schedule n)
    (z : Option (Int × Nat)) (s : MarbleStore n)
    (h : ∃ k x, marbleRun M c p d k = some x ∧ x.pos = .terminal z ∧ x.bits = s) :
    ∃ f u, f ∈ Turing.eval (TM0.step M) c ∧ Related f u ∧
      z = some (u.head, u.state.val) ∧ s = Direct.memory u.tape := by
  obtain ⟨j,u,path,halt,out,bits⟩ :=
    (pair_terminal_exact (compile M) d (place c p) z s).mp h
  obtain ⟨f, rel, eval⟩ := ordinary_to_source M c p u
    ((eval_iff_run _ _ _).mpr ⟨j,path,halt⟩)
  exact ⟨f,u,eval,rel,out,bits⟩

/-- No decoder can conceal a false halt: raw terminal existence is equivalent
    to Mathlib's own partial evaluation having a result. -/
theorem barrel_halts_iff (M : TM0.Machine Bool (Fin n))
    (c : TM0.Cfg Bool (Fin n)) (p : Int) (d : Schedule n) :
    (∃ f, f ∈ Turing.eval (TM0.step M) c) ↔
      ∃ k x z, marbleRun M c p d k = some x ∧ x.pos = .terminal z := by
  constructor
  · rintro ⟨f,h⟩
    obtain ⟨u,k,x,_,walk,out,_⟩ := barrel_complete M c f p d h
    exact ⟨k,x,some (u.head, u.state.val),walk,out⟩
  · rintro ⟨k,x,z,walk,out⟩
    obtain ⟨f,_,eval,_,_,_⟩ := barrel_sound M c p d z x.bits ⟨k,x,walk,out,rfl⟩
    exact ⟨f,eval⟩

theorem barrel_progress_iff (M : TM0.Machine Bool (Fin n))
    (c : TM0.Cfg Bool (Fin n)) (p : Int) (d : Schedule n) :
    (¬ ∃ f, f ∈ Turing.eval (TM0.step M) c) ↔ ∀ k, ∃ x, marbleRun M c p d k = some x := by
  have eq :
      (∃ j f, Run (compile M) j (place c p) f ∧
        (compile M) f.state (f.tape f.head) = none) ↔
        ∃ f, f ∈ Turing.eval (TM0.step M) c := by
    constructor
    · rintro ⟨j,u,path,halt⟩
      obtain ⟨f,_,eval⟩ := ordinary_to_source M c p u
        ((eval_iff_run _ _ _).mpr ⟨j,path,halt⟩)
      exact ⟨f,eval⟩
    · rintro ⟨f,h⟩
      obtain ⟨u,_,eval⟩ := source_to_ordinary M c f p h
      obtain ⟨j,path,halt⟩ := (eval_iff_run _ _ _).mp eval
      exact ⟨j,u,path,halt⟩
  rw [← eq]
  exact pair_progress (compile M) d (place c p)

#print axioms run_iff_reaches
#print axioms eval_iff_run
#print axioms barrel_complete
#print axioms barrel_sound
#print axioms barrel_halts_iff
#print axioms barrel_progress_iff
end Carneiro
