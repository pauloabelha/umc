import ExactMinsky
import BinaryTape

/-!
# Termination before decoding

All statements in this file concern the raw halt wire. An output convention
can neither hide an unwanted halt nor turn a boundary crossing into success.
-/

open FixedNeighbor FixedNeighbor.SignedReplay
namespace Seven
variable {n : Nat} (M : Cocke.Machine n)
open Cocke.Ordinary (Bounded Matches Run)

def result (t : Cocke.Ordinary.Config n) (f : Cocke.Config n) : Prop :=
  ∃ k u, Run M k t u ∧ M u.state (u.tape u.head) = none ∧ Matches u f

/-- A total encoder, defined even on finite windows that truncate the input.
    Correctness requires only a bound on the initial support. -/
def loadMachine (t : Cocke.Ordinary.Config n) (r : Nat) : Start :=
  encode M (Cocke.Ordinary.encode t r)

variable {t : Cocke.Ordinary.Config n} {r : Nat}

/-- The actual physical port number (the control index is zero-based). -/
theorem fixed_start (t : Cocke.Ordinary.Config n) (r : Nat) :
    lineInlet (loadMachine M t r).config = .inlet 0 123 := by
  obtain ⟨head, state⟩ := same_inlet M (Cocke.Ordinary.encode t r)
  unfold loadMachine lineInlet Start.config
  simp only [head,state]
  rfl

/-- Every legal terminal has a finite witness and persists upon extension. -/
theorem simulate (b : Bounded t r) {f : Cocke.Config n} (p : result M t f) :
    ∃ g, LineResult (loadMachine M t r) (outTape M f g) ∧
      AllLarger (loadMachine M t r) (outTape M f g) := by
  obtain ⟨g,res⟩ := writes_answer M ((Cocke.Ordinary.halt_iff b M f).mp p)
  exact ⟨g, (unbounded_exact _ _).mp res, res.all_larger⟩

/-- A primitive marble halt exhibits an ordinary source halt and a complete
    encoding of its terminal configuration, including the two tape halves. -/
theorem reflect (b : Bounded t r) {y : Tape} (h : LineResult (loadMachine M t r) y) :
    ∃ f g, result M t f ∧ y = outTape M f g := by
  obtain ⟨f, g, p, e⟩ := reads_answer M ((unbounded_exact _ _).mpr h)
  exact ⟨f, g, (Cocke.Ordinary.halt_iff b M f).mpr p, e⟩

/-- Domain equality on the fixed circuit, with no decoding side condition. -/
theorem halting (b : Bounded t r) :
    (∃ f, result M t f) ↔ ∃ y, LineResult (loadMachine M t r) y := by
  constructor
  · rintro ⟨_,p⟩
    obtain ⟨_,h,_⟩ := simulate M b p
    exact ⟨_,h⟩
  · rintro ⟨_,h⟩
    obtain ⟨_,_,p,_⟩ := reflect M b h
    exact ⟨_,p⟩

/-- Raw nontermination is equivalent to the existence of arbitrarily long
    traces in the same fixed graph. Here the marble always starts at (0,123). -/
theorem divergence (b : Bounded t r) :
    (¬ ∃ f, result M t f) ↔
      ∀ k, ∃ p s, Steps lineWire k (.inlet 0 123)
        (lineStore (loadMachine M t r).config.tape) p s := by
  have agree : (∃ f, result M t f) ↔
      ∃ k u, SourceRun k (loadMachine M t r).config u ∧ instruction (output u) = none := by
    rw [halting M b]
    constructor
    · rintro ⟨y, h⟩
      obtain ⟨_,_,p,stop,_⟩ := (unbounded_exact _ _).mpr h
      exact ⟨_,_,p,stop⟩
    · rintro ⟨k,u,p,stop⟩
      exact ⟨u.tape,(unbounded_exact _ _).mp ⟨k,u,p,stop,rfl⟩⟩
  rw [agree, source_nonhalting_iff_arbitrarily_long_traces, fixed_start]

/-- The largest nonblank address on the result side is a visible marker.
    Even the smallest successful board supplies all the symbols the reader needs. -/
theorem window (f : Cocke.Config n) (g : Nat) {a : Start} {lo hi : Int}
    (h : BoardResult a lo hi (outTape M f g)) :
    (body M f g ++ [3]).length ≤ hi.toNat + 1 := by
  have nz : outTape M f g (body M f g).length ≠ 0 := by
    rw [output_at, tape_focus _ 3 []]
    decide
  have bound := (board_contains h _ nz).2
  simp only [List.length_append, List.length_cons, List.length_nil]
  omega

#print axioms fixed_start
#print axioms simulate
#print axioms reflect
#print axioms halting
#print axioms divergence
#print axioms window
end Seven
