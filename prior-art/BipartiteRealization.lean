import LocalBinaryBridge

/-! The binary characterization is exact in both directions.
For a bipartite graph, a left self-return exposes one bit. An incident
selector reads it and returns directly to the right vertex's exit row.
Selectors are public inputs, but no wire ends at one. -/
namespace PriorArt.BipartiteRealization
open ShortCalls Network SelectiveResidual OperationalQuotient SelectiveOperational
variable {L R : Type}
abbrev Site (L R : Type) := Sum L R
inductive Port (L R : Type)
  | left (a : L)
  | right (b : R)
  | select (a : L) (b : R)
  deriving DecidableEq
open Port

def entry : Port L R → Site L R × Option R
  | left a => (.inl a,none)
  | right b => (.inr b,none)
  | select a b => (.inl a,some b)

def write : Site L R × Option R → Bool → Bool
  | (.inl _,none), b => !b
  | _, b => b

variable (E : L → R → Bool)
def wire : Site L R × Option R → Bool → Option (Site L R × Option R)
  | (.inl a,none), false => some (.inl a,none)
  | (.inl a,some b), true => if E a b then some (.inr b,none) else none
  | _, _ => none

def network : Binary (Site L R) (Option R) (Port L R) where
  entry := entry
  unique := by intro p q; cases p <;> cases q <;> simp [entry]
  write := write
  wire := wire E
  bound := by
    intro p x d h y he
    cases p <;> cases x <;> simp [entry,wire] at h
    · subst d
      have : y = true := he rfl
      subst y
      rfl
    · obtain ⟨_,rfl⟩ := h; rfl

variable [DecidableEq L] [DecidableEq R] (W : Port L R → Bool)

def Covers := ∀ a b, E a b = true → W (left a) = true ∨ W (right b) = true

theorem edges_open (h : (network E).calls.Safe W Binary.zero) :
    Covers E W := by
  intro a b edge
  cases cl : W (left a) with
  | true => exact .inl rfl
  | false =>
    let N := network E
    have reach : N.Attain W (.inl a) :=
      N.attain_seed W (p := left a) cl ⟨rfl,rfl⟩
    exact .inr (N.force_at W h (p := select a b) ⟨by simp,by
      simp [N,network,entry,wire,edge]⟩ reach)

theorem no_free (j : Site L R) : ¬ (network E).Free j := by
  rintro ⟨p,h⟩
  cases p <;> simp [Binary.finish,Binary.first,Binary.destination,Binary.src,
    Binary.zero,network,entry,wire,write,update] at h

omit [DecidableEq L] [DecidableEq R] in
theorem no_imp (i j : Site L R) : ¬ (network E).Imp i j := by
  rintro ⟨_,p,d,_,h,_,set⟩
  cases p <;> simp [network,entry,wire] at h
  obtain ⟨_,rfl⟩ := h; cases set

omit [DecidableEq L] [DecidableEq R] in
theorem stationary {i j : Site L R} (f : (network E).Flow i j) : i = j := by
  cases f with
  | refl => rfl
  | step _ edge => exact (no_imp E _ _ edge).elim

omit [DecidableEq L] [DecidableEq R] in
theorem crossing {p q : Port L R} {x : Bool} (h : (network E).Cross p q x) :
    ∃ a b, p = select a b ∧ q = right b ∧ x = true ∧ E a b = true := by
  rcases h with ⟨ne,eq⟩
  cases p <;> cases x <;> simp [network,entry,wire] at eq
  · exact (ne ((network E).unique eq)).elim
  · rename_i a b
    exact ⟨a,b,rfl,(network E).unique eq.2.symm,rfl,eq.1⟩

omit [DecidableEq L] [DecidableEq R] in
theorem seed_iff (p : Port L R) : (network E).Seed p ↔ ∃ a, p = left a := by
  cases p <;> simp [Binary.Seed,network,entry,wire,write]

theorem cover_safe (h : Covers E W) : (network E).calls.Safe W Binary.zero := by
  apply ((network E).safe_iff_cover W).mpr
  constructor
  · rintro q ⟨p,x|⟨x,f⟩⟩
    · obtain ⟨_,_,_,_,eq,_⟩ := crossing E x
      contradiction
    · obtain ⟨_,b,_,rfl,_⟩ := crossing E x
      rcases f with ⟨i,free,_⟩ | sd
      · exact (no_free E i free).elim
      · simp [seed_iff] at sd
  · rintro a q ⟨_,_,_,p,cross,sd,flow⟩
    obtain ⟨l,b,rfl,rfl,_,edge⟩ := crossing E cross
    obtain ⟨u,rfl⟩ := (seed_iff E a).mp sd
    have e : u = l := Sum.inl.inj (stationary E flow)
    subst u
    exact h l b edge

theorem quotient_realizes [Nonempty (Site L R)] (r : Port L R → Bool) :
    (∀ h, wrappedQuotient (network E).circuit (network E).entry W r Binary.zero h ↔
      Legal (strict (network E).circuit (network E).entry) Binary.zero h) ↔ Covers E W := by
  rw [(network E).quotient_iff_cover,← (network E).safe_iff_cover]
  exact ⟨edges_open E W,cover_safe E W⟩

#print axioms quotient_realizes
end PriorArt.BipartiteRealization
