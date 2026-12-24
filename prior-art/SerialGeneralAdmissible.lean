import SerialTransferFrame
import RegisterBlueprint

namespace MarbleCore.SerialRAMGenerator
open PriorArt Certificate TypedElaboration FlatImport
open RegisterCell RegisterBank

def fits (s : Shape) : Position → Bool := typedPosValid (16*allCells s) (2+2*s.k)

theorem call_fits (s : Shape) (r : Nat) (op : Operation) (hr : r < allCells s) :
    fits s (call r op) = true := by
  cases op <;> simp [fits,call,SerialRAM12.call,entry,entryMap,opCode,positionCode,typedPosValid] <;> omega

theorem mem_fits (s : Shape) (a i : Nat) (op : Operation)
    (ha : a < words s) (hi : i < s.w) : fits s (call (mem s a i) op) = true := by
  have h := (mem_bounds s a i ha hi).2
  apply call_fits
  unfold allCells; omega

theorem node_fits (s : Shape) (ctx h : Nat) (op : Operation)
    (hc : ctx < contexts s) (hh : h < nodes s) :
    fits s (call (node s ctx h) op) = true := by
  have hn := node_bound s ctx h hc hh
  apply call_fits
  unfold allCells; omega

theorem context_fits (s : Shape) (ctx a : Nat) (hc : ctx < contexts s) (ha : a < words s) :
    fits s (contextDestination s ctx a) = true := by
  unfold contextDestination
  split
  · exact mem_fits s _ _ _ ha (by assumption)
  · apply mem_fits _ _ _ _ ha
    unfold contexts at hc
    omega

theorem decoderEntry_fits (s : Shape) (ctx : Nat) (hc : ctx < contexts s) :
    fits s (decoderEntry s ctx) = true := by
  unfold decoderEntry
  split
  · exact context_fits s ctx 0 hc (Nat.pow_pos (by decide))
  · exact node_fits s ctx 0 .read hc (by omega)

theorem nextAddressWrite_fits (s : Shape) (ctx h v : Nat)
    (hc : ctx < contexts s) (hh : h < nodes s) (hv : v < 2) :
    fits s (nextAddressWrite s ctx h v) = true := by
  have hl : h+1 < 2^s.k := by unfold nodes words at hh; omega
  have hd : depth h < s.k := (Nat.log2_lt (by omega)).mpr hl
  unfold nextAddressWrite
  dsimp only
  split
  · rename_i sameLevel
    have bound : 2^(depth h+1) ≤ 2^s.k := Nat.pow_le_pow_right (by decide) (by omega)
    unfold firstAtDepth at sameLevel
    apply node_fits s ctx _ _ hc
    unfold nodes words
    omega
  · split
    · rename_i hc'
      exact node_fits s _ _ _ hc' (heap_internal hd (Nat.pow_pos (by decide)))
    · simp only [fits,typedPosValid,decide_eq_true_eq]
      omega

/-- Every static continuation is well-typed, including the address
replica writer chain and externally exposed completion channels. -/
theorem continuation_fits (s : Shape) (r o : Nat) (hw : 0 < s.w)
    (hr : r < allCells s) (ho : o < 4) : fits s (continuation s r o) = true := by
  unfold continuation
  split
  · rename_i hA
    dsimp only
    have hn : 0 < nodes s := by
      by_cases z : nodes s = 0
      · simp [addrCells,z] at hA
      · omega
    have hc : r/nodes s < contexts s := by
      apply (Nat.div_lt_iff_lt_mul hn).mpr
      simpa [addrCells] using hA
    have hh : r%nodes s < nodes s := Nat.mod_lt _ hn
    split
    · rename_i hb
      try dsimp only
      split
      · exact node_fits s _ _ _ hc (by assumption)
      · rename_i hleaf
        have ha : 2*(r%nodes s)+1+o-nodes s < words s := by
          have he : nodes s+1 = words s := by
            unfold nodes
            have p : 0 < words s := Nat.pow_pos (by decide)
            omega
          omega
        exact context_fits s _ _ hc ha
    · exact nextAddressWrite_fits s _ _ _ hc hh (by omega)
  · split
    · rename_i hM
      try dsimp only
      have hi : (r-addrCells s)%s.w < s.w := Nat.mod_lt _ hw
      split
      · exact call_fits _ _ _ (ext_bounds s _ hi).2
      · split
        · exact call_fits _ _ _ (ext_bounds s _ (by assumption)).2
        · simp [fits,typedPosValid] <;> omega
    · try dsimp only
      have hi : r-(addrCells s+memoryCells s) < s.w := by unfold allCells at hr; omega
      split
      · apply decoderEntry_fits
        unfold contexts; omega
      · split
        · apply decoderEntry_fits
          unfold contexts; omega
        · simp [fits,typedPosValid] <;> omega

theorem renamed_fits (s : Shape) (p : Position) (hw : 0 < s.w)
    (h : typedPosValid (16*allCells s) (4*allCells s) p = true) :
    fits s (SerialRAM12.renameExit (exitWire s) p) = true := by
  cases p with
  | inlet r i => exact h
  | exit o =>
    simp only [typedPosValid,decide_eq_true_eq] at h
    exact continuation_fits s (o/4) (o%4) hw (by omega) (by omega)

/-- All generated wires and all shared primitive tables validate.
Consequently the exact typed elaboration exists for every positive width. -/
theorem layout_admissible (s : Shape) (hw : 0 < s.w) :
    validSL (layout s) = true := by
  have bank := bank_admissible (allCells s)
  unfold validSL
  rw [sites_count]
  change ((bankCircuit (allCells s)).sites.map (fun t =>
    {t with wires := t.wires.map (SerialRAM12.renameExit (exitWire s))})).all _ = true
  apply List.all_eq_true.mpr
  intro t ht
  obtain ⟨u,hu,rfl⟩ := List.mem_map.mp ht
  have hb := List.all_eq_true.mp bank u hu
  simp only [bank_count,Bool.and_eq_true,List.all_eq_true,decide_eq_true_eq,beq_iff_eq] at hb
  simp only [Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq,List.length_map,List.all_eq_true]
  refine ⟨hb.1,?_⟩
  intro p hp
  obtain ⟨q,hq,rfl⟩ := List.mem_map.mp hp
  exact renamed_fits s q hw (hb.2 q hq)

def blueprint (s : Shape) (hw : 0 < s.w) :
    Blueprint (2*(layout s).sites.length) (layout s).exitCount :=
  importValid (layout s) (by rw [sites_count]; unfold allCells; omega)
    (layout_admissible s hw)

theorem blueprint_exact (s : Shape) (hw : 0 < s.w) :
    flatten (blueprint s hw) = layout s := flatten_import _ _ _

#print axioms continuation_fits
#print axioms layout_admissible
#print axioms blueprint_exact
end MarbleCore.SerialRAMGenerator
