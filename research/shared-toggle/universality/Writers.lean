import Direct

/-!
# Two writers on an initially blank tape

Each machine writes one at the origin, writes its chosen bit one square
to the right, and returns to halt over the one. The second write is cheaper
when it changes the blank, since it then needs no correction.
-/

open FixedNeighbor FixedNeighbor.SignedReplay
namespace Direct.Writers
open Cocke.Examples (writer)

def blank : Int → Bool := fun _ => false
def answer (bit : Bool) := update (update blank 0 true) 1 bit

/-- The terminal records address zero and state one. All flags are clear. -/
def finishes (bit : Bool) (k : Nat) : Prop :=
  Steps (board (writer bit)) k (entry 0 (slot (0 : Fin 2) false)) (memory blank)
    (.terminal (some (0, 1))) (memory (answer bit))

private theorem trace (bit : Bool) : finishes bit (if bit then 170 else 225) := by
  have first := instruction_exact (writer bit) 0 0 blank
  have second := instruction_exact (writer bit) 1 1 (update blank 0 true)
  have stop := instruction_exact (writer bit) 0 1 (answer bit)
  have keep : update (answer bit) 0 true = answer bit := by
    funext x
    by_cases hx : x = 0
    · subst x
      rfl
    · exact if_neg hx
  change Steps _ 100 _ _ (.terminal (some (0, 1))) (memory (update (answer bit) 0 true)) at stop
  rw [keep] at stop
  cases bit <;> exact (first.append second).append stop

/-- The respective costs are 25 + 100 + 100 and 25 + 45 + 100. -/
theorem two_writers : finishes false 225 ∧ finishes true 170 :=
  ⟨trace false, trace true⟩

/-- The central switches at addresses zero and one give the two output bits. -/
theorem readout (bit : Bool) :
    inspect (n := 2) (memory (answer bit)) 0 = true ∧
    inspect (n := 2) (memory (answer bit)) 1 = bit := ⟨rfl, rfl⟩

#print axioms two_writers
#print axioms readout
end Direct.Writers
