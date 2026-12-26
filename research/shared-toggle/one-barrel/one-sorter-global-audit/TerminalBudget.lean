import ColorTraffic

/-! A vector-valued bound on observed terminal traffic. Coalesced material
outlets do not purchase any discordance budget: such a sorter is neutral.
Finite balanced counts are necessary, not sufficient, for physical runs. -/
namespace MarbleRoom.TerminalBudget
open SingleSpout
open MarbleRoom.ColorTraffic
variable {V E : Type} [DecidableEq V] [DecidableEq E]

private theorem add_rows {P : Type} (ps : List P) {f g h : P → Nat}
    (bound : ∀ p, f p ≤ g p + h p) : total ps f ≤ total ps g + total ps h := by
  induction ps with
  | nil => exact Nat.le_refl _
  | cons p ps ih =>
    have bp := bound p
    simp only [total, List.map_cons, List.sum_cons] at *
    omega

private theorem zero_row {P : Type} (ps : List P) : total ps (fun _ => 0) = 0 := by
  induction ps <;> simp_all [total]

private theorem singleton_bound {P : Type} [DecidableEq P]
    (ps : List P) (distinct : ps.Nodup) (x : P) :
    total ps (fun p => if x = p then 1 else 0) ≤ 1 := by
  suffices total ps (fun p => if x = p then 1 else 0) = ps.count x by
    rw [this]
    exact List.nodup_iff_count.mp distinct x
  induction ps with
  | nil => rfl
  | cons p ps ih =>
    simp only [total, List.map_cons, List.sum_cons] at *
    rw [ih distinct.of_cons, List.count_cons, Nat.add_comm]
    simp only [beq_iff_eq, eq_comm (a := x)]

private theorem sent_increasing (wire : Nat → V ⊕ E) (p : V ⊕ E)
    {m n : Nat} (h : m ≤ n) : sent wire p m ≤ sent wire p n := by
  induction h with
  | refl => exact Nat.le_refl _
  | step _ ih =>
    rw [sent]
    exact Nat.le_trans ih (Nat.le_add_right _ _)

/-- A prefix discrepancy has one shared budget across any finite list
of distinct destinations, not a separate budget for each outlet. -/
theorem prefix_vector (wire : Nat → V ⊕ E) (ps : List (V ⊕ E))
    (distinct : ps.Nodup) (a b : Nat) :
    total ps (fun p => sent wire p a - sent wire p b) ≤ a-b := by
  rcases Nat.le_total a b with short | long
  · have none p := Nat.sub_eq_zero_of_le (sent_increasing wire p short)
    simp [none, zero_row]
  · induction long with
    | refl => simp [zero_row]
    | @step n le ih =>
      rw [Nat.succ_sub le]
      have one := singleton_bound ps distinct (wire n)
      apply Nat.le_trans _ (Nat.add_le_add ih one)
      apply add_rows
      intro p
      exact Nat.le_of_eq (by rw [sent, Nat.sub_add_comm (sent_increasing wire p le)])

private theorem gather {S P : Type} (sites : List S) (ps : List P)
    (x y : S → P → Nat) (budget : S → Nat)
    (per : ∀ v, total ps (fun p => x v p - y v p) ≤ budget v) :
    total ps (fun p => total sites (fun v => x v p) -
        total sites (fun v => y v p)) ≤ total sites budget := by
  induction sites with
  | nil => exact Nat.le_of_eq (zero_row ps)
  | cons v vs ih =>
    simp only [total, List.map_cons, List.sum_cons] at *
    apply Nat.le_trans _ (Nat.add_le_add (per v) ih)
    apply add_rows
    intro p
    omega

private theorem spout_count (dest p : V ⊕ E) (n : Nat) :
    sent (spout dest) p n = if dest = p then n else 0 := by
  induction n with
  | zero => simp [sent]
  | succ n ih =>
    rw [sent, ih]
    unfold spout
    split <;> simp_all

private theorem spout_sum (dest p : V ⊕ E) (c h : Nat) :
    sent (spout dest) p c + sent (spout dest) p h =
      sent (spout dest) p (c+h) := by
  simp only [spout_count]
  split <;> simp_all

/-- Only actual discrimination, where the two material destinations are
different, contributes an extra budget. -/
def effectiveDiscord (r : MarbleRoom.ColorTraffic.Room V E) (a b : MarbleRoom.ColorTraffic.Trial V)
    (v : V) : Nat :=
  match r.rule v with
  | .neutral _ => 0
  | .sorter c h => if c = h then 0 else splitDiscord a b v

theorem effective_le_discord (r : MarbleRoom.ColorTraffic.Room V E)
    (a b : MarbleRoom.ColorTraffic.Trial V) (v : V) :
    effectiveDiscord r a b v ≤ discord r a b v := by
  unfold effectiveDiscord discord
  cases r.rule v with
  | neutral w => simp
  | sorter c h => by_cases eq : c = h <;> simp [eq]

