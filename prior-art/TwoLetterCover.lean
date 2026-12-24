import ResetTable

/-! Every directed graph, including loops, has a one-site
constant-reset encoding. The two real interruptions in an uncovered edge
are necessary and sufficient. No assumption about observability of Qᵤ. -/
namespace PriorArt.TwoLetterCover
open ResetTable OperationalQuotient IOLanguage BoundaryInsulation SelectiveResidual

variable {V : Type}
abbrev Port (V : Type) := V ⊕ V
variable (edge : V → V → Bool)

def row : Port V → Option V → Loc (Port V) × Option V
  | .inl u, none => (.inl (.inl u),some u)
  | .inr v, some u =>
    if edge u v then (.inl (.inl v),some u) else (.inr (),none)
  | _, _ => (.inr (),none)

theorem complete_reset (p : Port V) (s : Option V) :
    complete (row edge) p s = (.inr (),none) := by
  cases p <;> cases s <;> simp [complete,row]
  rename_i v u
  cases e : edge u v <;> simp

def tab : Table (Port V) := ⟨Option V,none,row edge,complete_reset edge⟩

def Cover (W : Port V → Bool) : Prop :=
  ∀ u v, edge u v = true → W (.inl u) = true ∨ W (.inl v) = true

def witness (u v : V) : List (Letter (Port V)) :=
  [(.inl (.inl u),.inl (.inl u)),(.inl (.inr v),.inl (.inl v))]

theorem missed (W : Port V → Bool) (u v : V) (e : edge u v = true)
    (hu : W (.inl u) = false) (hv : W (.inl v) = false) :
    Legal (Ordinary (tab edge) W) none (witness u v) ∧
    ¬ Legal (Strict (tab edge)) none (witness u v) := by
  constructor
  · refine ⟨some u,.stop _ _ _ _ rfl hu,some u,.stop _ _ _ _ ?_ hv,trivial⟩
    simp [step,tab,row,e]
  · rw [strict_words]
    intro all
    have h := all (.inl (.inr v),.inl (.inl v)) (by simp [witness])
    simp [Allowed] at h

theorem ordinary_letter {C : Type} {g : Table C} {W : C → Bool}
    {s t : g.State} {a : Letter C} (st : Ordinary g W s a t) :
    Strict g s a t ∨ ∃ i j, a = (.inl i,.inl j) ∧ g.row i s = (.inl j,t) := by
  cases st with
  | strict hs => exact .inl hs
  | stop i j s t eq op => exact .inr ⟨i,j,rfl,eq⟩

theorem zero_or_one (W : Port V → Bool) (w : List (Letter (Port V))) (hl : w.length ≤ 1)
    (h : Legal (Ordinary (tab edge) W) none w) :
    Legal (Strict (tab edge)) none w := by
  cases w with
  | nil => trivial
  | cons a tail =>
    have len : tail = [] := by simpa using hl
    subst tail
    obtain ⟨t,st,_⟩ := h
    rcases ordinary_letter st with hs | ⟨i,j,rfl,eq⟩
    · exact ⟨_,hs,trivial⟩
    · cases i <;> simp [tab,row] at eq
      rw [← eq.1]
      exact ⟨_,.idle _ _,trivial⟩

theorem native_cover (W : Port V → Bool) :
    Safe (tab edge) W none ↔ Cover edge W := by
  constructor
  · intro ok u v e
    cases hu : W (.inl u) with
    | true => exact .inl rfl
    | false =>
      cases hv : W (.inl v) with
      | true => exact .inr rfl
      | false =>
        obtain ⟨hw,bad⟩ := missed edge W u v e hu hv
        exact (bad ((ok _).mp hw)).elim
  · intro cover
    let inv : Option V → Prop := fun s => ∀ u, s = some u → W (.inl u) = false
    have base : inv none := by simp [inv]
    refine safe_of_invariant (tab edge) W inv base ?_ none base
    intro s i j t hs eq op
    change row edge i s = (.inl j,t) at eq
    change Option V at s t
    cases i <;> cases s <;> simp [row] at eq
    · obtain ⟨rfl,rfl⟩ := eq
      exact ⟨rfl,by simpa [inv] using op⟩
    · rename_i v u
      split at eq
      next e =>
        simp at eq
        rw [← eq.1] at op
        have h := cover u v e
        simp [hs u rfl,op] at h
      next => cases eq

theorem quotient_iff_cover [DecidableEq V] (W : Port V → Bool) (r : Port V → Option V) :
    (∀ h, wrappedQuotient (circuit (tab edge)) entry W r (fun _ => none) h ↔
      ∃ calls, Decorated h calls ∧
        accepts (DirectedWiring.hidden (circuit (tab edge)) entry)
          (fun _ => none) calls) ↔ Cover edge W :=
  (safe_quotient_iff (tab edge) W r none).trans (native_cover edge W)

#print axioms quotient_iff_cover
#print axioms zero_or_one
end PriorArt.TwoLetterCover
