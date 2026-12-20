import Direct

/-!
# Switch footprint of the direct compiler

There is one data site and a row of two ten-site flags per state at
each integer address. We number these sites independently of the
program. The invariant concerns every primitive step, including steps
inside a flag transaction. It does not require the store to be ready.
-/
open FixedNeighbor FixedNeighbor.SignedReplay
namespace Direct
variable {m n : Nat}

/-- A live inlet selects the data switch at port zero, or one of the
    first ten switches of a flag bank. A terminal selects no switch. -/
def Live : Site m → Prop
  | .terminal _ => True
  | .inlet (_, none) p => p = 0
  | .inlet (_, some _) p => p < 20

private theorem probe_live (x : Int) (k : Nat) (j : Bool) :
    Live (m := m) (if h : k < m then .inlet (x, some ⟨k,h⟩) (askPort j)
      else .terminal none) := by
  split
  · change askPort j < 20
    cases j <;> decide
  · trivial

private theorem destination_live (x : Int) (q : Fin n) (a : Option (Cocke.Action n)) :
    Live (destination x q a) := by
  cases a
  · trivial
  · change setPort < 20
    decide

private theorem route_live (M : Cocke.Machine n) (x : Int) (i : Fin (2*n)) (j : Bool) :
    Live (route M x i j) := by
  unfold route
  dsimp only
  split
  · exact destination_live _ _ _
  · split
    · exact destination_live _ _ _
    · change setPort < 20
      decide

/-- Inspect the 30 outlets of the actual marker, including ones that may
    be unreachable on canonical transactions. -/
private theorem outlets : ∀ i : Fin 10, ∀ b : Fin 3,
    let p := FixedNeighbor.destination flagGraph i.val b.val
    p < 20 ∨ (3332 ≤ p ∧ p ≤ 3336) := by decide +kernel

/-- Closure under a single fixed wire. No values of the store are assumed. -/
theorem wire_live (M : Cocke.Machine n) (c : Cell (2*n)) (p b : Nat)
    (live : Live (.inlet c p)) (hb : b < 3) :
    Live (board M c (p / 2) b) := by
  obtain ⟨x,tag⟩ := c
  cases tag with
  | none =>
    change p = 0 at live
    subst p
    have casesB : b = 0 ∨ b = 1 ∨ b = 2 := by omega
    rcases casesB with rfl | rfl | rfl
    · exact probe_live x 0 false
    · exact probe_live x 0 true
    · trivial
  | some i =>
    change p < 20 at live
    have small : p / 2 < 10 := by omega
    have bound := outlets ⟨p/2,small⟩ ⟨b,hb⟩
    dsimp only at bound
    rw [board, circuit, compile, resolve]
    generalize FixedNeighbor.destination flagGraph (p / 2) b = d at bound ⊢
    split
    · change d < 20
      omega
    · have casesD : d = 3332 ∨ d = 3333 ∨ d = 3334 ∨ d = 3335 ∨ d = 3336 := by omega
      rcases casesD with rfl | rfl | rfl | rfl | rfl
      · rfl
      · exact probe_live x (i.val + 1) false
      · exact probe_live x (i.val + 1) true
      · exact route_live M x i false
      · exact route_live M x i true

theorem live_step {M : Cocke.Machine n} {p q : Site (2*n)} {s t : Store (Cell (2*n))}
    (live : Live p) (h : step (board M) p s = some (q,t)) : Live q := by
  cases p with
  | terminal => cases h
  | inlet c port =>
    rw [step] at h
    cases h
    apply wire_live M c port _ live
    unfold outlet
    split
    · decide
    · split <;> decide

theorem live_steps {M : Cocke.Machine n} {p q : Site (2*n)} {s t : Store (Cell (2*n))}
    {k : Nat} (path : Steps (board M) k p s q t) (live : Live p) : Live q := by
  induction path with
  | nil => exact live
  | more act _ ih => exact ih (live_step live act)

/-- Slot zero holds the data switch. Each subsequent block of ten
    contains the switches of a single flag. The two possible inlets of
    a switch refer to the same site. -/
def siteAt (n : Nat) (j : Fin (20*n+1)) : Option (Fin (2*n)) × Nat :=
  if h : j.val = 0 then (none, 0)
  else (some ⟨(j.val - 1) / 10, by omega⟩, (j.val - 1) % 10)

/-- Every numbered position is the data site or a non-padding flag site. -/
theorem siteAt_valid (j : Fin (20*n+1)) :
    match siteAt n j with
    | (none, i) => i = 0
    | (some _, i) => i < 10 := by
  by_cases e : j.val = 0
  · rw [siteAt, dif_pos e]
  · rw [siteAt, dif_neg e]
    exact Nat.mod_lt _ (by decide : 0 < 10)

/-- The numbering never enumerates the same switch twice. -/
theorem siteAt_inj {i j : Fin (20*n+1)} (h : siteAt n i = siteAt n j) : i = j := by
  apply Fin.ext
  unfold siteAt at h
  split at h <;> split at h
  · omega
  · cases h
  · cases h
  · obtain ⟨flagEq, localEq⟩ := Prod.mk.inj h
    have same := congrArg Fin.val (Option.some.inj flagEq)
    dsimp only at same
    omega

/-- Every primitive inlet reached at square x from a source inlet uses
    a switch in the numbered footprint at x. The bound holds even for
    arbitrary initial flags. No padding site is addressed. -/
theorem footprint {M : Cocke.Machine n} {c : Cocke.Ordinary.Config n}
    {s t : Store (Cell (2*n))} {k p : Nat} {x : Int} {tag : Option (Fin (2*n))}
    (path : Steps (board M) k (inlet c) s (.inlet (x, tag) p) t) :
    Live (.inlet (x, tag) p) ∧
      ∃ j : Fin (20*n+1), siteAt n j = (tag, p / 2) := by
  have live := live_steps path (by change setPort < 20; decide)
  refine ⟨live, ?_⟩
  cases tag with
  | none =>
    change p = 0 at live
    subst p
    exact ⟨⟨0, by omega⟩, rfl⟩
  | some i =>
    change p < 20 at live
    refine ⟨⟨10*i.val + p/2 + 1, by omega⟩, ?_⟩
    rw [siteAt, dif_neg (by dsimp; omega)]
    apply Prod.ext
    · apply congrArg some
      apply Fin.ext
      dsimp only
      omega
    · dsimp only
      omega

#print axioms wire_live
#print axioms live_steps
#print axioms siteAt_valid
#print axioms siteAt_inj
#print axioms footprint
end Direct
