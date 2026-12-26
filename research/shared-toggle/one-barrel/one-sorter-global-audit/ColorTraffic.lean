import Balance

/-! Material-sensitive generalization of the single-spout flow obstruction.
This is a counting theorem, independent of timing and the number of sites.
No claim that every balanced trial is physically reachable. -/
namespace MarbleRoom.ColorTraffic
open SingleSpout
variable {V E : Type} [DecidableEq V] [DecidableEq E]

inductive Rule (V E : Type) where
  | neutral (wire : Nat → V ⊕ E)
  | sorter (control helper : V ⊕ E)

structure Room (V E : Type) where
  sites : List V
  unique : sites.Nodup
  complete : ∀ v, v ∈ sites
  rule : V → Rule V E

structure Trial (V : Type) where
  control : V → Nat
  helper : V → Nat
  held : V → Nat

def dep (a : Trial V) (v : V) := a.control v + a.helper v

def sends (r : Room V E) (a : Trial V) (v : V) (p : V ⊕ E) : Nat :=
  match r.rule v with
  | .neutral w => sent w p (dep a v)
  | .sorter c h => sent (spout c) p (a.control v) + sent (spout h) p (a.helper v)

def arrivals (r : Room V E) (a : Trial V) (p : V ⊕ E) :=
  total r.sites (fun v => sends r a v p)

def Balanced (r : Room V E) (supply : V → Nat) (a : Trial V) : Prop :=
  ∀ v, dep a v + a.held v = supply v + arrivals r a (.inl v)

/-- Extra positive departure discrepancy invisible to aggregate counts.
It is zero when both materials' counts move in the same direction. -/
def splitDiscord (a b : Trial V) (v : V) : Nat :=
  (a.control v - b.control v + (a.helper v - b.helper v)) - (dep a v - dep b v)

def discord (r : Room V E) (a b : Trial V) (v : V) : Nat :=
  match r.rule v with
  | .neutral _ => 0
  | .sorter _ _ => splitDiscord a b v

private theorem row_le_add {P : Type} (ps : List P) {f g h : P → Nat}
    (bound : ∀ p, f p ≤ g p + h p) : total ps f ≤ total ps g + total ps h := by
  induction ps with
  | nil => exact Nat.le_refl _
  | cons p ps ih =>
    have bp := bound p
    simp only [total, List.map_cons, List.sum_cons] at *
    omega

private theorem total_zero {P : Type} (ps : List P) : total ps (fun _ => 0) = 0 := by
  induction ps <;> simp_all [total]

private theorem gather {S P : Type} (sites : List S) (ports : List P)
    (x y : S → P → Nat) (budget : S → Nat)
    (per : ∀ v, total ports (fun p => x v p - y v p) ≤ budget v) :
    total ports (fun p => total sites (fun v => x v p) - total sites (fun v => y v p)) ≤ total sites budget := by
  induction sites with
  | nil => exact Nat.le_of_eq (total_zero ports)
  | cons v vs ih =>
    simp only [total, List.map_cons, List.sum_cons] at *
    apply Nat.le_trans _ (Nat.add_le_add (per v) ih)
    apply row_le_add
    intro p
    omega

private def ports (vs : List V) (target : E) := Sum.inr target :: vs.map Sum.inl

omit [DecidableEq V] [DecidableEq E] in
private theorem total_ports (vs : List V) (target : E) (f : V ⊕ E → Nat) :
    total (ports vs target) f = f (.inr target) + total vs (fun v => f (.inl v)) := by
  simp [ports, total, Function.comp_def]

/-- Each local row contributes at most its aggregate excess plus the
material redistribution not seen by that aggregate. -/
theorem local_bound (r : Room V E) (a b : Trial V) (target : E) (v : V) :
    (sends r a v (.inr target) - sends r b v (.inr target)) +
      total r.sites (fun w => sends r a v (.inl w) - sends r b v (.inl w)) ≤
        dep a v - dep b v + discord r a b v := by
  rw [← total_ports r.sites target (fun p => sends r a v p - sends r b v p)]
  unfold sends discord
  cases e : r.rule v with
  | neutral w =>
    rw [total_ports]
    simpa using prefix_bound w target r.sites r.unique (dep a v) (dep b v)
  | sorter c h =>
    let ps := ports r.sites target
    have row : total ps (fun p => (sent (spout c) p (a.control v) + sent (spout h) p (a.helper v)) -
        (sent (spout c) p (b.control v) + sent (spout h) p (b.helper v))) ≤
        total ps (fun p => sent (spout c) p (a.control v)-sent (spout c) p (b.control v)) +
        total ps (fun p => sent (spout h) p (a.helper v)-sent (spout h) p (b.helper v)) := by
      apply row_le_add
      intro p
      omega
    have hc := prefix_bound (spout c) target r.sites r.unique (a.control v) (b.control v)
    have hh := prefix_bound (spout h) target r.sites r.unique (a.helper v) (b.helper v)
    rw [← total_ports r.sites target (fun p => sent (spout c) p (a.control v) - sent (spout c) p (b.control v))] at hc
    rw [← total_ports r.sites target (fun p => sent (spout h) p (a.helper v) - sent (spout h) p (b.helper v))] at hh
    have upper := Nat.le_trans row (Nat.add_le_add hc hh)
    apply Nat.le_trans upper
    simp only [splitDiscord, dep]
    omega

