import Lanes

/-!
# How much of the approach must survive?

A fixed divider compares a transverse coordinate with a threshold.
Use an integer coordinate in any chosen unit. The actual landing may
vary at *every* passage. Even an adversarial sequence of landings is
harmless while the two streams remain on the prescribed sides of the
threshold. The bounds concern the coordinate that determines routing.
A real shelf must still be shown to obey that rule at the delivered
speeds, with the actual ball radius, clearances and contact dynamics.
-/

open FixedNeighbor FixedNeighbor.SignedReplay
namespace Lanes.Bands

/-- A different edge on each of the two arms is allowed. -/
abbrev Edge := Bool → Int
abbrev Landing := Bool → Lane → Int

def shelf (edge : Edge) (z : Landing) : Layout Int :=
  ⟨z, fun b x => decide (x < edge b)⟩

/-- The extremes could come from different passages. -/
structure Limits where
  nearMax : Bool → Int
  farMin : Bool → Int

def Inside (d : Limits) (z : Landing) : Prop :=
  ∀ b, z b .near ≤ d.nearMax b ∧ d.farMin b ≤ z b .far

/-- A single passive threshold works for every allowed landing exactly
    when the near and far ranges are strictly ordered on each side. -/
theorem gap (d : Limits) :
    (∃ edge, ∀ z, Inside d z → Sorts (shelf edge z)) ↔
      ∀ b, d.nearMax b < d.farMin b := by
  constructor
  · rintro ⟨edge,h⟩ b
    let worst : Landing := fun side lane => match lane with
      | .near => d.nearMax side
      | .far => d.farMin side
    have extreme := h worst (fun _ => ⟨Int.le_refl _,Int.le_refl _⟩) b
    simp [shelf, worst] at extreme
    exact Int.lt_of_lt_of_le extreme.1 extreme.2
  · intro h
    refine ⟨d.farMin, fun z hz b => ?_⟩
    have bound := hz b
    have strict := h b
    simp only [shelf, decide_eq_true_eq, decide_eq_false_iff_not]
    exact ⟨Int.lt_of_le_of_lt bound.1 strict, Int.not_lt.mpr bound.2⟩

variable {C T : Type} [DecidableEq C]

/-- Only the landing may vary. The rocker and connections stay fixed.
    In particular the separator cannot look up the input port. -/
def trace (edge : Edge) (land : Nat → Landing) (wire : Wire C T) :
    Nat → Point C T Int → Store C → Option (Point C T Int × Store C)
  | 0, p, s => some (p,s)
  | k+1, p, s => (move (shelf edge (land 0)) wire p s).bind fun next =>
      trace edge (fun i => land (i+1)) wire k next.1 next.2

def classify (edge : Edge) : Point C T Int → Point C T Lane
  | .port p => .port p
  | .outlet c i e => .outlet c i e
  | .divider c i b x => .divider c i b (if x < edge b then .near else .far)

private def readback (edge : Edge) (p : Point C T Int × Store C) :=
  (classify edge p.1, p.2)

private theorem commutes (edge : Edge) (z : Landing) (ok : Sorts (shelf edge z))
    (wire : Wire C T) (p : Point C T Int) (s : Store C) :
    (move (shelf edge z) wire p s).map (readback edge) =
      move parallel wire (classify edge p) s := by
  cases p with
  | outlet => rfl
  | divider c i b x =>
    by_cases h : x < edge b <;> simp [classify, move, readback, channel, parallel, shelf, h]
  | port p =>
    cases p with
    | terminal => rfl
    | inlet c port =>
      have same (b : Bool) (lane : Lane) :
          (if z b lane < edge b then Lane.near else Lane.far) = lane := by
        have sorted := ok b
        simp [shelf] at sorted
        cases lane <;> simp [sorted.1, sorted.2]
      simp [move, classify, readback, shelf, same, parallel]

/-- Every prefix agrees, including prefixes ending at a divider.
    The projection forgets the exact coordinate, never the side. -/
