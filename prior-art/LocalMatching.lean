import LocalBinaryBridge

/-!
# Optimality certificates for binary sites

A forced label costs one unit. A matching of residual edges requires
one additional, distinct label per edge. A cover as large as the matching
certifies the optimum without relying on the algorithm that found either.
-/
namespace PriorArt.ShortCalls.Binary
open OperationalQuotient SelectiveResidual SelectiveOperational
variable {J I P : Type}

def Separate (e f : P × P) : Prop :=
  e.1 ≠ f.1 ∧ e.1 ≠ f.2 ∧ e.2 ≠ f.1 ∧ e.2 ≠ f.2

variable [DecidableEq P]

/-- Every distinct witness can be charged to one list position.
The list being charged may itself contain repetitions. -/
private theorem count_subset (xs ys : List P) (unique : xs.Nodup)
    (sub : ∀ x ∈ xs, x ∈ ys) : xs.length ≤ ys.length := by
  induction xs generalizing ys with
  | nil => simp
  | cons a xs ih =>
    obtain ⟨fresh,tail⟩ := List.nodup_cons.mp unique
    have mem := sub a (by simp)
    have bound : xs.length ≤ (ys.erase a).length := by
      apply ih _ tail
      intro x hx
      have ne : x ≠ a := by intro eq; subst x; exact fresh hx
      exact (List.mem_erase_of_ne ne).mpr (sub x (List.mem_cons_of_mem _ hx))
    rw [List.length_erase_of_mem mem] at bound
    have pos := List.length_pos_of_mem mem
    rw [List.length_cons]
    omega

private def pick (xs : List P) (e : P × P) := if e.1 ∈ xs then e.1 else e.2

private theorem picks_distinct (xs : List P) (edges : List (P × P))
    (sep : edges.Pairwise Separate) : (edges.map (pick xs)).Nodup := by
  apply List.pairwise_map.mpr
  apply List.Pairwise.imp _ sep
  intro e f h
  obtain ⟨ll,lr,rl,rr⟩ := h
  unfold pick
  split <;> split <;> assumption

variable (N : Binary J I P) [DecidableEq J]

omit [DecidableEq P] in
def Matching (edges : List (P × P)) : Prop :=
  edges.Pairwise Separate ∧ ∀ e ∈ edges, N.Edge e.1 e.2

variable [Nonempty J]

def ListSafe (r : P → Bool) (xs : List P) : Prop :=
  ∀ h, wrappedQuotient N.circuit N.entry (fun p => xs.contains p) r zero h ↔
    Legal (strict N.circuit N.entry) zero h

theorem matching_lower_bound (forced : List P) (edges : List (P × P))
    (unique : forced.Nodup) (units : ∀ p ∈ forced, N.Forced p)
    (matching : N.Matching edges) (r : P → Bool) (xs : List P)
    (safe : N.ListSafe r xs) :
    forced.length + edges.length ≤ xs.length := by
  obtain ⟨includeForced,cover⟩ :=
    (N.quotient_iff_cover (fun p => xs.contains p) r).mp safe
  have distinct : (forced ++ edges.map (pick xs)).Nodup := by
    apply List.nodup_append.mpr
    refine ⟨unique,picks_distinct xs edges matching.1,?_⟩
    intro p hp q hq eq
    obtain ⟨e,he,rfl⟩ := List.mem_map.mp hq
    have unit := units p hp
    obtain ⟨_,left,right,_⟩ := matching.2 e he
    unfold pick at eq
    split at eq
    · exact left (eq ▸ unit)
    · exact right (eq ▸ unit)
  have subset : ∀ x ∈ forced ++ edges.map (pick xs), x ∈ xs := by
    intro x hx
    rcases List.mem_append.mp hx with hf | hm
    · exact List.contains_iff_mem.mp (includeForced x (units x hf))
    obtain ⟨e,he,rfl⟩ := List.mem_map.mp hm
    have hit := cover _ _ (matching.2 e he)
    unfold pick
    split
    · assumption
    · rename_i miss
      exact List.contains_iff_mem.mp (hit.resolve_left
        (fun h => miss (List.contains_iff_mem.mp h)))
  simpa using count_subset _ xs distinct subset

/-- The proposed list protects precisely the forced labels and the supplied
cover. Its length is optimal against every safe list and every initialization
of the fresh identities. -/
theorem matching_optimal (forced cover : List P) (edges : List (P × P))
    (units : ∀ p, p ∈ forced ↔ N.Forced p) (unique : (forced ++ cover).Nodup)
    (hits : ∀ a b, N.Edge a b → a ∈ cover ∨ b ∈ cover)
    (matching : N.Matching edges) (equal : cover.length = edges.length) :
    (∀ r, N.ListSafe r (forced ++ cover)) ∧
    (forced ++ cover).length = forced.length + edges.length ∧
    (∀ r xs, N.ListSafe r xs → (forced ++ cover).length ≤ xs.length) := by
  refine ⟨?_,by simp [equal],?_⟩
  · intro r
    apply (N.quotient_iff_cover (fun p => (forced ++ cover).contains p) r).mpr
    constructor
    · intro p hp
      exact List.contains_iff_mem.mpr (List.mem_append.mpr (.inl ((units p).mpr hp)))
    · intro a b e
      rcases hits a b e with ha | hb
      · exact .inl (List.contains_iff_mem.mpr (List.mem_append.mpr (.inr ha)))
      · exact .inr (List.contains_iff_mem.mpr (List.mem_append.mpr (.inr hb)))
  · intro r xs safe
    rw [List.length_append,equal]
    exact N.matching_lower_bound forced edges (List.nodup_append.mp unique).1
      (fun p hp => (units p).mp hp) matching r xs safe

#print axioms matching_lower_bound
#print axioms matching_optimal
end PriorArt.ShortCalls.Binary
