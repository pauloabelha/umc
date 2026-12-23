import IOLanguage
import Substitution
import DirectedGizmos

/-!
# Hiding internal ports in deterministic wiring

A directed analogue of the tensor/wiring/subgizmo operations described
by Chung et al. Defs. 3.11–3.15: disjoint sites and independently owned
states form the product, each output is wired to exactly one inlet or
one exposed exit, and successful external traversals hide all internal
ports. An input is a named external entry to a real site. No extra
self-loop, choice, or undirected quotient is introduced.

The public component below is defined by *reachable external exits of
the actual executor*, not by a supplied source transition. Its classical
description can be noncomputable if arbitrarily many steps are needed;
an executable implementation must use actual primitive steps or a
finite verified certificate. Deadlock and divergence are both absence
of a successful external traversal, not equal physical behaviors.
-/
namespace PriorArt.DirectedWiring
open Common

variable {Site I O E J S T : Type} [DecidableEq Site]

def entryState (entry : J → Site × I) (input : J) (s : Site → S) :
    Network.Config Site I E S :=
  ⟨.inlet (entry input).1 (entry input).2,s⟩

def completes (c : Network.Circuit Site I O E S) (entry : J → Site × I)
    (i : J) (s : Site → S) (out : E) (t : Site → S) : Prop :=
  ∃ n, run (Network.advance c) n (entryState entry i s) =
    some ⟨.exit out,t⟩

theorem completion_positive (c : Network.Circuit Site I O E S)
    (entry : J → Site × I) (i : J) (s : Site → S)
    (n : Nat) (o : E) (t : Site → S)
    (path : run (Network.advance c) n (entryState entry i s) = some ⟨.exit o,t⟩) :
    0 < n := by
  cases n with
  | zero => cases Option.some.inj path
  | succ n => omega

/-- Deterministic finite traversal to an external exit cannot be
    followed by an additional successful step at the same circuit level. -/
theorem completion_unique (c : Network.Circuit Site I O E S)
    (entry : J → Site × I) (i : J) (s : Site → S)
    {a b : E} {x y : Site → S}
    (pa : completes c entry i s a x) (pb : completes c entry i s b y) :
    a = b ∧ x = y := by
  obtain ⟨n,pa⟩ := pa
  obtain ⟨m,pb⟩ := pb
  have same : n = m := by
    rcases Nat.lt_trichotomy n m with lt | eq | gt
    · have e : m = n+(m-n-1+1) := by omega
      rw [e,run_append,pa] at pb
      simp [run,Network.advance] at pb
    · exact eq
    · have e : n = m+(n-m-1+1) := by omega
      rw [e,run_append,pb] at pa
      simp [run,Network.advance] at pa
  subst m
  have eq := Option.some.inj (pa.symm.trans pb)
  cases eq
  exact ⟨rfl,rfl⟩

/-- Public transition relation folded back into a component. It exposes
    only the named external entries and exits. -/
noncomputable def hidden (c : Network.Circuit Site I O E S)
    (entry : J → Site × I) : Network.Component (Site → S) J E := by
  classical
  exact ⟨fun i s =>
    if ex : ∃ pair : E × (Site → S), completes c entry i s pair.1 pair.2 then
      some (Classical.choose ex)
    else none⟩

theorem hidden_iff (c : Network.Circuit Site I O E S) (entry : J → Site × I)
    (i : J) (s : Site → S) (out : E) (t : Site → S) :
    (hidden c entry).cross i s = some (out,t) ↔ completes c entry i s out t := by
  classical
  constructor
  · intro h
    by_cases ex : ∃ pair : E × (Site → S), completes c entry i s pair.1 pair.2
    · simp only [hidden,dif_pos ex] at h
      have e := Option.some.inj h
      have actual := Classical.choose_spec ex
      rw [e] at actual
      exact actual
    · simp only [hidden,dif_neg ex] at h
      contradiction
  · intro h
    have ex : ∃ pair : E × (Site → S), completes c entry i s pair.1 pair.2 :=
      ⟨(out,t),h⟩
    simp only [hidden,dif_pos ex]
    obtain ⟨e1,e2⟩ := completion_unique c entry i s (Classical.choose_spec ex) h
    exact congrArg some (Prod.ext e1 e2)

/-- Local behavioral equivalence transfers to a complete traversal of
    the larger circuit under the same directed wiring and exposed entries. -/
theorem public_step (c : Network.Circuit Site I O E S)
    (d : Network.Circuit Site I O E T) (wire : c.wire = d.wire)
    (entry : J → Site × I) (i : J) (s : Site → S) (t : Site → T)
    (related : ∀ j, IOLanguage.Equivalent (c.component j) (d.component j) (s j) (t j))
    (out : E) (s' : Site → S) (path : completes c entry i s out s') :
    ∃ t', completes d entry i t out t' ∧
      ∀ j, IOLanguage.Equivalent (c.component j) (d.component j) (s' j) (t' j) := by
  obtain ⟨n,trace⟩ := path
  have rel : IOLanguage.ContextEquivalent c d
      (entryState entry i s) (entryState entry i t) := ⟨rfl,related⟩
  have sim := IOLanguage.context_run c d wire n _ _ rel
  rw [trace] at sim
  cases h : run (Network.advance d) n (entryState entry i t) with
  | none => simp [h] at sim
  | some f =>
    rw [h] at sim
    obtain ⟨p,mem⟩ := f
    obtain ⟨eq,rel'⟩ := sim
    change Network.Position.exit out = p at eq
    subst p
    exact ⟨mem,⟨n,h⟩,rel'⟩

/-- Hiding and feedback preserve local residual-language equivalence
    under arbitrary fixed branchless wiring. Thus the composition rule
    yields a component in the same directed deterministic behavioral
    class, and can be recursively substituted at the next level. -/
theorem hidden_equivalent (c : Network.Circuit Site I O E S)
    (d : Network.Circuit Site I O E T) (wire : c.wire = d.wire)
    (entry : J → Site × I) (s : Site → S) (t : Site → T)
    (related : ∀ j, IOLanguage.Equivalent (c.component j) (d.component j) (s j) (t j)) :
    IOLanguage.Equivalent (hidden c entry) (hidden d entry) s t := by
  intro history
  induction history generalizing s t with
  | nil =>
    exact ⟨fun _ => ⟨t,rfl⟩,fun _ => ⟨s,rfl⟩⟩
  | cons ev xs ih =>
    rcases ev with ⟨i,o⟩
    constructor
    · rintro ⟨f,s',step,tail⟩
      obtain ⟨t',next,rel⟩ := public_step c d wire entry i s t related o s'
        ((hidden_iff c entry i s o s').mp step)
      obtain ⟨g,rest⟩ := (ih s' t' rel).mp ⟨f,tail⟩
      exact ⟨g,t',(hidden_iff d entry i t o t').mpr next,rest⟩
    · rintro ⟨f,t',step,tail⟩
      have reverse : ∀ j, IOLanguage.Equivalent (d.component j) (c.component j) (t j) (s j) :=
        fun j h => (related j h).symm
      obtain ⟨s',next,rel⟩ := public_step d c wire.symm entry i t s reverse o t'
        ((hidden_iff d entry i t o t').mp step)
      obtain ⟨g,rest⟩ := (ih s' t' (fun j h => (rel j h).symm)).mpr ⟨f,tail⟩
      exact ⟨g,s',(hidden_iff c entry i s o s').mpr next,rest⟩

#print axioms completion_positive
#print axioms completion_unique
#print axioms hidden_iff
#print axioms public_step
#print axioms hidden_equivalent
end PriorArt.DirectedWiring
