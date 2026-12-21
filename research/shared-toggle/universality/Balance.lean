/-!
# What a single spout cannot do

Each part has a fixed destination sequence indexed by *departures*. A lever
alternates. A barrel with one spout can wait, release a whole group, or
even choose which marble goes first. Its destination sequence is constant.

Compare two snapshots with the same supply at each site. Take the positive
part of each difference before summing. Write X for the excess at one exit,
I for the sum of internal arrival excesses, D for the sum of departure
excesses and H for the inventory in the second snapshot.

* Routing gives X + I ≤ D. At each site cancel the common prefix of
  the two departure sequences. Merging streams can only reduce the excess.
* Conservation gives D ≤ H + I. At each site an extra departure must
  come from an extra arrival or from a marble the second trial still holds.

Thus X ≤ H, even when marbles are in flight. No settling assumption is needed.
-/

namespace SingleSpout

variable {V E : Type}

/-- The first argument of the lever is the side it will send the next
    marble to, opposite the current resting position. -/
def lever (first second : V ⊕ E) (k : Nat) := if k % 2 = 0 then first else second

def spout (outlet : V ⊕ E) (_ : Nat) := outlet

structure Room (V E : Type) where
  sites : List V
  unique : sites.Nodup
  complete : ∀ v, v ∈ sites
  wire : V → Nat → V ⊕ E

/-- Count marbles at the observation time. A marble in flight belongs to
    a piece of track, itself a one-spout site. -/
structure Trial (V : Type) where
  departed : V → Nat
  held : V → Nat

/-- Sum over a finite list. Subtraction in `Nat` takes the positive part. -/
def total (sites : List V) (f : V → Nat) : Nat := (sites.map f).sum

section Counts

variable [DecidableEq V] [DecidableEq E]

/-- Count deliveries to one destination in the first `n` departures. -/
def sent (wire : Nat → V ⊕ E) (p : V ⊕ E) : Nat → Nat
  | 0 => 0
  | n+1 => sent wire p n + if wire n = p then 1 else 0

def arrived (r : Room V E) (a : Trial V) (p : V ⊕ E) :=
  total r.sites (fun v => sent (r.wire v) p (a.departed v))

/-- Supply includes the initial contents of each site and every external
    arrival so far. The order of those arrivals may differ. -/
def Balanced (r : Room V E) (supply : V → Nat) (a : Trial V) :=
  ∀ v, a.departed v + a.held v = supply v + arrived r a (.inl v)

end Counts

/-! ## Counting destinations -/

private theorem total_cons (v : V) (vs : List V) (f : V → Nat) :
    total (v :: vs) f = f v + total vs f := rfl

private theorem total_zero (sites : List V) : total sites (fun _ => 0) = 0 := by
  induction sites <;> simp_all [total]

private theorem total_le_add (sites : List V) {f g h : V → Nat}
    (bound : ∀ v, f v ≤ g v + h v) :
    total sites f ≤ total sites g + total sites h := by
  induction sites with
  | nil => exact Nat.le_refl _
  | cons v vs ih =>
    simp only [total_cons]
    rw [Nat.add_add_add_comm]
    exact Nat.add_le_add (bound v) ih

/-- Count one chosen exit and all internal destinations, each exactly once. -/
private def ports (vs : List V) (target : E) := Sum.inr target :: vs.map Sum.inl

private theorem total_ports (vs : List V) (target : E) (f : V ⊕ E → Nat) :
    total (ports vs target) f =
      f (.inr target) + total vs (fun v => f (.inl v)) := by
  simp [ports, total, Function.comp_def]

private theorem ports_unique (vs : List V) (target : E) (d : vs.Nodup) :
    (ports vs target).Nodup := by
  simp [ports, List.Nodup, List.pairwise_map, List.pairwise_cons, ne_eq]
  exact d

private theorem single [DecidableEq V] (sites : List V) (unique : sites.Nodup) (x : V) :
    total sites (fun p => if x = p then 1 else 0) ≤ 1 := by
  suffices total sites (fun p => if x = p then 1 else 0) = sites.count x by
    rw [this]
    exact List.nodup_iff_count.mp unique x
  clear unique
  induction sites with
  | nil => rfl
  | cons v vs ih =>
    rw [total_cons, ih, List.count_cons, Nat.add_comm]
    simp only [beq_iff_eq, eq_comm (a := x)]

variable [DecidableEq V] [DecidableEq E]

private theorem increasing (wire : Nat → V ⊕ E) (p : V ⊕ E) {m n : Nat}
    (h : m ≤ n) : sent wire p m ≤ sent wire p n := by
  induction h with
  | refl => exact Nat.le_refl _
  | step _ ih =>
    rw [sent]
    exact Nat.le_trans ih (Nat.le_add_right _ _)

