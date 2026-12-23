import DirectedWiring
import Progress
import FiniteResidual

/-!
# Executable hiding with a finite configuration cover

Classical hiding specifies the exact completed external traversal even when
unbounded internal execution prevents an effective search. For finite
networks, a verified finite cover of complete configurations makes that
same operation executable. The cover is a proof premise, not an oracle;
the evaluator only follows the primitive transition and counts steps.

A public transition returns none both for blockage and for divergence,
as in the successful-history language. The accompanying Progress.scan
report distinguishes them with a finite cover. Exposed exit labels retain
their meanings, including capacity/fault labels if the caller uses them.
-/
namespace PriorArt.ExecutableHiding
open Common Network DirectedWiring Progress IOLanguage
variable {Site I O E J S : Type} [DecidableEq Site]

def finiteHidden (c : Circuit Site I O E S) (entry : J → Site × I)
    (fuel : Nat) : Component (Site → S) J E :=
  ⟨fun i s =>
    match scan (advance c) portReady fuel (entryState entry i s) with
    | .exposed _ q =>
      match q.position with
      | .exit out => some (out,q.retained)
      | .inlet _ _ => none
    | .blocked _ _ | .pending _ _ => none⟩

/-- The bounded evaluator is exactly the unbounded successful-traversal
specification when the cover contains every reachable configuration. -/
theorem finite_cross_iff [DecidableEq (Config Site I E S)]
    (c : Circuit Site I O E S) (entry : J → Site × I)
    (cover : List (Config Site I E S))
    (i : J) (s : Site → S)
    (fit : ∀ k q, run (advance c) k (entryState entry i s) = some q → q ∈ cover)
    (out : E) (t : Site → S) :
    (finiteHidden c entry cover.length).cross i s = some (out,t) ↔
      completes c entry i s out t := by
  have start : portReady (entryState entry i s : Config Site I E S) = false := rfl
  have ns : ¬ portReady (entryState entry i s : Config Site I E S) = true := by
    rw [start]; decide
  have cert := scan_classifies (advance c) portReady (entryState entry i s) start cover fit
  cases report : scan (advance c) portReady cover.length (entryState entry i s) with
  | exposed k q =>
    rw [report] at cert
    obtain ⟨first,_⟩ := cert
    rcases q with ⟨p,u⟩
    cases p with
    | inlet a b => cases first.finishReady
    | exit e =>
      have enacted : completes c entry i s e u := ⟨k,first.result⟩
      simp only [finiteHidden,report,Option.some.injEq]
      constructor
      · intro eq
        cases eq
        exact enacted
      · intro wanted
        obtain ⟨h1,h2⟩ := completion_unique c entry i s enacted wanted
        exact Prod.ext h1 h2
  | blocked k q =>
    rw [report] at cert
    obtain ⟨_,path,stop,before⟩ := cert
    have block : Blocked (advance c) (fun q => portReady q = true) (entryState entry i s) :=
      ⟨k,q,path,stop,fun j le => before j (by omega)⟩
    simp only [finiteHidden,report,reduceCtorEq,false_iff]
    intro wanted
    obtain ⟨n,h⟩ := wanted
    have rc : portReady (⟨.exit out,t⟩ : Config Site I E S) = true := rfl
    obtain ⟨j,u,_,first⟩ := extract_first (ready := fun q => portReady q = true) ns h rc
    exact completes_not_blocked ⟨j,u,first⟩ block
  | pending k q =>
    rw [report] at cert
    obtain ⟨_,_,_,_,_,_,_,_,div⟩ := cert
    simp only [finiteHidden,report,reduceCtorEq,false_iff]
    intro wanted
    obtain ⟨n,h⟩ := wanted
    have rc : portReady (⟨.exit out,t⟩ : Config Site I E S) = true := rfl
    obtain ⟨j,u,_,first⟩ := extract_first (ready := fun q => portReady q = true) ns h rc
    exact completes_not_diverges ⟨j,u,first⟩ div

/-- Uniform cover proves equality of the executable and classical public
components, not merely soundness on a finite set of test inputs. -/
theorem finite_hidden_eq [DecidableEq (Config Site I E S)]
    (c : Circuit Site I O E S) (entry : J → Site × I)
    (cover : List (Config Site I E S))
    (fit : ∀ q : Config Site I E S, q ∈ cover) :
    finiteHidden c entry cover.length = hidden c entry := by
  show Component.mk (finiteHidden c entry cover.length).cross = Component.mk (hidden c entry).cross
  apply congrArg Component.mk
  funext i s
  cases h : (finiteHidden c entry cover.length).cross i s with
  | none =>
    cases e : (hidden c entry).cross i s with
    | none => rfl
    | some v =>
      rcases v with ⟨o,t⟩
      have actual := (hidden_iff c entry i s o t).mp e
      have exec := (finite_cross_iff c entry cover i s (fun _ q _ => fit q) o t).mpr actual
      rw [h] at exec
      contradiction
  | some v =>
    rcases v with ⟨o,t⟩
    exact ((hidden_iff c entry i s o t).mpr
      ((finite_cross_iff c entry cover i s (fun _ q _ => fit q) o t).mp h)).symm

/-- A finite store bound yields a bound on the public residual states.
This does not include the marble's transient location as retained memory. -/
theorem public_residual_bound (c : Circuit Site I O E S)
    (entry : J → Site × I) (s : Site → S) (idx : (Site → S) → Fin n)
    (inj : Function.Injective idx) :
    FiniteResidual.AtMost (behavior (hidden c entry) s) n :=
  FiniteResidual.native_bound (hidden c entry) s idx inj

#print axioms public_residual_bound
#print axioms finite_cross_iff
#print axioms finite_hidden_eq
end PriorArt.ExecutableHiding