/-- If two finite executions get the same aggregate marble supply, exit excess
can only come from bounded inventory or discordant material traffic. -/
theorem exit_excess_hold_diff (r : Room V E) (supply : V → Nat) (a b : Trial V)
    (ha : Balanced r supply a) (hb : Balanced r supply b) (target : E) :
    arrivals r a (.inr target) - arrivals r b (.inr target) ≤
      total r.sites (fun v => b.held v - a.held v) + total r.sites (discord r a b) := by
  let inside (v : V) := arrivals r a (.inl v) - arrivals r b (.inl v)
  let outside := arrivals r a (.inr target) - arrivals r b (.inr target)
  let departures (v : V) := dep a v - dep b v
  have rout : outside + total r.sites inside ≤ total r.sites departures + total r.sites (discord r a b) := by
    have pr : total (ports r.sites target) (fun p => arrivals r a p - arrivals r b p) ≤
        total r.sites (fun v => departures v + discord r a b v) := by
      unfold arrivals
      apply gather
      intro v
      rw [total_ports]
      exact local_bound r a b target v
    rw [total_ports] at pr
    exact Nat.le_trans pr (row_le_add r.sites (fun v => Nat.le_refl _))
  have stock : total r.sites departures ≤ total r.sites (fun v => b.held v - a.held v) + total r.sites inside := by
    apply row_le_add
    intro v
    unfold departures inside
    have l := ha v
    have rr := hb v
    omega
  omega

/-- Without knowledge of the first execution's remaining inventory, the
original one-sided held bound still follows. -/
theorem exit_excess (r : Room V E) (supply : V → Nat) (a b : Trial V)
    (ha : Balanced r supply a) (hb : Balanced r supply b) (target : E) :
    arrivals r a (.inr target) - arrivals r b (.inr target) ≤
      total r.sites b.held + total r.sites (discord r a b) := by
  have ex := exit_excess_hold_diff r supply a b ha hb target
  have bound : total r.sites (fun v => b.held v - a.held v) ≤
      total r.sites b.held := by
    have t := row_le_add r.sites (f := fun v => b.held v - a.held v)
        (g := b.held) (h := fun _ => 0) (fun v => by simp)
    simpa [total_zero] using t
  omega

/-- Settled observations with the same held inventory cannot spend inventory
as a discrepancy budget: every exit discrepancy requires color exchange. -/
theorem equal_stock_discord (r : Room V E) (supply : V → Nat) (a b : Trial V)
    (ha : Balanced r supply a) (hb : Balanced r supply b) (target : E)
    (held : a.held = b.held) (n : Nat)
    (readA : arrivals r a (.inr target) = n)
    (readB : arrivals r b (.inr target) = 0) :
    n ≤ total r.sites (discord r a b) := by
  have ex := exit_excess_hold_diff r supply a b ha hb target
  rw [readA, readB, Nat.sub_zero] at ex
  simpa [held, total_zero] using ex

/-- Repeated order-sensitive shared-switch experiments require a linearly
increasing discordance budget, even if a helper is left pending at observations.
This is a necessary bound, not a sufficiency or one-sorter impossibility. -/
theorem repeated_discord (r : Room V E) (supply : V → Nat) (a b : Trial V)
    (ha : Balanced r supply a) (hb : Balanced r supply b) (target : E)
    (n H : Nat) (readA : arrivals r a (.inr target) = n)
    (readB : arrivals r b (.inr target) = 0) (held : total r.sites b.held ≤ H) :
    n-H ≤ total r.sites (discord r a b) := by
  have ex := exit_excess r supply a b ha hb target
  rw [readA,readB,Nat.sub_zero] at ex
  omega

