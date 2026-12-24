import LabelCutNetwork

/-! Concrete family realizing the unbounded gap: one upstream colour
and k parallel, differently coloured target edges. The color type is
Option (Fin k); none is upstream and some i is target i. -/
namespace PriorArt.LabelCutGap
open LabelCutNative

inductive Vertex
  | s | u | t
  deriving DecidableEq

def degree (k : Nat) : Vertex → Nat
  | .s => 1
  | .u => k
  | .t => 0

def destination (k : Nat) (e : Edge (degree k)) : Vertex :=
  match e.1 with
  | .s => .u
  | .u | .t => .t

def color (k : Nat) (e : Edge (degree k)) : Option (Fin k) :=
  match e with
  | ⟨.s,_⟩ => none
  | ⟨.u,i⟩ => some i
  | ⟨.t,_⟩ => none

def control (k : Nat) (hk : 0<k) : Option (Fin k) → Option (Fin k)
  | none => some ⟨0,hk⟩
  | some _ => none

def graph (k : Nat) (hk : 0<k) : Graph Vertex (Option (Fin k)) :=
  { degree := degree k
    destination := destination k
    color := color k
    control := control k hk
    control_ne := by intro p; cases p <;> simp [control]
    source := .s
    target := .t
    source_ne := by decide
    target_zero := rfl }

def upstream (k : Nat) : Option (Fin k) → Prop := fun p => p=none
def downstream (k : Nat) : Option (Fin k) → Prop := fun p => p≠none

def firstEdge (k : Nat) : Edge (degree k) :=
  ⟨.s,⟨0,by change 0 < 1; decide⟩⟩

def targetEdge (k : Nat) (i : Fin k) : Edge (degree k) := ⟨.u,i⟩

theorem upstream_only_cut (k : Nat) (hk : 0<k) :
    Cut (graph k hk) (upstream k) := by
  intro h
  have invariant (v : Vertex) (hr : Reach (graph k hk) (upstream k) v) :
      v = .s := by
    induction hr with
    | root => rfl
    | edge e h hp ih =>
      rcases e with ⟨v,i⟩
      change v=.s at ih
      subst v
      exact False.elim (hp rfl)
  cases invariant .t h

theorem empty_not_cut (k : Nat) (hk : 0<k) :
    ¬ Cut (graph k hk) (fun _ => False) := by
  intro h
  have upstreamReach : Reach (graph k hk) (fun _ => False) .u :=
    Reach.edge (g := graph k hk) (W := fun _ => False) (firstEdge k) .root (fun h => h)
  have targetReach : Reach (graph k hk) (fun _ => False) .t :=
    Reach.edge (g := graph k hk) (W := fun _ => False) (targetEdge k ⟨0,hk⟩) upstreamReach (fun h => h)
  exact h targetReach

theorem uniform_requires_every_target (k : Nat) (hk : 0<k)
    (W : Option (Fin k) → Prop) (h : UniformSound (graph k hk) W) :
    ∀ i : Fin k, W (some i) := by
  intro i
  exact (uniform_iff_target_colors _ W).mp h (targetEdge k i) rfl

theorem downstream_uniform (k : Nat) (hk : 0<k) :
    UniformSound (graph k hk) (downstream k) := by
  apply (uniform_iff_target_colors _ _).mpr
  rintro ⟨v,i⟩ h
  cases v with
  | s => cases h
  | u => simp [downstream,graph,color]
  | t => exact Fin.elim0 i

/-- The exact predicate for uniform masks; the upstream colour need not
be protected, but each of the k distinct target colours must be. -/
theorem uniform_gap_family (k : Nat) (hk : 0<k) (W : Option (Fin k) → Prop) :
    UniformSound (graph k hk) W ↔ ∀ i : Fin k, W (some i) := by
  constructor
  · exact uniform_requires_every_target k hk W
  · intro h
    apply (uniform_iff_target_colors _ _).mpr
    rintro ⟨v,i⟩ hdest
    cases v with
    | s => cases hdest
    | u => exact h i
    | t => exact Fin.elim0 i

