/-!
# What a single spout cannot do

Give each part a list of destinations, indexed by *departures*. An ordinary
alternator uses its two arms in turn. A barrel can wait for any condition,
release several marbles at a time, even choose which kind to release first.
If there is only one spout, its list is constant.

Compare two finite experiments on the same wiring, with the same starting
tilts and the same number of marbles supplied at each site. One experiment
can get ahead at an exit only by as many marbles as the other still holds.
The proof needs neither a clock nor a hypothesis about eventual settling.
-/
namespace SingleSpout

variable {V E : Type}

/-- Finite totals keep the argument in the natural numbers.
    Natural subtraction below measures *positive* excess. -/
def total (sites : List V) (f : V → Nat) : Nat := (sites.map f).sum

private theorem add (sites : List V) (f g : V → Nat) :
    total sites (fun v => f v + g v) = total sites f + total sites g := by
  induction sites with
  | nil => rfl
  | cons v vs ih =>
    simp only [total,List.map_cons,List.sum_cons] at *
    omega

private theorem zero (sites : List V) : total sites (fun _ => 0) = 0 := by
  induction sites <;> simp_all [total]

private theorem mono (sites : List V) {f g : V → Nat}
    (h : ∀ v, f v ≤ g v) : total sites f ≤ total sites g := by
  induction sites with
  | nil => exact Nat.le_refl _
  | cons v vs ih => exact Nat.add_le_add (h v) ih

private theorem merge (sites : List V) (f g : V → Nat) :
    total sites f - total sites g ≤ total sites (fun v => f v - g v) := by
  apply Nat.sub_le_iff_le_add.mpr
  rw [← add]
  exact mono sites fun v => by omega

private theorem transpose (sites : List V) (f : V → V → Nat) :
    total sites (fun v => total sites (f v)) =
      total sites (fun w => total sites (fun v => f v w)) := by
  suffices ∀ xs : List V, total xs (fun v => total sites (f v)) =
      total sites (fun w => total xs (fun v => f v w)) from this sites
  intro xs
  induction xs with
  | nil => exact (zero sites).symm
  | cons v vs ih =>
    change total sites (f v) + total vs _ = total sites (fun w =>
      f v w + total vs (fun u => f u w))
    rw [ih,add]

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

variable [DecidableEq V] [DecidableEq E]

def sent (wire : Nat → V ⊕ E) (p : V ⊕ E) : Nat → Nat
  | 0 => 0
  | n+1 => sent wire p n + if wire n = p then 1 else 0

def arrived (r : Room V E) (a : Trial V) (p : V ⊕ E) :=
  total r.sites (fun v => sent (r.wire v) p (a.departed v))

/-- Supply includes the initial contents of each site and every external
    arrival so far. The order of those arrivals may differ. -/
def Balanced (r : Room V E) (supply : V → Nat) (a : Trial V) :=
  ∀ v, a.departed v + a.held v = supply v + arrived r a (.inl v)

private theorem increasing (wire : Nat → V ⊕ E) (p : V ⊕ E) {m n : Nat}
    (h : m ≤ n) : sent wire p m ≤ sent wire p n := by
  induction h with
  | refl => exact Nat.le_refl _
  | step _ ih => rw [sent]; exact Nat.le_trans ih (Nat.le_add_right _ _)

private theorem single (x : V ⊕ E) (target : E) (vs : List V) (distinct : vs.Nodup) :
    (if x = .inr target then 1 else 0) +
      total vs (fun v => if x = .inl v then 1 else 0) ≤ 1 := by
  cases x with
  | inr y =>
    simp only [reduceCtorEq,if_false,zero]
    split <;> decide
  | inl v =>
    suffices total vs (fun u => if v = u then 1 else 0) =
        if v ∈ vs then 1 else 0 by
      simp only [reduceCtorEq,if_false,Sum.inl.injEq,this]
      split <;> decide
    induction vs with
    | nil => simp [total]
    | cons a vs ih =>
      obtain ⟨ha,d⟩ := List.nodup_cons.mp distinct
      change (if v = a then 1 else 0) + total vs _ = _
      rw [ih d]
      by_cases h : v = a
      · subst v; simp [ha]
      · simp [h]