theorem local_vector (r : MarbleRoom.ColorTraffic.Room V E)
    (a b : MarbleRoom.ColorTraffic.Trial V) (ps : List (V ⊕ E))
    (distinct : ps.Nodup) (v : V) :
    total ps (fun p => sends r a v p - sends r b v p) ≤
      dep a v - dep b v + effectiveDiscord r a b v := by
  unfold sends effectiveDiscord
  cases e : r.rule v with
  | neutral w =>
    simpa using prefix_vector w ps distinct (dep a v) (dep b v)
  | sorter c h =>
    by_cases same : c = h
    · subst h
      simpa [spout_sum, dep] using prefix_vector (spout c) ps distinct (dep a v) (dep b v)
    · simp only [if_neg same]
      have row : total ps (fun p => (sent (spout c) p (a.control v) +
          sent (spout h) p (a.helper v)) - (sent (spout c) p (b.control v) +
          sent (spout h) p (b.helper v))) ≤
          total ps (fun p => sent (spout c) p (a.control v) -
          sent (spout c) p (b.control v)) +
          total ps (fun p => sent (spout h) p (a.helper v) -
          sent (spout h) p (b.helper v)) := by
        apply add_rows
        intro p
        omega
      have upper := Nat.le_trans row (Nat.add_le_add
        (prefix_vector (spout c) ps distinct (a.control v) (b.control v))
        (prefix_vector (spout h) ps distinct (a.helper v) (b.helper v)))
      apply Nat.le_trans upper
      simp only [splitDiscord, dep]
      omega

private def ports (vs : List V) (es : List E) : List (V ⊕ E) :=
  es.map Sum.inr ++ vs.map Sum.inl

omit [DecidableEq V] [DecidableEq E] in
private theorem ports_unique (vs : List V) (es : List E)
    (hv : vs.Nodup) (he : es.Nodup) : (ports vs es).Nodup := by
  unfold ports
  rw [List.nodup_append]
  refine ⟨?_, ?_, ?_⟩
  · rw [List.Nodup, List.pairwise_map]
    exact he.imp (by intro a b h eq; exact h (Sum.inr.inj eq))
  · rw [List.Nodup, List.pairwise_map]
    exact hv.imp (by intro a b h eq; exact h (Sum.inl.inj eq))
  · intro a ha b hb
    obtain ⟨_,_,rfl⟩ := List.mem_map.mp ha
    obtain ⟨_,_,rfl⟩ := List.mem_map.mp hb
    simp

omit [DecidableEq V] [DecidableEq E] in
private theorem ports_total (vs : List V) (es : List E) (f : V ⊕ E → Nat) :
    total (ports vs es) f = total es (fun e => f (.inr e)) +
      total vs (fun v => f (.inl v)) := by
  induction es with
  | nil => simp [ports,total,Function.comp_def]
  | cons e es ih =>
    simp only [ports,List.map_cons,List.cons_append,total,List.sum_cons] at *
    rw [ih]
    omega

/-- Total positive discrepancy across distinct observed external exits
is paid by inventory discrepancy and actual material-sensitive traffic. -/
theorem terminal_vector_budget (r : MarbleRoom.ColorTraffic.Room V E)
    (supply : V → Nat) (a b : MarbleRoom.ColorTraffic.Trial V)
    (ha : MarbleRoom.ColorTraffic.Balanced r supply a)
    (hb : MarbleRoom.ColorTraffic.Balanced r supply b)
    (es : List E) (distinct : es.Nodup) :
    total es (fun e => arrivals r a (.inr e) - arrivals r b (.inr e)) ≤
      total r.sites (fun v => b.held v - a.held v) +
      total r.sites (effectiveDiscord r a b) := by
  let inside (v : V) := arrivals r a (.inl v) - arrivals r b (.inl v)
  let outside := total es (fun e => arrivals r a (.inr e) - arrivals r b (.inr e))
  let departures (v : V) := dep a v - dep b v
  have rout : outside + total r.sites inside ≤
      total r.sites departures + total r.sites (effectiveDiscord r a b) := by
    have pr : total (ports r.sites es) (fun p => arrivals r a p - arrivals r b p) ≤
        total r.sites (fun v => departures v + effectiveDiscord r a b v) := by
      unfold arrivals
      apply gather
      intro v
      exact local_vector r a b _ (ports_unique _ _ r.unique distinct) v
    rw [ports_total] at pr
    exact Nat.le_trans pr (add_rows r.sites (fun v => Nat.le_refl _))
  have stock : total r.sites departures ≤
      total r.sites (fun v => b.held v - a.held v) + total r.sites inside := by
    apply add_rows
    intro v
    unfold departures inside
    have l := ha v
    have rr := hb v
    omega
  omega

/-- At settled equal inventory, the whole positive output distribution
difference is paid by effective sorter discordance. -/
theorem settled_vector (r : MarbleRoom.ColorTraffic.Room V E)
    (supply : V → Nat) (a b : MarbleRoom.ColorTraffic.Trial V)
    (ha : MarbleRoom.ColorTraffic.Balanced r supply a)
    (hb : MarbleRoom.ColorTraffic.Balanced r supply b)
    (held : a.held = b.held) (es : List E) (distinct : es.Nodup) :
    total es (fun e => arrivals r a (.inr e) - arrivals r b (.inr e)) ≤
      total r.sites (effectiveDiscord r a b) := by
  have ex := terminal_vector_budget r supply a b ha hb es distinct
  simpa [held, zero_row] using ex


