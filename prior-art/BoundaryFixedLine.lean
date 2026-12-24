import BoundaryUndecidable
import ExactMinsky

/-!
# A fixed primitive source for the two-entrance alternator

The partial function is exactly the repository's signed-line step. Only
the reset image varies. One exposed source move therefore corresponds to
one primitive toggle. This instance treats restoration of the initial
image as a single abstract row. It makes no claim that a whole-image
reset is a local step.
-/

namespace PriorArt.BoundaryFixedLine
open FixedNeighbor FixedNeighbor.SignedReplay
open BoundaryAlternator BoundaryUndecidable

abbrev Snapshot := Pos Int Stop × Store Int

def primitive (z : Snapshot) : Option Snapshot := step lineWire z.1 z.2

def image (p : Program) (v : Nat) : Start := Seven.encode p.machine (launch p v)

def initial (p : Program) (v : Nat) : Snapshot :=
  (.inlet 0 13, lineStore (image p v).config.tape)

theorem port (p : Program) (v : Nat) :
    lineInlet (image p v).config = .inlet 0 13 := by
  obtain ⟨head,state⟩ := Seven.same_inlet p.machine (launch p v)
  unfold image lineInlet Start.config
  simp only [head,state]
  rfl

theorem run_steps {k : Nat} {p q : Pos Int Stop} {s t : Store Int}
    (h : Steps lineWire k p s q t) : Common.run primitive k (p,s) = some (q,t) := by
  induction h with
  | nil => rfl
  | more h _ ih =>
    rw [Common.run]
    simp only [primitive,h,Option.bind_some]
    exact ih

theorem domain (p : Program) (v : Nat) :
    Stops p v ↔ ∃ y, TableResult (image p v) y := by
  unfold image
  rw [← Seven.table_domain]
  constructor
  · rintro ⟨k,f,h,g⟩
    exact ⟨f,k,(run_trace _ _ _ _).mp h,by simpa [machineStep] using g⟩
  · rintro ⟨f,k,h,g⟩
    exact ⟨k,f,(run_trace _ _ _ _).mpr h,by simpa [machineStep] using g⟩

/-- A malformed terminal cannot supply a false positive. A nonhalting
    simulation has genuine primitive traces of every finite length. -/
theorem halts_iff_stops (p : Program) (v : Nat) :
    Halts primitive (initial p v) ↔ Stops p v := by
  rw [domain,initial,← port]
  constructor
  · rintro ⟨k,f,path,stop⟩
    apply Classical.byContradiction
    intro no
    have live := (source_nonhalting_iff_arbitrarily_long_traces (image p v).config).mp
      (fun ⟨n,c,h,g⟩ => no ⟨c.tape,n,c,h,g,rfl⟩)
    obtain ⟨_,_,longer⟩ := live (k+1)
    have more := run_steps longer
    rw [Common.run_append,path] at more
    simp [Common.run,stop] at more
  · rintro ⟨y,res⟩
    obtain ⟨k,t,h,_⟩ := (unbounded_exact _ _).mp res
    exact ⟨k,(_,t),run_steps h,rfl⟩

/-- Port 13 is a blind-line inlet. Its fixed successor is another inlet,
    independently of the bank image. -/
theorem live_two (s : Store Int) :
    (Common.run primitive 2 (.inlet 0 13,s)).isSome = true := by rfl

/-- The fixed entry has no short exceptional cases. On a halting
    image the two singleton masks are precisely the minimal repairs. -/
theorem exact_masks (p : Program) (v : Nat) (W : Bool → Bool) (r : Bool → Snapshot × Bool) :
    Masked primitive (initial p v) W r ↔
      (Stops p v → W false = true ∨ W true = true) := by
  rw [masked_iff,Conditions,halts_iff_stops]
  refine ⟨fun h => h.2.2,fun h => ⟨?_,?_,h⟩⟩
  · rintro ⟨y,run,stop⟩
    cases Option.some.inj run
    cases stop
  · rintro ⟨y,run,stop⟩
    have live : (Common.run primitive 2 (initial p v)).isSome = true := live_two _
    rw [show 2 = 1 + 1 from rfl,Common.run_append,run] at live
    simp [Common.run,stop] at live

def SafeInstance (p : Program) (v : Nat) : Prop :=
  Agreement primitive (initial p v) (fun _ => (initial p v,false))

theorem safe_iff_nonhalting (p : Program) (v : Nat) :
    SafeInstance p v ↔ ¬ Stops p v :=
  (quotient_iff_not_halts _ _ _).trans (not_congr (halts_iff_stops p v))

theorem no_safety_recognizer (code : Program → Nat) :
    ¬ ∃ D, Recognizes code SafeInstance D := no_recognizer code _ safe_iff_nonhalting

theorem no_safety_decider (code : Program → Nat) :
    ¬ ∃ D, Decides code SafeInstance D := no_decider code _ safe_iff_nonhalting

#print axioms halts_iff_stops
#print axioms exact_masks
#print axioms no_safety_recognizer
#print axioms no_safety_decider

end PriorArt.BoundaryFixedLine