/-- The common prefix cancels. Each further departure can contribute at
    most once among all internal destinations and the selected exit. -/
theorem prefix_bound (wire : Nat → V ⊕ E) (target : E) (vs : List V) (distinct : vs.Nodup)
    (a b : Nat) :
    (sent wire (.inr target) a - sent wire (.inr target) b) +
      total vs (fun v => sent wire (.inl v) a - sent wire (.inl v) b) ≤ a - b := by
  induction a with
  | zero => simp only [sent,Nat.zero_sub,zero]; decide
  | succ a ih =>
    by_cases h : a+1 ≤ b
    · have eq (p) := Nat.sub_eq_zero_of_le (increasing wire p h)
      simp only [eq, zero, Nat.zero_add,Nat.zero_le]
    · have more := single (wire a) target vs distinct
      have grow : total vs (fun v => sent wire (.inl v) (a+1) - sent wire (.inl v) b)
          ≤ total vs (fun v => sent wire (.inl v) a - sent wire (.inl v) b) +
            total vs (fun v => if wire a = .inl v then 1 else 0) := by
        rw [← add]
        exact mono vs fun v => by rw [sent]; omega
      rw [sent]
      omega

/-- No exit can have received more excess marbles than the second run
    has left inside the room. This holds even for partial executions. -/
theorem excess {r : Room V E} {supply : V → Nat} {a b : Trial V}
    (ha : Balanced r supply a) (hb : Balanced r supply b) (target : E) :
    arrived r a (.inr target) - arrived r b (.inr target) ≤ total r.sites b.held := by
  let extra (v : V) (p : V ⊕ E) :=
    sent (r.wire v) p (a.departed v) - sent (r.wire v) p (b.departed v)
  have incoming (p : V ⊕ E) :
      arrived r a p - arrived r b p ≤ total r.sites (fun v => extra v p) :=
    merge r.sites _ _
  have rows : total r.sites (fun v => extra v (.inr target)) +
      total r.sites (fun w => total r.sites (fun v => extra v (.inl w))) ≤
      total r.sites (fun v => a.departed v - b.departed v) := by
    rw [← transpose r.sites (fun v w => extra v (.inl w)), ← add]
    exact mono r.sites fun v =>
      prefix_bound (r.wire v) target r.sites r.unique (a.departed v) (b.departed v)
  have stock : total r.sites (fun v => a.departed v - b.departed v) ≤
      total r.sites (fun w => total r.sites (fun v => extra v (.inl w))) +
      total r.sites b.held := by
    rw [← add]
    apply mono
    intro w
    have x := incoming (.inl w)
    have y := ha w
    have z := hb w
    omega
  have targetBound := incoming (.inr target)
  omega

/-- Test a shared toggle starting on zero. Each experiment injects n
    copies of S and n of T, beginning with the same internal inventory.
    In (ST)^n, S always exits at zero. In (TS)^n it always exits at one.
    T has a separate exit. At most H marbles may remain in the room.
    Only the counts at zero are needed for a contradiction. -/
def Passes (r : Room V E) (seed : V → Nat) (s t : V) (branch : E) (H : Nat) :=
  ∀ n : Nat,
    let supply := fun v => seed v + (if v = s then n else 0) + (if v = t then n else 0)
    ∃ a b : Trial V, Balanced r supply a ∧ Balanced r supply b ∧
      arrived r a (.inr branch) = n ∧ arrived r b (.inr branch) = 0 ∧
      total r.sites b.held ≤ H

theorem no_shared (r : Room V E) (seed : V → Nat) (s t : V) (branch : E) (H : Nat) :
    ¬ Passes r seed s t branch H := by
  intro tests
  obtain ⟨_,_,ha,hb,all,none,held⟩ := tests (H+1)
  have bound := excess ha hb branch
  rw [all,none,Nat.sub_zero] at bound
  exact Nat.not_succ_le_self _ (Nat.le_trans bound held)

#print axioms prefix_bound
#print axioms excess
#print axioms no_shared
end SingleSpout
