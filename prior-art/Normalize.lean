import Common
import Basis
import Bickford
import Pitt
import Ani
import MergedPayload

/-!
# Same contracts, distinct implementations

These adapters do not change the original models' source-level results.
The Bickford ring is measured in double-switch crossings; the Pitt read
is measured in gear contacts. These are different cost units.
-/
namespace PriorArt.Normalize

open Common

namespace BickfordStyle
open Bickford

def advance : Step Config := fun c => some (Bickford.step c)

def ready (c : Config) : Prop :=
  match c.port with
  | .exit _ => True
  | _ => False

theorem trace (n : Nat) (c : Config) :
    Common.run advance n c = some (Bickford.run n c) := by
  induction n generalizing c with
  | zero => rfl
  | succ n ih => simpa [Common.run, advance, Bickford.run] using ih (Bickford.step c)

theorem ring_firstExit (b : Bool) (caller : Nat) (rest : List Nat) :
    FirstExit advance ready
      ⟨(caller :: rest).map (clean b), .writeRed⟩
      ⟨(caller :: rest).map (clean (!b)), .exit (!b)⟩
      (3*(rest.length+1)+8) := by
  constructor
  · omega
  · rw [trace, nSwitch]
  · trivial
  · intro i _ lt
    let start : Config := ⟨(caller :: rest).map (clean b), .writeRed⟩
    refine ⟨Bickford.run i start, trace i start, ?_⟩
    intro r
    cases h : Bickford.run i start with
    | mk ring port =>
      cases port <;> simp [ready, h] at r
      case exit bit =>
        have eq : 3*(rest.length+1)+7 =
            i + (3*(rest.length+1)+7-i) := by omega
        have v := nSwitch_beforeExit b caller rest
        change Bickford.run (3*(rest.length+1)+7) start = _ at v
        rw [eq, run_add, h, exit_absorbing] at v
        cases v
end BickfordStyle

namespace PittStyle

/-- Three sites in the source read diagram: the first geared bit, or
    one of the two restoration bits. The transient lane remembers which
    branch was taken. The chain's retained bit is shared across the sites. -/
inductive Port where
  | entry | restore (old : Bool) | exit (old : Bool)
  deriving DecidableEq, Repr

structure ReadState where
  port : Port
  bit : Bool
  deriving DecidableEq, Repr

def readStep : Step ReadState
  | ⟨.entry, b⟩ => some ⟨.restore (Pitt.decoded (Pitt.visit b).1), (Pitt.visit b).2⟩
  | ⟨.restore old, b⟩ => some ⟨.exit old, (Pitt.visit b).2⟩
  | ⟨.exit _, _⟩ => none

def ready (c : ReadState) : Prop :=
  match c.port with
  | .restore _ => False
  | _ => True

theorem read_firstExit (b : Bool) :
    FirstExit readStep ready ⟨.entry,b⟩ ⟨.exit b,b⟩ 2 := by
  constructor
  · decide
  · cases b <;> rfl
  · trivial
  · intro i p lt
    have e : i = 1 := by omega
    subst i
    cases b <;> exact ⟨_, rfl, by simp [ready]⟩

/-- The common first-exit contract agrees with Pitt's native output. -/
theorem read_native (b : Bool) :
    Pitt.read b = (b,b) := Pitt.read_contract b

end PittStyle

namespace AniStyle

open Ani.Fig9

def ready (s : State X) : Prop :=
  match s.1 with
  | .exit _ => True
  | _ => False

theorem trace (f : X → X) (n : Nat) (s : State X) :
    Common.run (advance f) n s = Ani.Fig9.run f n s := by
  induction n generalizing s with
  | zero => rfl
  | succ n ih =>
    cases h : advance f s with
    | none => simp [Common.run, Ani.Fig9.run, h]
    | some v => simpa [Common.run, Ani.Fig9.run, h] using ih v

/-- Counts setter, tunnel transaction, and reader; the payload tunnel
    is explicitly a macro here, not an individual switch visit. -/
theorem edge_firstExit (f : X → X) (caller : Caller) (b : Bool) (x : X) :
    FirstExit (advance f) ready (start caller b x)
      (.exit caller, mark caller, f x) 3 := by
  constructor
  · decide
  · rw [trace, correct]
  · trivial
  · intro i p lt
    have h : i = 1 ∨ i = 2 := by omega
    rcases h with rfl | rfl
    · exact ⟨_, (trace f _ _).trans (internal f caller b x).1, by simp [ready]⟩
    · exact ⟨_, (trace f _ _).trans (internal f caller b x).2, by simp [ready]⟩
end AniStyle

namespace UMCStyle

open UMCFormal.MergedPayload

def ready (c : Configuration) : Prop :=
  match c.1 with
  | .exit _ => True
  | .atPort _ _ => False

theorem trace (n : Nat) (s : Configuration) :
    Common.run advance n s = UMCFormal.MergedPayload.run n s := by
  induction n generalizing s with
  | zero => rfl
  | succ n ih =>
    cases h : advance s with
    | none => simp [Common.run, UMCFormal.MergedPayload.run, h]
    | some v => simpa [Common.run, UMCFormal.MergedPayload.run, h] using ih v

/-- Import, rather than re-prove or edit, the old UMC native graph.
    The common contract is an immediate consequence of its actual wiring. -/
theorem mergedPayload_firstExit (b : Bool) (e : Entry) :
    FirstExit advance ready (enter e, init b)
      (.exit (output b e), init !b) (time e) := by
  constructor
  · cases e <;> decide
  · rw [trace, transition]
  · trivial
  · intro i _ lt
    obtain ⟨site, port, state, path⟩ := noEarlyExit b e i lt
    exact ⟨(.atPort site port,state), (trace _ _).trans path, by simp [ready]⟩

end UMCStyle

#print axioms AniStyle.edge_firstExit
#print axioms UMCStyle.mergedPayload_firstExit
#print axioms BickfordStyle.ring_firstExit
#print axioms PittStyle.read_firstExit

end PriorArt.Normalize
