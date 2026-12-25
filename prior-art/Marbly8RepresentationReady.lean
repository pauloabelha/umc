import Marbly8UniformBase

namespace MarbleCore.Marbly8Uniform
open PriorArt Certificate Common HierarchicalReceipt FullImportCheck ScopedHierarchy
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical OneBarrelReceiptAdapter

/-- Symbolic loader check: every literal initializer is an actual bit;
all other Source values are obtained by an ordinary bit projection.
This is static artifact data, independent of any input byte or program. -/
def sourceBitSafe : Source → Bool
  | .literal n => n<2
  | _ => true
def planBitSafe (l : Layout) : Bool := (plan l).toList.all sourceBitSafe

theorem evaluate_bit {src : Source} (h : sourceBitSafe src=true) (rom : Array Word) (s : State) :
    evaluate rom s src<2 := by
  cases src with
  | literal n => exact of_decide_eq_true h
  | rom pc field k => simp [evaluate,bit]; omega
  | reg r k => cases r <;> simp [evaluate,bit] <;> omega
  | mem addr k => simp [evaluate,bit]; omega
  | address k => simp [evaluate,bit]; omega

theorem canonical_bit {l : Layout} (h : planBitSafe l=true) (rom : Array Word) (s : State)
    (b : Nat) (mem : b∈(canonical l rom s).toList) : b<2 := by
  rw [←canonical_plan,Array.toList_map] at mem
  obtain ⟨src,hs,rfl⟩ := List.mem_map.mp mem
  exact evaluate_bit (List.all_eq_true.mp h src hs) rom s

/-- Every input byte, ROM image, register/RAM state and address has a
literal valid Boolean ready encoding. This does not claim every arbitrary
binary vector is representable. Canonical marker constants are explicit
in the symbolic plan, and checkpoint-compatible native pending stages
remain separate from the retained logical representation. -/
theorem canonical_valid_state {d : Compact} {l : Layout}
    (good : check d=true) (can : checkCanonical d l=true) (safe : planBitSafe l=true)
    (rom : Array Word) (s : State) :
    validState (decode d) (canonical l rom s).toList=true := by
  have len := canonical_length can rom s
  obtain ⟨b,flat⟩ := import_certificate good
  have shared : Shared (decode d) := by rw [←flat]; exact flatten_shared b
  simp only [validState,Bool.and_eq_true,beq_iff_eq]
  refine ⟨len, List.all_eq_true.mpr ?_⟩
  intro pair hp
  obtain ⟨i,hi,eq⟩ := List.mem_iff_getElem.mp hp
  rw [List.getElem_zip] at eq
  rw [←eq]
  have bound : i<(decode d).sites.length := by rw [List.length_zip] at hi; omega
  have rb : i<(canonical l rom s).toList.length := by omega
  have hs : (decode d).sites[i]?.getD ⟨sl,[]⟩=(decode d).sites[i] := by simp [List.getElem?_eq_getElem bound]
  have sc := shared i (decode d).sites[i] (List.getElem?_eq_getElem bound)
  rw [sc]
  exact decide_eq_true (canonical_bit safe rom s _ (List.getElem_mem rb))

theorem canonical_native_from_rest {d : Compact} {l : Layout}
    (good : check d=true) (can : checkCanonical d l=true) (safe : planBitSafe l=true)
    (rom : Array Word) (s : State) :
    FullMatches (decode d) (representation d l rom s) (prepare (representation d l rom s)) := by
  obtain ⟨b,flat⟩ := import_certificate good
  have shared : Shared (decode d) := by rw [←flat]; exact flatten_shared b
  exact shared_validState_prepare shared (canonical_valid_state good can safe rom s)

#print axioms canonical_valid_state
#print axioms canonical_native_from_rest
end MarbleCore.Marbly8Uniform