/-- A fixed-start mask may protect just none; an empty mask fails. -/
theorem fixed_gap_family (k : Nat) (hk : 0<k) :
    Sound (graph k hk) (upstream k) ∧ ¬ Sound (graph k hk) (fun _ => False) :=
  ⟨(sound_iff_cut _ _).mpr (upstream_only_cut k hk),
   fun h => empty_not_cut k hk ((sound_iff_cut _ _).mp h)⟩

/-- Enumerate all k+1 distinct labels once. -/
def labels (k : Nat) : List (Option (Fin k)) := none :: (List.finRange k).map some

def count (mask : Option (Fin k) → Bool) : Nat := ((labels k).filter mask).length

def upMask (k : Nat) : Option (Fin k) → Bool
  | none => true
  | some _ => false

def downMask (k : Nat) : Option (Fin k) → Bool
  | none => false
  | some _ => true

theorem up_count (k : Nat) : count (upMask k) = 1 := by
  simp [count,labels,List.filter_map,Function.comp,upMask]

theorem down_count (k : Nat) : count (downMask k) = k := by
  have h : (List.finRange k).filter (downMask k ∘ some) = List.finRange k :=
    List.filter_eq_self.mpr (fun _ _ => rfl)
  simp [count,labels,List.filter_map,downMask,h,List.length_finRange]

theorem uniform_count_ge (k : Nat) (hk : 0<k) (mask : Option (Fin k) → Bool)
    (h : UniformSound (graph k hk) (LabelCutNetwork.Protected mask)) :
    k ≤ count mask := by
  have hall := (uniform_gap_family k hk _).mp h
  have hf : (List.finRange k).filter (mask ∘ some) = List.finRange k :=
    List.filter_eq_self.mpr (fun i _ => hall i)
  unfold count labels
  rw [List.filter_cons,List.filter_map,hf]
  split <;> simp [List.length_finRange]

theorem every_label_mem (k : Nat) (p : Option (Fin k)) : p ∈ labels k := by
  cases p with
  | none => simp [labels]
  | some i => simp [labels,List.finRange]

theorem fixed_count_pos (k : Nat) (hk : 0<k) (mask : Option (Fin k) → Bool)
    (h : Sound (graph k hk) (LabelCutNetwork.Protected mask)) : 0 < count mask := by
  apply Nat.pos_of_ne_zero
  intro hz
  have hnil : (labels k).filter mask = [] := List.length_eq_zero_iff.mp hz
  have hfalse (p : Option (Fin k)) : mask p = false := by
    have hp := List.filter_eq_nil_iff.mp hnil p (every_label_mem k p)
    cases h : mask p <;> simp_all
  have eq : LabelCutNetwork.Protected mask = (fun (_ : Option (Fin k))=>False) := by
    funext p
    apply propext
    simp [LabelCutNetwork.Protected,hfalse]
  rw [eq] at h
  exact (fixed_gap_family k hk).2 h

theorem masks_realize_gap (k : Nat) (hk : 0<k) :
    (Sound (graph k hk) (LabelCutNetwork.Protected (upMask k)) ∧ count (upMask k)=1) ∧
    (UniformSound (graph k hk) (LabelCutNetwork.Protected (downMask k)) ∧ count (downMask k)=k) := by
  constructor
  · refine ⟨?_,up_count k⟩
    have eq : LabelCutNetwork.Protected (upMask k) = upstream k := by
      funext p; apply propext; cases p <;> simp [LabelCutNetwork.Protected,upstream,upMask]
    rw [eq]
    exact (fixed_gap_family k hk).1
  · exact ⟨(uniform_gap_family k hk _).mpr (fun _ => rfl),down_count k⟩

open LabelCutNetwork OperationalQuotient IOLanguage BoundaryInsulation

def FixedQuotient (k : Nat) (hk : 0<k) (mask : Option (Fin k) → Bool) : Prop :=
    ∀ h, wrappedQuotient (circuit (graph k hk)) entry mask (fun _=>.dead)
        (constStore (graph k hk) (initial (graph k hk))) h ↔
      ∃ calls, Decorated h calls ∧
        accepts (DirectedWiring.hidden (circuit (graph k hk)) entry)
            (constStore (graph k hk) (initial (graph k hk))) calls

