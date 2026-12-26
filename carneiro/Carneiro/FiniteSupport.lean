import Carneiro.Barrel
import Mathlib.Data.Fintype.EquivFin

/-!
# Effectively finite Mathlib machines

Mathlib's compiler intermediate state types may themselves be infinite.
A proved finite support suffices: enumerate exactly that set, preserve the
transition and tape, then invoke the binary TM0/barrel adapter.
The generic numbering is an explicit finite table interface.
-/
namespace Carneiro
open Turing

structure Numbering {L : Type*} (S : Set L) (n : Nat) where
  encode : L → Fin n
  decode : Fin n → L
  inverseOn : ∀ q ∈ S, decode (encode q) = q

variable {L : Type*} [Inhabited L] {S : Set L} {n : Nat} [Inhabited (Fin n)]

/-- Relabel only the finite control; the tape is exactly the original Tape. -/
def reindex (N : Numbering S n) (c : TM0.Cfg Bool L) : TM0.Cfg Bool (Fin n) :=
  ⟨N.encode c.q, c.Tape⟩

def restricted (M : TM0.Machine Bool L) (N : Numbering S n) : TM0.Machine Bool (Fin n) :=
  fun i b => (M (N.decode i) b).map fun (j,o) => (N.encode j, o)

theorem finite_step (M : TM0.Machine Bool L) (N : Numbering S n)
    (c : TM0.Cfg Bool L) (h : c.q ∈ S) :
    (TM0.step M c).map (reindex N) = TM0.step (restricted M N) (reindex N c) := by
  cases c with
  | mk q t =>
    simp only [TM0.step, restricted, reindex, N.inverseOn q h]
    cases e : M q t.head with
    | none => rfl
    | some z => cases z with | mk j o => cases o <;> rfl

theorem finite_respects (M : TM0.Machine Bool L) (N : Numbering S n)
    (support : TM0.Supports M S) :
    Respects (TM0.step M) (TM0.step (restricted M N))
      (fun a b => a.q ∈ S ∧ reindex N a = b) := by
  rintro a _ ⟨ha,rfl⟩
  have eq := finite_step M N a ha
  cases e : TM0.step M a with
  | none =>
    rw [e] at eq
    exact eq.symm
  | some b =>
    rw [e] at eq
    refine ⟨reindex N b, ⟨TM0.step_supports M support e ha,rfl⟩,
      Relation.TransGen.single ?_⟩
    exact eq.symm

/-- Any proved finite support supplies a numbering. The finite-state
    existence proof uses classical choice; this is not a claim that opaque
    mathematical labels can be compiled into executable bytes. -/
noncomputable def finiteNumbering (S : Finset L) (h : default ∈ S) :
    Numbering (↑S : Set L) (Fintype.card ↥S) := by
  classical
  let e := Fintype.equivFin ↥S
  exact {
    encode := fun q => if hq : q ∈ S then e ⟨q,hq⟩ else e ⟨default,h⟩
    decode := fun i => (e.symm i).val
    inverseOn := by
      intro q hq
      change q ∈ S at hq
      simp [hq]
  }

/-- Both directions of termination for Mathlib's effectively finite TM0
    model, using actual raw barrel exits, not a hypothetical decoder. -/
theorem supported_barrel_halts_iff (M : TM0.Machine Bool L) (N : Numbering S n)
    (support : TM0.Supports M S) (c : TM0.Cfg Bool L) (hc : c.q ∈ S)
    (p : Int) (d : Schedule n) :
    (∃ f, f ∈ Turing.eval (TM0.step M) c) ↔
      ∃ k x z, marbleRun (restricted M N) (reindex N c) p d k = some x ∧
        x.pos = .terminal z := by
  rw [← barrel_halts_iff (restricted M N) (reindex N c) p d]
  constructor
  · rintro ⟨f,h⟩
    obtain ⟨u,_,hu⟩ := Turing.tr_eval (finite_respects M N support) ⟨hc,rfl⟩ h
    exact ⟨u,hu⟩
  · rintro ⟨u,h⟩
    obtain ⟨f,_,hf⟩ := Turing.tr_eval_rev (finite_respects M N support) ⟨hc,rfl⟩ h
    exact ⟨f,hf⟩

#print axioms finite_step
#print axioms finite_respects
#print axioms finiteNumbering
#print axioms supported_barrel_halts_iff
end Carneiro
