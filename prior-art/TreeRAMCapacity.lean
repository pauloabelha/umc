import FullImportInitialization

/-! Cut observations and physical capacity are informational lower bounds
rather than estimates of switch contacts or geometric transport length. -/
namespace PriorArt.TreeRAMCapacity

/-- A finite alphabet contains no more distinct messages than its
enumeration: prove directly by deleting the used element. -/
private theorem distinct_subset_length {α : Type} [BEq α] [LawfulBEq α]
    (xs ys : List α) (distinct : xs.Nodup)
    (included : ∀ x ∈ xs, x ∈ ys) : xs.length ≤ ys.length := by
  induction xs generalizing ys with
  | nil => simp
  | cons a xs ih =>
    have nd := List.nodup_cons.mp distinct
    have mem := included a List.mem_cons_self
    have tail : ∀ x ∈ xs, x ∈ ys.erase a := by
      intro x hx
      have ne : x ≠ a := by intro h; subst x; exact nd.1 hx
      exact (List.mem_erase_of_ne ne).mpr (included x (List.mem_cons_of_mem a hx))
    have bound := ih (ys.erase a) nd.2 tail
    rw [List.length_erase_of_mem mem] at bound
    have ynonempty : 0 < ys.length := by
      cases ys with
      | nil => simp at mem
      | cons y ys => simp
    simp only [List.length_cons]
    omega

/-- If the exterior retained state and the chosen read entry are fixed,
a decoder that sees only the completed transcript must distinguish every
logical word. This does not require the transcript to be a single exit. -/
theorem cut_injective {w : Nat} {Message : Type}
    (cut : Fin (2^w) → Message) (decode : Message → Fin (2^w))
    (correct : ∀ v, decode (cut v) = v) :
    ∀ i j, cut i = cut j → i = j := by
  intro i j h
  rw [← correct i,← correct j,h]

private theorem image_nodup {α : Type} {n : Nat} (f : Fin n → α)
    (inj : ∀ i j, f i = f j → i = j) : (List.ofFn f).Nodup := by
  unfold List.Nodup
  rw [List.pairwise_iff_getElem]
  intro i j hi hj lt
  simp only [List.getElem_ofFn]
  intro e
  have eq := congrArg Fin.val (inj _ _ e)
  change i = j at eq
  omega

theorem cut_capacity {w : Nat} {Message : Type} [BEq Message] [LawfulBEq Message]
    (cut : Fin (2^w) → Message) (decode : Message → Fin (2^w))
    (correct : ∀ v, decode (cut v) = v)
    (allowed : List Message) (covered : ∀ v, cut v ∈ allowed) :
    2^w ≤ allowed.length := by
  have b := distinct_subset_length (List.ofFn cut) allowed
    (image_nodup cut (cut_injective cut decode correct))
    (by intro m hm; obtain ⟨i,rfl⟩ := List.mem_ofFn.mp hm; exact covered i)
  simpa using b

/-- A single completed cut event selected from at most three outputs
cannot reveal an arbitrary two-bit word. Two binary departures could
do so, but that is a different, serial protocol. -/
theorem three_outlets_insufficient (cut : Fin 4 → Fin 3)
    (decode : Fin 3 → Fin 4) :
    ¬ (∀ v, decode (cut v) = v) := by
  intro h
  have b := cut_capacity (w := 2) cut decode h (List.ofFn fun i : Fin 3 => i)
    (fun v => List.mem_ofFn.mpr ⟨cut v,rfl⟩)
  simp at b

/-- Storage is bounded by the number of distinguishable physical binary
configurations. If the only retained degrees of freedom are P bits, there
are at most 2^P encodings, and all logical memories must be representable.
Any additional retained positions, analogue states, control token or
external store count as extra carriers and invalidate the premise if omitted. -/
theorem retained_binary_lower_bound (logicalBits physicalBits : Nat)
    (encode : Fin (2^logicalBits) → Fin (2^physicalBits))
    (decode : Fin (2^physicalBits) → Fin (2^logicalBits))
    (correct : ∀ v, decode (encode v) = v) : logicalBits ≤ physicalBits := by
  have bound := cut_capacity encode decode correct
    (List.ofFn fun i : Fin (2^physicalBits) => i)
    (fun v => List.mem_ofFn.mpr ⟨encode v,rfl⟩)
  simp only [List.length_ofFn] at bound
  apply Nat.le_of_not_gt
  intro lt
  have p := Nat.pow_lt_pow_right (a := 2) (by decide) lt
  omega

theorem four_mebibyte_retained_lower_bound (physicalBits : Nat)
    (encode : Fin (2^(4*1024*1024*8)) → Fin (2^physicalBits))
    (decode : Fin (2^physicalBits) → Fin (2^(4*1024*1024*8)))
    (correct : ∀ v, decode (encode v) = v) : 33554432 ≤ physicalBits :=
  retained_binary_lower_bound (4*1024*1024*8) physicalBits encode decode correct

#print axioms cut_capacity
#print axioms three_outlets_insufficient
#print axioms retained_binary_lower_bound
#print axioms four_mebibyte_retained_lower_bound
end PriorArt.TreeRAMCapacity