/-- The common prefix cancels. Each further departure can contribute at
    most once among all internal destinations and the selected exit. -/
theorem prefix_bound (wire : Nat → V ⊕ E) (target : E) (vs : List V) (distinct : vs.Nodup)
    (a b : Nat) :
    (sent wire (.inr target) a - sent wire (.inr target) b) +
      total vs (fun v => sent wire (.inl v) a - sent wire (.inl v) b) ≤ a - b := by
  rw [← total_ports vs target (fun p => sent wire p a - sent wire p b)]
  rcases Nat.le_total a b with short | long
  · have none p := Nat.sub_eq_zero_of_le (increasing wire p short)
    simp [none, total_zero]
  · induction long with
    | refl => simp [total_zero]
    | @step n le ih =>
      rw [Nat.succ_sub le]
      have one := single _ (ports_unique vs target distinct) (wire n)
      apply Nat.le_trans _ (Nat.add_le_add ih one)
      apply total_le_add
      intro p
      exact Nat.le_of_eq (by rw [sent, Nat.sub_add_comm (increasing wire p le)])

/-! ## From one site to the entire room -/

/-- When two streams meet, opposite discrepancies can cancel. Thus the
    sum of the site bounds also bounds the excess after all merges.
    The induction uses only (a + c) − (b + d) ≤ (a − b) + (c − d). -/
private theorem gather {S P : Type} (sites : List S) (observed : List P)
    (x y : S → P → Nat) (budget : S → Nat)
    (per_site : ∀ v, total observed (fun p => x v p - y v p) ≤ budget v) :
    total observed (fun p =>
      total sites (fun v => x v p) - total sites (fun v => y v p)) ≤ total sites budget := by
  induction sites with
  | nil => exact Nat.le_of_eq (total_zero observed)
  | cons v vs ih =>
    rw [total_cons]
    apply Nat.le_trans _ (Nat.add_le_add (per_site v) ih)
    apply total_le_add
    intro p
    simp only [total_cons]
    omega

/-- No exit can have received more excess marbles than the second run
    has left inside the room. This holds even for partial executions. -/
theorem excess {r : Room V E} {supply : V → Nat} {a b : Trial V}
    (ha : Balanced r supply a) (hb : Balanced r supply b) (target : E) :
    arrived r a (.inr target) - arrived r b (.inr target) ≤ total r.sites b.held := by
  let outside := arrived r a (.inr target) - arrived r b (.inr target)
  let inside (v : V) := arrived r a (.inl v) - arrived r b (.inl v)
  let departures (v : V) := a.departed v - b.departed v
  have routes : outside + total r.sites inside ≤ total r.sites departures := by
    let row (t : Trial V) (v : V) (p : V ⊕ E) := sent (r.wire v) p (t.departed v)
    rw [← total_ports r.sites target (fun p => arrived r a p - arrived r b p)]
    apply gather r.sites _ (row a) (row b)
    intro v
    rw [total_ports]
    exact prefix_bound (r.wire v) target r.sites r.unique _ _
  have stock : total r.sites departures ≤ total r.sites b.held + total r.sites inside := by
    apply total_le_add
    intro v
    unfold departures inside
    have left := ha v
    have right := hb v
    omega
  exact Nat.le_of_add_le_add_right (Nat.le_trans routes stock)

/-- Test a shared toggle starting on zero. Each experiment injects n
    copies of S and n of T, beginning with the same internal inventory.
    In (ST)^n, S always exits at zero. In (TS)^n it always exits at one.
    T has a separate exit. At most H marbles may remain in the room.
    Any correct room must pass even this test of a single exit. -/
def Passes (r : Room V E) (seed : V → Nat) (s t : V) (branch : E) (H : Nat) :=
  ∀ n : Nat,
    let supply := fun v => seed v + (if v = s then n else 0) + (if v = t then n else 0)
    ∃ a b : Trial V, Balanced r supply a ∧ Balanced r supply b ∧
      arrived r a (.inr branch) = n ∧ arrived r b (.inr branch) = 0 ∧
      total r.sites b.held ≤ H

theorem no_shared (r : Room V E) (seed : V → Nat) (s t : V) (branch : E) (H : Nat) :
    ¬ Passes r seed s t branch H := by
  intro tests
  obtain ⟨_, _, ha, hb, all, none, held⟩ := tests (H + 1)
  have bound := excess ha hb branch
  rw [all, none, Nat.sub_zero] at bound
  exact Nat.not_succ_le_self _ (Nat.le_trans bound held)

#print axioms prefix_bound
#print axioms excess
#print axioms no_shared
end SingleSpout
