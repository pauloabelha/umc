import TreeRAM12Costs
import TreeRAMCapacity

namespace PriorArt.TreeRAM12
open Certificate HierarchicalReceipt Common OneBarrelReceiptAdapter

theorem low_metered (a : Fin 2) (x y : Fin 4) :
    ∃ es, replay circuit es (config toggleLowEntry a x y) = some (lowExpected a x y) ∧
      FirstExit (advance circuit) (fun z => ready z = true)
        (config toggleLowEntry a x y) (lowExpected a x y) (lowCalls a) ∧
      es.length = lowCalls a ∧ cut es = [4] ∧ contacts es = 7*lowCalls a :=
  meter_sound (low_checked a x y) (low_meter_checked a x y)

theorem high_metered (a : Fin 2) (x y : Fin 4) :
    ∃ es, replay circuit es (config toggleHighEntry a x y) = some (highExpected a x y) ∧
      FirstExit (advance circuit) (fun z => ready z = true)
        (config toggleHighEntry a x y) (highExpected a x y) (highCalls a) ∧
      es.length = highCalls a ∧ cut es = [4] ∧ contacts es = 7*highCalls a :=
  meter_sound (high_checked a x y) (high_meter_checked a x y)

theorem address_metered (a : Fin 2) (x y : Fin 4) :
    ∃ es, replay circuit es (config toggleAddressEntry a x y) = some (addressExpected a x y) ∧
      FirstExit (advance circuit) (fun z => ready z = true)
        (config toggleAddressEntry a x y) (addressExpected a x y) addressCalls ∧
      es.length = addressCalls ∧ cut es = [4] ∧ contacts es = 7*addressCalls :=
  meter_sound (address_checked a x y) (address_meter_checked a x y)

theorem actual_cut (a : Fin 2) (x y : Fin 4) :
    observedCut circuit (config readEntry a x y) = some [(selector a x y).val] := by
  have h := read_meter_checked a x y
  unfold meterCheck at h
  unfold observedCut
  cases ht : trace circuit 200 (config readEntry a x y) with
  | none => simp [ht] at h
  | some p =>
    rcases p with ⟨es,z⟩
    simp [ht] at h
    simp [h.1.2]

/-- Compare all four words at a fixed address, leaving the other word and
the caller/ready state unchanged. Only the selected logical word varies. -/
def varyingRead (a : Fin 2) (other v : Fin 4) : Config :=
  config readEntry a (if a.val = 0 then v else other)
    (if a.val = 0 then other else v)

theorem cut_decodes_word (a : Fin 2) (other v : Fin 4) :
    observedCut circuit (varyingRead a other v) = some [v.val] := by
  unfold varyingRead
  rw [actual_cut]
  by_cases he : a.val = 0 <;> simp [selector,he]

theorem four_cut_transcripts_distinct (a : Fin 2) (other : Fin 4) :
    ∀ u v : Fin 4, u ≠ v →
      observedCut circuit (varyingRead a other u) ≠
      observedCut circuit (varyingRead a other v) := by
  intro u v different same
  rw [cut_decodes_word,cut_decodes_word] at same
  simp at same
  exact different (Fin.ext same)

/-- One fixed-width two-bit read is safe; any different claimed word
really requires a different observable cut transcript. -/
theorem word_return_uses_four_outcomes (a : Fin 2) (other : Fin 4) :
    ([observedCut circuit (varyingRead a other 0),
      observedCut circuit (varyingRead a other 1),
      observedCut circuit (varyingRead a other 2),
      observedCut circuit (varyingRead a other 3)]).Nodup := by
  simp only [cut_decodes_word]
  decide

#print axioms low_metered
#print axioms high_metered
#print axioms address_metered
#print axioms four_cut_transcripts_distinct
#print axioms word_return_uses_four_outcomes
end PriorArt.TreeRAM12