omit [DecidableEq V] in
/-- The additional budget is precisely opposite-direction material traffic,
not merely the total number of sorter visits. -/
theorem splitDiscord_eq_cross (a b : Trial V) (v : V) :
    splitDiscord a b v =
      min (a.control v - b.control v) (b.helper v - a.helper v) +
      min (a.helper v - b.helper v) (b.control v - a.control v) := by
  simp only [splitDiscord, dep, Nat.min_def]
  split <;> split <;> omega

private theorem total_count (sites : List V) (s : V) (q : Nat) :
    total sites (fun v => if v = s then q else 0) = sites.count s * q := by
  induction sites with
  | nil => simp [total]
  | cons v vs ih =>
    simp only [total, List.map_cons, List.sum_cons] at ih ⊢
    rw [ih, List.count_cons]
    by_cases eq : v = s
    · subst v
      simp [Nat.add_mul, Nat.add_comm]
    · simp [eq, beq_iff_eq]

private theorem total_single (sites : List V) (s : V) (q : Nat)
    (unique : sites.Nodup) (contains : s ∈ sites) :
    total sites (fun v => if v = s then q else 0) = q := by
  rw [total_count]
  have hi : sites.count s ≤ 1 := List.nodup_iff_count.mp unique s
  have lo : 0 < sites.count s := List.count_pos_iff.mpr contains
  have count : sites.count s = 1 := by omega
  simp [count]

/-- If only one site can discriminate, all order-sensitive output excess
beyond retained stock is paid by opposing traffic at that very site. -/
theorem single_sorter_cross (r : Room V E) (s : V) (sC sH : V ⊕ E)
    (only : ∀ v, v ≠ s → ∃ wire, r.rule v = .neutral wire)
    (sort : r.rule s = .sorter sC sH)
    (a b : Trial V) (supply : V → Nat)
    (ha : Balanced r supply a) (hb : Balanced r supply b) (target : E)
    (n H : Nat) (readA : arrivals r a (.inr target) = n)
    (readB : arrivals r b (.inr target) = 0) (held : total r.sites b.held ≤ H) :
    n-H ≤ min (a.control s - b.control s) (b.helper s - a.helper s) +
      min (a.helper s - b.helper s) (b.control s - a.control s) := by
  have bound := repeated_discord r supply a b ha hb target n H readA readB held
  have row : discord r a b = fun v => if v = s then splitDiscord a b s else 0 := by
    funext v
    by_cases eq : v = s
    · subst v
      simp [discord, sort]
    · obtain ⟨wire,neut⟩ := only v eq
      simp [discord,neut,eq]
  rw [row, total_single r.sites s (splitDiscord a b s) r.unique (r.complete s), splitDiscord_eq_cross] at bound
  exact bound

omit [DecidableEq V] in
/-- Each side of an opposing material traffic discrepancy needs actual
visits from that execution. -/
theorem splitDiscord_le_both (a b : Trial V) (v : V) :
    splitDiscord a b v ≤ dep a v ∧ splitDiscord a b v ≤ dep b v := by
  rw [splitDiscord_eq_cross]
  simp only [dep, Nat.min_def]
  split <;> split <;> omega

/-- A single sorter must see at least n-H visits in each experiment;
for equal settled inventories use H=0 via equal_stock_discord. -/
theorem singleton_visit_budget (r : Room V E) (s : V) (sC sH : V ⊕ E)
    (only : ∀ v, v ≠ s → ∃ wire, r.rule v = .neutral wire)
    (sort : r.rule s = .sorter sC sH)
    (a b : Trial V) (supply : V → Nat)
    (ha : Balanced r supply a) (hb : Balanced r supply b) (target : E)
    (n H : Nat) (readA : arrivals r a (.inr target) = n)
    (readB : arrivals r b (.inr target) = 0) (held : total r.sites b.held ≤ H) :
    n-H ≤ dep a s ∧ n-H ≤ dep b s := by
  have c := single_sorter_cross r s sC sH only sort a b supply ha hb target n H readA readB held
  rw [← splitDiscord_eq_cross] at c
  exact ⟨Nat.le_trans c (splitDiscord_le_both a b s).1,
    Nat.le_trans c (splitDiscord_le_both a b s).2⟩

#print axioms splitDiscord_eq_cross
#print axioms single_sorter_cross
#print axioms singleton_visit_budget
#print axioms local_bound
#print axioms exit_excess_hold_diff
#print axioms exit_excess
#print axioms equal_stock_discord
#print axioms repeated_discord
end MarbleRoom.ColorTraffic
