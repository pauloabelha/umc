import FractionBoard
import Polygame

namespace UMC.PolygameBoard
open UMC

/-- Observer-side decoder. No board transition inspects the integer. -/
def v2 (n : Nat) : Nat :=
  if h : 0 < n ∧ n % 2 = 0 then 1 + v2 (n / 2) else 0
termination_by n
decreasing_by omega

theorem v2Power (m : Nat) : v2 (2^m) = m := by
  induction m with
  | zero => rw [Nat.pow_zero, v2]; decide
  | succ m ih =>
    rw [Nat.pow_succ, v2]
    have pos : 0 < 2^m := Nat.pow_pos (by decide)
    have h : 0 < 2^m * 2 ∧ (2^m * 2) % 2 = 0 := by
      simp [Nat.mul_pos pos]
    rw [dif_pos h, Nat.mul_div_cancel _ (by decide : 0 < 2), ih]
    omega

def decode (y : Nat) : Option Nat :=
  let m := v2 (v2 y)
  if Polygame.value m = y then some m else none

theorem decodeValue (m : Nat) : decode (Polygame.value m) = some m := by
  unfold decode Polygame.value
  rw [v2Power, v2Power]
  simp

theorem decodeIff (y m : Nat) : decode y = some m ↔ y = Polygame.value m := by
  constructor
  · intro h
    simp only [decode] at h
    split at h
    next accepted =>
      injection h with hm
      simpa [hm] using accepted.symm
    next => contradiction
  · rintro rfl
    exact decodeValue m

/-- One fixed compiled board program realizes a catalogue result whenever
    the exact POLYGAME reference has that result. This does not assume
    or prove the existence of a catalogue number for every source. -/
theorem realizesCatalogue (c n m : Nat) (h : Polygame.RefComputes c n m) :
    let p := FractionBoard.program Polygame.table
    let init := FractionBoard.input Polygame.table (Polygame.catalogueInput c n)
    ∃ (width : CM2Refinement.Widths) (out : CM2Refinement.Words) (ticks : Nat),
      CM2Refinement.Positive width ∧
      CM2Dispatch.run p ticks
        (CM2Refinement.observe p init (CM2Refinement.encode width init)) =
        some (.stopped .halt out.banks (CM2Dispatch.clearTags p.length)) ∧
      decode (CounterLimbs.value out.a) = some m ∧ CounterLimbs.value out.b = 0 := by
  obtain ⟨width,out,ticks,pos,run,ha,hb⟩ :=
    FractionBoard.realizesHalt Polygame.table (Polygame.catalogueInput c n)
      (Polygame.value m) h
  exact ⟨width,out,ticks,pos,run,by rw [ha,decodeValue],hb⟩

/-- The selected board family has fixed control and varying capacity.
    The external decoder accepts exactly the requested catalogue output. -/
def BoardComputes (c n m : Nat) : Prop :=
  FractionBoard.HaltsWith Polygame.table (Polygame.catalogueInput c n)
    ⟨Polygame.value m,0⟩

theorem boardComputesIff (c n m : Nat) :
    BoardComputes c n m ↔ Polygame.RefComputes c n m :=
  FractionBoard.haltIff Polygame.table (Polygame.catalogueInput c n) (Polygame.value m)

/-- This isolates the only source-side premise in the catalogue result.
    The theorem does not import it as an axiom. -/
theorem boardCatalogue (G : Nat → Nat → Prop) (c : Nat)
    (sourceCorrect : ∀ n m, Polygame.RefComputes c n m ↔ G n m) :
    ∀ n m, BoardComputes c n m ↔ G n m :=
  fun n m => (boardComputesIff c n m).trans (sourceCorrect n m)

theorem catalogue77Zero : BoardComputes 77 0 0 :=
  (boardComputesIff 77 0 0).2 ((Polygame.compiledComputes 77 0 0).1 Polygame.catalogue77Zero)

#print axioms decodeIff
#print axioms realizesCatalogue
#print axioms boardComputesIff
#print axioms boardCatalogue
#print axioms catalogue77Zero
end UMC.PolygameBoard
