import IOLanguage
import Substitution

/-!
# Certified deterministic I/O behavioral substitution

A bridge between two complementary proof layers:
* equality of residual directed traversal languages gives equivalence in
  arbitrary fixed branchless wiring;
* verified local replacement preserves all complete boundary configurations
  of an actual primitive executor, including negative no-exit obligations.

Consequently an external context cannot distinguish complete outcomes of
two implementations with the same local traversal languages. This is the
restricted deterministic answer pursued here to Chung et al. §6.2.
It does not claim equivalence to every unrestricted gizmo construction,
or identify internal deadlock with divergence.
-/
namespace PriorArt.DirectedGizmos
open Common

variable {Site I O E S T L R : Type}

/-- Symmetry of the local behavioral relation. -/
theorem equivalent_symm (c : Network.Circuit Site I O E S)
    (d : Network.Circuit Site I O E T)
    (a : Network.Config Site I E S) (b : Network.Config Site I E T)
    (h : IOLanguage.ContextEquivalent c d a b) :
    IOLanguage.ContextEquivalent d c b a :=
  ⟨h.1.symm,fun i xs => (h.2 i xs).symm⟩

variable [DecidableEq Site]

/-- Bidirectional correspondence is stated separately in each direction.
    This theorem takes a concrete observed boundary of the first assembly
    and obtains a real primitive/event trace to a related boundary in the
    second assembly. Context choices are not introduced by the proof. -/
theorem substitute_behavior
    (wire : Site → O → Network.Position Site I E)
    (specA : Site → Network.Component S I O)
    (specB : Site → Network.Component T I O)
    (actualA : Site → Substitution.Machine S I O L)
    (actualB : Site → Substitution.Machine T I O R)
    (boundA boundB : Nat)
    (certA : ∀ i, Substitution.Contract (actualA i) (specA i) boundA)
    (certB : ∀ i, Substitution.Contract (actualB i) (specB i) boundB)
    (a f : Network.Config Site I E S) (b : Network.Config Site I E T)
    (related : IOLanguage.ContextEquivalent ⟨specA,wire⟩ ⟨specB,wire⟩ a b)
    (visits : Nat)
    (path : run (Substitution.advance actualA wire) visits (.boundary a) =
      some (.boundary f)) :
    ∃ k g, run (Substitution.advance actualB wire) k (.boundary b) =
      some (.boundary g) ∧
      IOLanguage.ContextEquivalent ⟨specA,wire⟩ ⟨specB,wire⟩ f g := by
  obtain ⟨n,macroPath⟩ :=
    (Substitution.context_iff actualA wire specA boundA certA a f).mpr ⟨visits,path⟩
  have agreement := IOLanguage.context_run
    (⟨specA,wire⟩ : Network.Circuit Site I O E S)
    (⟨specB,wire⟩ : Network.Circuit Site I O E T)
    rfl n a b related
  rw [macroPath] at agreement
  cases h : run (Network.advance ⟨specB,wire⟩) n b with
  | none => simp [h] at agreement
  | some g =>
    rw [h] at agreement
    obtain ⟨k,trace⟩ :=
      (Substitution.context_iff actualB wire specB boundB certB b g).mp ⟨n,h⟩
    exact ⟨k,g,trace,agreement⟩

/-- Every reachable complete boundary position on either implementation
    occurs on the other. Their retained representations can differ, but
    the related residual languages preserve future behavior. -/
theorem positions_iff
    (wire : Site → O → Network.Position Site I E)
    (specA : Site → Network.Component S I O)
    (specB : Site → Network.Component T I O)
    (actualA : Site → Substitution.Machine S I O L)
    (actualB : Site → Substitution.Machine T I O R)
    (boundA boundB : Nat)
    (certA : ∀ i, Substitution.Contract (actualA i) (specA i) boundA)
    (certB : ∀ i, Substitution.Contract (actualB i) (specB i) boundB)
    (a : Network.Config Site I E S) (b : Network.Config Site I E T)
    (related : IOLanguage.ContextEquivalent ⟨specA,wire⟩ ⟨specB,wire⟩ a b)
    (p : Network.Position Site I E) :
    (∃ k f, run (Substitution.advance actualA wire) k (.boundary a) =
      some (.boundary f) ∧ f.position = p) ↔
    (∃ k g, run (Substitution.advance actualB wire) k (.boundary b) =
      some (.boundary g) ∧ g.position = p) := by
  constructor
  · rintro ⟨k,f,trace,eq⟩
    obtain ⟨j,g,p',rel⟩ := substitute_behavior wire specA specB actualA actualB
      boundA boundB certA certB a f b related k trace
    exact ⟨j,g,p',rel.1.symm.trans eq⟩
  · rintro ⟨k,g,trace,eq⟩
    obtain ⟨j,f,p',rel⟩ := substitute_behavior wire specB specA actualB actualA
      boundB boundA certB certA b g a (equivalent_symm _ _ a b related) k trace
    exact ⟨j,f,p',rel.1.symm.trans eq⟩

#print axioms substitute_behavior
#print axioms positions_iff
end PriorArt.DirectedGizmos
