import ExactMinsky

/-!
# Two finite outputs and one infinite run from the same input

The tape starts blank. Both terminating programs write 1, step right,
write the chosen bit, step left and halt over the original 1. Their final
configurations differ in exactly the square immediately to the right.
The third program always steps right and has no halting row.

The proofs transfer these source executions to the fixed wire network.
The evaluations measure inscriptions and run two source steps only.
-/
open FixedNeighbor.SignedReplay
namespace Seven.Examples
open Cocke.Examples (writer)

def blank : Cocke.Config 2 := ⟨0, false, 0, 0⟩

def result (bit : Bool) : Cocke.Config 2 := ⟨1, true, 0, bit.toNat⟩

def foreverRight : Cocke.Machine 2 := fun _ _ => some ⟨true, false, 1⟩

/-- Four unary codes separated by A, with a total of 60 cells. -/
private def fixedInput : W := 3 :: (ys 20 ++ 3 :: (ys 4 ++ 3 :: (ys 28 ++ 3 :: ys 4)))

theorem same_input :
    data (writer false) blank = data (writer true) blank ∧
    data (writer false) blank = data foreverRight blank := by
  have h₀ : data (writer false) blank = fixedInput := rfl
  have h₁ : data (writer true) blank = fixedInput := rfl
  have h₂ : data foreverRight blank = fixedInput := rfl
  exact ⟨h₀.trans h₁.symm,h₀.trans h₂.symm⟩

theorem writer_halts (bit : Bool) : Halts (writer bit) blank (result bit) := by
  refine ⟨2, .more (a := ⟨true,false,1⟩) rfl (.more (a := ⟨bit,true,1⟩) rfl ?_), rfl⟩
  cases bit <;> exact .nil _

/-- Count the paired payload letters with a fixed reader starting at cell 0.
    There is always a state and a separator, with one extra R for the set bit. -/
theorem sample_count (bit : Bool) (g k : Nat)
    (long : (body (writer bit) (result bit) g ++ [3]).length ≤ k) :
    (readCodes (sample (outTape (writer bit) (result bit) g) k)).map List.length =
      some (4 + 2*bit.toNat) := by
  rw [sample_output, sample_tape _ _ long, body, readCodes_ok, Option.map_some, List.length_map]
  cases bit <;> rfl

private theorem board (bit : Bool) :
    ∃ g, SomeBoard (encode (writer bit) blank) (outTape (writer bit) (result bit) g) := by
  obtain ⟨g, h⟩ := writes_answer _ (writer_halts bit)
  exact ⟨g, (exact_tape _ _).mp h⟩

/-- On one common finite interval both runs halt, and the output region
    distinguishes them without inspecting the program at negative addresses. -/
theorem two_programs :
    ∃ lo hi y₀ y₁,
      BoardResult (encode (writer false) blank) lo hi y₀ ∧
      BoardResult (encode (writer true) blank) lo hi y₁ ∧
      (readCodes (sample y₀ (hi.toNat + 1))).map List.length = some 4 ∧
      (readCodes (sample y₁ (hi.toNat + 1))).map List.length = some 6 := by
  obtain ⟨g₀,l₀,h₀,r₀⟩ := board false
  obtain ⟨g₁,l₁,h₁,r₁⟩ := board true
  let size (bit : Bool) (g : Nat) := (body (writer bit) (result bit) g ++ [3]).length
  let k := max (size false g₀) (size true g₁)
  let hi := max (max h₀ h₁) (k : Int)
  have fits : k ≤ hi.toNat + 1 := by unfold hi; omega
  refine ⟨min l₀ l₁, hi, _, _,
    r₀.extend (Int.min_le_left _ _) (by unfold hi; omega),
    r₁.extend (Int.min_le_right _ _) (by unfold hi; omega), ?_, ?_⟩
  · exact sample_count false g₀ _ (Nat.le_trans (Nat.le_max_left _ _) fits)
  · exact sample_count true g₁ _ (Nat.le_trans (Nat.le_max_right _ _) fits)

/-- The same starting port is used even for the nonterminating program. -/
theorem no_halt :
    (encode foreverRight blank).head = 0 ∧ (encode foreverRight blank).control = 6 ∧
    ¬ ∃ y, UnboundedResult (encode foreverRight blank).config y := by
  obtain ⟨h,q⟩ := same_inlet foreverRight blank
  refine ⟨h,q,?_⟩
  rintro ⟨y, run⟩
  obtain ⟨_,_,_,stop⟩ := (table_domain foreverRight blank).mpr
    ⟨y,(unbounded_exact _ _).mpr run⟩
  cases stop

#print axioms two_programs
#print axioms no_halt

/-- Program length, input length and the right-hand bit for a two-step halt. -/
private def summary (M : Cocke.Machine 2) : Nat × Nat × Option Nat :=
  let afterTwo := do
    let a ← M blank.state blank.read
    let c := Cocke.move blank a
    let b ← M c.state c.read
    let f := Cocke.move c b
    if (M f.state f.read).isNone then some f.right else none
  ((book (Cocke.compiler M)).length, (items (Cocke.compiler M) (Cocke.word blank)).length,
    afterTwo)

#eval summary (writer false)
#eval summary (writer true)
#eval summary foreverRight
end Seven.Examples
