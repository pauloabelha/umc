import Balance

/-!
# Counting changed destinations

Compare departure number j at a site only when both runs made that
departure. A mismatched pair costs one. Unpaired departures are paid
for by conservation. The bound counts *all* positive exit differences
at once and allows the two snapshots to contain marbles in transit.
-/
namespace SingleSpout

variable {V E : Type}

/-- Number of mismatches among the first k pairs. -/
def changes {P : Type} [DecidableEq P] (f g : Nat → P) : Nat → Nat
  | 0 => 0
  | k+1 => changes f g k + if f k = g k then 0 else 1

private theorem sum_cons (x : V) (xs : List V) (f : V → Nat) :
    total (x :: xs) f = f x + total xs f := rfl

private theorem sum_zero (xs : List V) : total xs (fun _ => 0) = 0 := by
  induction xs <;> simp_all [total]

private theorem sum_le (xs : List V) {f g : V → Nat} (h : ∀ v, f v ≤ g v) :
    total xs f ≤ total xs g := by
  induction xs with
  | nil => exact Nat.le_refl _
  | cons x xs ih => exact Nat.add_le_add (h x) ih

private theorem sum_le_add (xs : List V) {f g h : V → Nat}
    (bound : ∀ v, f v ≤ g v + h v) :
    total xs f ≤ total xs g + total xs h := by
  induction xs with
  | nil => exact Nat.le_refl _
  | cons x xs ih =>
    simp only [sum_cons]
    rw [Nat.add_add_add_comm]
    exact Nat.add_le_add (bound x) ih

private theorem one [DecidableEq V] (xs : List V) (nodup : xs.Nodup) (x : V) :
    total xs (fun p => if x = p then 1 else 0) ≤ 1 := by
  suffices total xs (fun p => if x = p then 1 else 0) = xs.count x by
    rw [this]
    exact List.nodup_iff_count.mp nodup x
  clear nodup
  induction xs with
  | nil => rfl
  | cons v vs ih =>
    rw [sum_cons, ih, List.count_cons, Nat.add_comm]
    simp only [beq_iff_eq, eq_comm (a := x)]

variable [DecidableEq V] [DecidableEq E]

/-- At one site, identical pairs cancel. Every other departure of the
    first run can contribute at most once to the observed excess. -/
private theorem local_bound (f g : Nat → V ⊕ E) (obs : List (V ⊕ E))
    (unique : obs.Nodup) (m n : Nat) :
    total obs (fun p => sent f p m - sent g p n) ≤ changes f g (min m n) + (m - n) := by
  have paired (k : Nat) :
      total obs (fun p => sent f p k - sent g p k) ≤ changes f g k := by
    induction k with
    | zero => simp [sent, changes, sum_zero]
    | succ k ih =>
      by_cases h : f k = g k
      · simp only [sent, changes, h, if_true, Nat.add_zero, Nat.add_sub_add_right]
        exact ih
      · rw [changes, if_neg h]
        apply Nat.le_trans _ (Nat.add_le_add ih (one obs unique (f k)))
        apply sum_le_add
        intro p
        rw [sent, sent]
        omega
  rcases Nat.le_total m n with h | h
  · rw [Nat.min_eq_left h, Nat.sub_eq_zero_of_le h, Nat.add_zero]
    apply Nat.le_trans _ (paired m)
    apply sum_le
    intro p
    apply Nat.sub_le_sub_left
    induction h with
    | refl => exact Nat.le_refl _
    | step _ ih =>
      rw [sent]
      exact Nat.le_trans ih (Nat.le_add_right _ _)
  · rw [Nat.min_eq_right h]
    induction h with
    | refl => simpa using paired n
    | @step k hk ih =>
      rw [Nat.succ_sub hk, Nat.succ_eq_add_one (k - n), ← Nat.add_assoc]
      apply Nat.le_trans _ (Nat.add_le_add ih (one obs unique (f k)))
      apply sum_le_add
      intro p
      rw [sent]
      omega

/-- Taking positive parts after merging streams can only decrease the sum. -/
private theorem merge_bound {S P : Type} (xs : List S) (obs : List P)
    (f g : S → P → Nat) (cost : S → Nat)
    (bound : ∀ v, total obs (fun p => f v p - g v p) ≤ cost v) :
    total obs (fun p => total xs (fun v => f v p) - total xs (fun v => g v p))
      ≤ total xs cost := by
  induction xs with
  | nil => exact Nat.le_of_eq (sum_zero obs)
  | cons v vs ih =>
    apply Nat.le_trans _ (Nat.add_le_add (bound v) ih)
    apply sum_le_add
    intro p
    simp only [sum_cons]
    omega

def routingChanges (r s : Room V E) (a b : Trial V) :=
  total r.sites (fun v => changes (r.wire v) (s.wire v) (min (a.departed v) (b.departed v)))

variable {r s : Room V E} {supply : V → Nat} {a b : Trial V}

/-- A simultaneous bound on any finite set of distinct exits. Equal
    ending inventories cancel site by site, even for different routes. -/