/-- The positive-part exchange cost counts the same amount whichever
experiment is considered first. -/
theorem effective_symmetric (r : MarbleRoom.ColorTraffic.Room V E)
    (a b : MarbleRoom.ColorTraffic.Trial V) (v : V) :
    effectiveDiscord r a b v = effectiveDiscord r b a v := by
  unfold effectiveDiscord
  cases r.rule v with
  | neutral w => rfl
  | sorter c h =>
    by_cases same : c = h
    · simp [same]
    · simp only [if_neg same, splitDiscord_eq_cross]
      rw [Nat.add_comm, Nat.min_comm (a.control v - b.control v),
        Nat.min_comm (a.helper v - b.helper v)]

/-- The two directions combined are the L1 difference of observed terminal
counts. Equal stock implies the symmetric bound 2 * the effective budget. -/
theorem settled_l1_budget (r : MarbleRoom.ColorTraffic.Room V E)
    (supply : V → Nat) (a b : MarbleRoom.ColorTraffic.Trial V)
    (ha : MarbleRoom.ColorTraffic.Balanced r supply a)
    (hb : MarbleRoom.ColorTraffic.Balanced r supply b)
    (held : a.held = b.held) (es : List E) (distinct : es.Nodup) :
    total es (fun e => (arrivals r a (.inr e) - arrivals r b (.inr e)) +
        (arrivals r b (.inr e) - arrivals r a (.inr e))) ≤
      2 * total r.sites (effectiveDiscord r a b) := by
  have x := settled_vector r supply a b ha hb held es distinct
  have y := settled_vector r supply b a hb ha held.symm es distinct
  have eq : effectiveDiscord r b a = effectiveDiscord r a b := by
    funext v
    exact effective_symmetric r b a v
  rw [eq] at y
  have sum := add_rows es (f := fun e =>
      (arrivals r a (.inr e) - arrivals r b (.inr e)) +
      (arrivals r b (.inr e) - arrivals r a (.inr e)))
    (g := fun e => arrivals r a (.inr e) - arrivals r b (.inr e))
    (h := fun e => arrivals r b (.inr e) - arrivals r a (.inr e))
    (fun _ => Nat.le_refl _)
  omega

/-- A sorter with identical outlets cannot contribute any budget. -/
theorem coalesced_zero (r : MarbleRoom.ColorTraffic.Room V E)
    (a b : MarbleRoom.ColorTraffic.Trial V) (v : V) (p : V ⊕ E)
    (wire : r.rule v = .sorter p p) :
    effectiveDiscord r a b v = 0 := by
  simp [effectiveDiscord,wire]


/-! A tight finite example: two distinct sorters exchange one unit of
control/helper traffic across trials, with the same global material
multiplicity and equal site supply. Each individual exit has discrepancy
one, while the joint positive discrepancy is two. This is a balanced
routing example, not an S/T room. -/
namespace Example
def r : MarbleRoom.ColorTraffic.Room (Fin 2) (Fin 4) where
  sites := [0,1]
  unique := by decide
  complete := by decide
  rule v := if v = 0 then .sorter (.inr 0) (.inr 2)
    else .sorter (.inr 1) (.inr 3)

def a : MarbleRoom.ColorTraffic.Trial (Fin 2) :=
  ⟨fun v => if v = 0 then 1 else 0, fun v => if v = 0 then 0 else 1, fun _ => 0⟩

def b : MarbleRoom.ColorTraffic.Trial (Fin 2) :=
  ⟨fun v => if v = 0 then 0 else 1, fun v => if v = 0 then 1 else 0, fun _ => 0⟩

theorem a_balance : MarbleRoom.ColorTraffic.Balanced r (fun _ => 1) a := by unfold MarbleRoom.ColorTraffic.Balanced; decide
theorem b_balance : MarbleRoom.ColorTraffic.Balanced r (fun _ => 1) b := by unfold MarbleRoom.ColorTraffic.Balanced; decide

-- A sends material C to 0, H to 3; B sends H to 2, C to 1.
theorem global_color_equal :
    total r.sites a.control = total r.sites b.control ∧
    total r.sites a.helper = total r.sites b.helper := by decide

theorem tight_vector :
    total ([0,1,2,3] : List (Fin 4))
      (fun e => arrivals r a (.inr e) - arrivals r b (.inr e)) = 2 ∧
    total r.sites (effectiveDiscord r a b) = 2 := by decide

theorem individual_bound :
    ∀ e : Fin 4, arrivals r a (.inr e) - arrivals r b (.inr e) ≤ 1 := by decide

#print axioms tight_vector
#print axioms a_balance
#print axioms b_balance
end Example

#print axioms prefix_vector
#print axioms local_vector
#print axioms terminal_vector_budget
#print axioms settled_vector
#print axioms settled_l1_budget
#print axioms coalesced_zero
end MarbleRoom.TerminalBudget