def UniformQuotient (k : Nat) (hk : 0<k) (mask : Option (Fin k) → Bool) : Prop :=
    ∀ s h, wrappedQuotient (circuit (graph k hk)) entry mask (fun _=>.dead) s h ↔
      ∃ calls, Decorated h calls ∧
        accepts (DirectedWiring.hidden (circuit (graph k hk)) entry) s calls

theorem fixed_quotient_native (k : Nat) (hk : 0<k) (mask : Option (Fin k) → Bool) :
    FixedQuotient k hk mask ↔ Sound (graph k hk) (Protected mask) :=
  (quotient_iff_cut _ mask _).trans (sound_iff_cut _ _).symm

theorem uniform_quotient_native (k : Nat) (hk : 0<k) (mask : Option (Fin k) → Bool) :
    UniformQuotient k hk mask ↔ UniformSound (graph k hk) (Protected mask) :=
  (uniform_quotient_iff_target_colors _ mask _).trans (uniform_iff_target_colors _ _).symm

theorem uniform_quotient_gap_family (k : Nat) (hk : 0<k) (mask : Option (Fin k) → Bool) :
    UniformQuotient k hk mask ↔ ∀ i : Fin k, mask (some i)=true :=
  (uniform_quotient_native k hk mask).trans (uniform_gap_family k hk _)

theorem quotient_count_lower_bounds (k : Nat) (hk : 0<k) (mask : Option (Fin k) → Bool) :
    (FixedQuotient k hk mask → 0<count mask) ∧
      (UniformQuotient k hk mask → k≤count mask) :=
  ⟨fun h => fixed_count_pos k hk mask ((fixed_quotient_native k hk mask).mp h),
   fun h => uniform_count_ge k hk mask ((uniform_quotient_native k hk mask).mp h)⟩

theorem quotient_gap_realized (k : Nat) (hk : 0<k) :
    (FixedQuotient k hk (upMask k) ∧ count (upMask k)=1) ∧
    (UniformQuotient k hk (downMask k) ∧ count (downMask k)=k) := by
  obtain ⟨⟨hf,hfc⟩,⟨hu,huc⟩⟩ := masks_realize_gap k hk
  exact ⟨⟨(fixed_quotient_native k hk _).mpr hf,hfc⟩,⟨(uniform_quotient_native k hk _).mpr hu,huc⟩⟩

theorem empty_quotient_not_equal (k : Nat) (hk : 0<k) : ¬ FixedQuotient k hk (fun _=>false) := by
  intro h
  have hz : count (fun (_ : Option (Fin k))=>false) = 0 := by simp [count]
  have hp := (quotient_count_lower_bounds k hk _).1 h
  omega

/-- In fact strict visible languages agree at every retained store, even
though the optimal uniform and fixed-start protections differ. -/
theorem all_strict_languages_equal (k : Nat) (hk : 0<k)
    (s t : Unit → Store (degree k)) (h : List (Letter (Option (Fin k)))) :
    (∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden (circuit (graph k hk)) entry) s calls) ↔
    (∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden (circuit (graph k hk)) entry) t calls) := by
  let g := graph k hk
  have hs : (∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden (circuit g) entry) s calls) ↔
      ∀ l ∈ h, Allowed l := by
    rw [← strict_legal_iff,← all_const g s]
    exact (legal_iff g (Strict g) _ (fun s l t=>strict_iff g s t l) _ _).trans (strict_words g _ _)
  have ht : (∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden (circuit g) entry) t calls) ↔
      ∀ l ∈ h, Allowed l := by
    rw [← strict_legal_iff,← all_const g t]
    exact (legal_iff g (Strict g) _ (fun s l t=>strict_iff g s t l) _ _).trans (strict_words g _ _)
  exact hs.trans ht.symm

#print axioms quotient_gap_realized
#print axioms quotient_count_lower_bounds
#print axioms empty_quotient_not_equal
#print axioms all_strict_languages_equal
#print axioms masks_realize_gap
#print axioms uniform_count_ge
#print axioms fixed_count_pos
#print axioms fixed_gap_family
#print axioms uniform_gap_family
end PriorArt.LabelCutGap