theorem routing_bound (sites : r.sites = s.sites)
    (ha : Balanced r supply a) (hb : Balanced s supply b)
    (exits : List E) (unique : exits.Nodup) :
    total exits (fun e => arrived r a (.inr e) - arrived s b (.inr e)) ≤
      routingChanges r s a b + total r.sites (fun v => b.held v - a.held v) := by
  let diff (p : V ⊕ E) := arrived r a p - arrived s b p
  let obs : List (V ⊕ E) := exits.map Sum.inr ++ r.sites.map Sum.inl
  have nodup : obs.Nodup := by
    have d := r.unique
    simp [obs, List.Nodup, List.pairwise_append, List.pairwise_map, ne_eq] at unique d ⊢
    exact ⟨unique, d⟩
  let extra (v : V) := a.departed v - b.departed v
  let mis (v : V) := changes (r.wire v) (s.wire v) (min (a.departed v) (b.departed v))
  have routes : total obs diff ≤ routingChanges r s a b + total r.sites extra := by
    unfold diff arrived
    rw [← sites]
    apply Nat.le_trans _ (sum_le_add r.sites (f := fun v => mis v + extra v)
      (g := mis) (h := extra) (fun _ => Nat.le_refl _))
    exact merge_bound r.sites obs
      (fun v p => sent (r.wire v) p (a.departed v))
      (fun v p => sent (s.wire v) p (b.departed v)) _
      (fun v => local_bound _ _ obs nodup _ _)
  have split : total obs diff =
      total exits (fun e => diff (.inr e)) + total r.sites (fun v => diff (.inl v)) := by
    simp [obs, total, Function.comp_def]
  have stock : total r.sites extra ≤ total r.sites (fun v => b.held v - a.held v) +
      total r.sites (fun v => diff (.inl v)) := by
    apply sum_le_add
    intro v
    have l := ha v
    have h := hb v
    unfold extra diff
    omega
  rw [split] at routes
  have result := Nat.le_trans routes (Nat.add_le_add (Nat.le_refl _) stock)
  rw [← Nat.add_assoc] at result
  exact Nat.le_of_add_le_add_right result

theorem routing_required (sites : r.sites = s.sites)
    (ha : Balanced r supply a) (hb : Balanced s supply b) (target : E) {n H : Nat}
    (gap : arrived s b (.inr target) + n ≤ arrived r a (.inr target))
    (stock : total s.sites b.held ≤ H) :
    n ≤ H + routingChanges r s a b := by
  have bound := routing_bound sites ha hb [target] (by simp)
  simp only [total, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Nat.add_zero] at bound
  have inv : total r.sites (fun v => b.held v - a.held v) ≤ H := by
    rw [sites]
    exact Nat.le_trans (sum_le _ (fun v => Nat.sub_le _ _)) stock
  unfold total at inv
  omega

private def always (x : Bool) : Room Unit Bool :=
  ⟨[()], by simp, by simp, fun _ _ => .inr x⟩

private theorem always_count (x : Bool) (t : Trial Unit) (p : Unit ⊕ Bool) :
    arrived (always x) t p = if Sum.inr x = p then t.departed () else 0 := by
  simp only [arrived, always, total, List.map_cons, List.map_nil, List.sum_cons,
    List.sum_nil, Nat.add_zero]
  induction t.departed () with
  | zero => simp [sent]
  | succ k ih =>
    rw [sent, ih]
    split <;> simp

/-- Both coefficients are sharp, simultaneously, for arbitrary snapshots.
    A site sends c+h marbles to the left in the first trial. In the second
    it sends c to the right and still holds h. -/
theorem routing_sharp (c h : Nat) :
    ∃ (r s : Room Unit Bool) (a b : Trial Unit),
      r.sites = s.sites ∧ Balanced r (fun _ => c + h) a ∧ Balanced s (fun _ => c + h) b ∧
      routingChanges r s a b = c ∧ total r.sites (fun v => b.held v - a.held v) = h ∧
      total [false, true] (fun e => arrived r a (.inr e) - arrived s b (.inr e)) = c + h := by
  let a : Trial Unit := ⟨fun _ => c + h, fun _ => 0⟩
  let b : Trial Unit := ⟨fun _ => c, fun _ => h⟩
  refine ⟨always false, always true, a, b, rfl, ?_, ?_, ?_, ?_, ?_⟩
  · intro v
    simp [always_count, a]
  · intro v
    simp [always_count, b]
  · have changed (n : Nat) : changes (fun _ => (Sum.inr false : Unit ⊕ Bool))
        (fun _ => Sum.inr true) n = n := by
      induction n with
      | zero => rfl
      | succ n ih => simp [changes, ih]
    simp [routingChanges, total, a, b, always, Nat.min_eq_right (Nat.le_add_right c h), changed]
  · simp [total, a, b, always]
  · simp [total, always_count, a, b]

#print axioms routing_sharp
#print axioms routing_bound
#print axioms routing_required
end SingleSpout