theorem project (edge : Edge) (land : Nat → Landing)
    (ok : ∀ i, Sorts (shelf edge (land i))) (wire : Wire C T)
    (k : Nat) (p : Point C T Int) (s : Store C) :
    (trace edge land wire k p s).map (readback edge) =
      travel parallel wire k (classify edge p) s := by
  induction k generalizing land p s with
  | zero => rfl
  | succ k ih =>
    rw [trace, travel, ← commutes edge (land 0) (ok 0)]
    cases move (shelf edge (land 0)) wire p s with
    | none => rfl
    | some y => exact ih (fun i => land (i+1)) (fun i => ok (i+1)) y.1 y.2

theorem port_iff (edge : Edge) (land : Nat → Landing)
    (ok : ∀ i, Sorts (shelf edge (land i))) (wire : Wire C T)
    (k : Nat) (p q : Pos C T) (s t : Store C) :
    trace edge land wire k (.port p) s = some (.port q,t) ↔
      travel parallel wire k (.port p) s = some (.port q,t) := by
  have h := project edge land ok wire k (.port p) s
  rw [classify] at h
  rw [← h]
  cases trace edge land wire k (.port p) s with
  | none => simp
  | some y =>
    obtain ⟨a,u⟩ := y
    cases a <;> simp [readback, classify]

open Seven

/-- The *same* edge works for every source program, tape and sequence
    of admissible landing perturbations. The statement includes raw halt,
    decoded answer and arbitrarily long traces on nonhalting inputs. -/
theorem universal (d : Limits) (ordered : ∀ b, d.nearMax b < d.farMin b) :
    ∃ edge, ∀ (land : Nat → Landing), (∀ i, Inside d (land i)) →
    ∀ {n : Nat} (M : Cocke.Machine n) {t : Cocke.Ordinary.Config n} {r : Nat},
    Cocke.Ordinary.Bounded t r →
    let a := loadMachine M t r
    let run := fun k => trace edge land lineWire k (.port (.inlet 0 13)) (lineStore a.config.tape)
    (stops M t ↔ ∃ k s, run k = some (.port (.terminal .halt),s)) ∧
    (∀ f, result M t f ↔ ∃ k s, run k = some (.port (.terminal .halt),s) ∧
      Decodes (lineRead s) (report f)) ∧
    (¬ stops M t ↔ ∀ k, ∃ z s, run k = some (z,s)) := by
  obtain ⟨edge,h⟩ := (gap d).mpr ordered
  refine ⟨edge, ?_⟩
  intro land inside n M t r bounded
  have ok := fun i => h _ (inside i)
  obtain ⟨halt,answer,live⟩ := Lanes.universal M parallel_sorts bounded
  dsimp only
  rw [live,halt]
  refine ⟨?_, fun f => ?_, ?_⟩
  · simp only [Line, port_iff edge land ok]
    exact ⟨fun ⟨_,k,s,run,_⟩ => ⟨k,s,run⟩, fun ⟨k,s,run⟩ => ⟨_,k,s,run,rfl⟩⟩
  · rw [answer]
    simp only [Line, port_iff edge land ok]
    constructor
    · rintro ⟨_,⟨k,s,run,rfl⟩,out⟩
      exact ⟨k,s,run,out⟩
    · rintro ⟨k,s,run,out⟩
      exact ⟨_,⟨k,s,run,rfl⟩,out⟩
  · apply forall_congr'
    intro k
    have proj := project edge land ok lineWire k (.port (.inlet 0 13))
      (lineStore (loadMachine M t r).config.tape)
    rw [classify] at proj
    rw [← proj]
    cases trace edge land lineWire k (.port (.inlet 0 13))
      (lineStore (loadMachine M t r).config.tape) with
    | none => constructor <;> rintro ⟨_,_,h⟩ <;> cases h
    | some y =>
      obtain ⟨p,s⟩ := y
      exact ⟨fun _ => ⟨p,s,rfl⟩, fun _ => ⟨classify edge p,s,rfl⟩⟩

#print axioms gap
#print axioms project
#print axioms port_iff
#print axioms universal
end Lanes.Bands
