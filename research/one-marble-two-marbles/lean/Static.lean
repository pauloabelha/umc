import Std

/-!
The dead-region test for a folded, nearest-neighbour strip.

A Boolean mask describes the sites of a single layer that we mark. The
constraint R0 checks layer zero and R checks every further layer, looking
one layer back and one ahead. Only the pairs of adjacent masks have to be
remembered. Deleting pairs with no surviving successor leaves exactly the
pairs that can start an infinite tail. A finite backward pass places the
required mark at the queried site. No input-size bound is assumed.
-/
namespace StripStatic

abbrev Mask (w : Nat) := Fin w → Bool
abbrev Pair (w : Nat) := Mask w × Mask w
abbrev Rule (w : Nat) := Mask w → Mask w → Mask w → Bool
abbrev Start (w : Nat) := Mask w → Mask w → Bool

variable {w : Nat}

/-- A marking valid at the exceptional layer and everywhere on the tail. -/
def Closed (R0 : Start w) (R : Rule w) (site : Nat × Fin w) : Prop :=
   ∃ f : Nat → Mask w, f site.1 site.2 = true ∧ R0 (f 0) (f 1) = true ∧
       ∀ i, R (f i) (f (i+1)) (f (i+2)) = true

private def masks : (n : Nat) → List (Mask n)
  | 0 => [fun _ => false]
  | n+1 => [false, true].flatMap fun b =>
       (masks n).map fun f => fun i => Fin.cases (motive := fun _ => Bool) b f i

private theorem allMasks (a : Mask w) : a ∈ masks w := by
  induction w with
  | zero =>
    simp only [masks, List.mem_singleton]
    funext i; exact Fin.elim0 i
  | succ n ih =>
    rw [masks, List.mem_flatMap]
    refine ⟨a 0, ?_, List.mem_map.mpr ⟨fun i => a i.succ, ih _, ?_⟩⟩
    · cases a 0 <;> simp
    · funext i; cases i using Fin.cases <;> simp

private def pairs (n : Nat) : List (Pair n) :=
  (masks n).flatMap fun a => (masks n).map (fun b => (a,b))

private theorem allPairs (p : Pair w) : p ∈ pairs w :=
  List.mem_flatMap.mpr ⟨p.1, allMasks _, List.mem_map.mpr ⟨p.2, allMasks _, rfl⟩⟩

private def edge (R : Rule w) (p q : Pair w) : Bool :=
  R p.1 p.2 q.2 && (List.finRange w).all fun i => p.2 i == q.1 i

private theorem edge_iff {R : Rule w} {p q : Pair w} :
    edge R p q = true ↔ R p.1 p.2 q.2 = true ∧ p.2 = q.1 := by
  rw [edge, Bool.and_eq_true, List.all_eq_true]
  apply and_congr_right
  intro _
  constructor
  · intro h; funext i
    exact eq_of_beq (h i (List.mem_ofFn.mpr ⟨i, rfl⟩))
  · intro e i _; rw [e]; exact beq_self_eq_true _

private def canStep (R : Rule w) (dst : List (Pair w)) (p : Pair w) : Bool :=
  dst.any (edge R p)

private theorem step_iff {R : Rule w} {dst : List (Pair w)} {p : Pair w} :
    canStep R dst p = true ↔ ∃ q ∈ dst, R p.1 p.2 q.2 = true ∧ p.2 = q.1 := by
  simp only [canStep, List.any_eq_true, edge_iff]

/-- Delete dead ends, stopping as soon as the list is unchanged. -/
private def prune (R : Rule w) (l : List (Pair w)) : List (Pair w) :=
  let next := l.filter (canStep R l)
  if _h : next.length < l.length then prune R next else l
termination_by l.length
decreasing_by assumption

private theorem prune_step (R : Rule w) (l : List (Pair w)) :
    ∀ p ∈ prune R l, canStep R (prune R l) p = true := by
  rw [prune]
  split
  · exact prune_step R _
  · rename_i h
    exact (List.length_filter_eq_length_iff.mp
      (Nat.le_antisymm (List.length_filter_le _ _) (Nat.le_of_not_lt h)))
termination_by l.length
decreasing_by assumption

private def Tail (R : Rule w) (f : Nat → Mask w) : Prop :=
  ∀ i, R (f i) (f (i+1)) (f (i+2)) = true

private theorem prune_preserves {R : Rule w} {f : Nat → Mask w}
    (hf : Tail R f) (l : List (Pair w)) (inL : ∀ i, (f i, f (i+1)) ∈ l) :
    ∀ i, (f i, f (i+1)) ∈ prune R l := by
  rw [prune]
  split
  · refine prune_preserves hf _ ?_
    intro i
    exact List.mem_filter.mpr ⟨inL i, step_iff.mpr ⟨_, inL (i+1), hf i, rfl⟩⟩
  · exact inL
termination_by l.length
decreasing_by assumption

/-- Every surviving pair has a successor. Following these choices
    indefinitely reads off an infinite compatible tail. -/
private theorem prune_realises {R : Rule w} {p : Pair w}
    (hp : p ∈ prune R (pairs w)) :
    ∃ f : Nat → Mask w, f 0 = p.1 ∧ f 1 = p.2 ∧ Tail R f := by
  let L := prune R (pairs w)
  let S := {p : Pair w // p ∈ L}
  have more (s : S) : ∃ t : S, R s.val.1 s.val.2 t.val.2 = true ∧ s.val.2 = t.val.1 := by
    obtain ⟨q,hq,hr,he⟩ := step_iff.mp (prune_step R (pairs w) _ s.property)
    exact ⟨⟨q,hq⟩,hr,he⟩
  let g : Nat → S := Nat.rec (motive := fun _ => S) ⟨p,hp⟩
    (fun _ s => Classical.choose (more s))
  have step (i : Nat) :
      R (g i).val.1 (g i).val.2 (g (i+1)).val.2 = true ∧
        (g i).val.2 = (g (i+1)).val.1 := Classical.choose_spec (more (g i))
  refine ⟨fun i => (g i).val.1, rfl, (step 0).2.symm, ?_⟩
  intro i
  have h := (step i).1
  rw [(step i).2,(step (i+1)).2] at h
  exact h

/-- All possible pairs whose continuation has its mark at distance d. -/
private def backward (R : Rule w) (x : Fin w) : Nat → List (Pair w)
  | 0 => (prune R (pairs w)).filter fun p => p.1 x
  | d+1 => (pairs w).filter (canStep R (backward R x d))

private theorem backward_iff {R : Rule w} {x : Fin w} {d : Nat} {p : Pair w} :
    p ∈ backward R x d ↔
      ∃ f : Nat → Mask w, f 0 = p.1 ∧ f 1 = p.2 ∧ Tail R f ∧ f d x = true := by
  induction d generalizing p with
  | zero =>
    rw [backward, List.mem_filter]
    constructor
    · rintro ⟨hp, mark⟩
      obtain ⟨f,e0,e1,h⟩ := prune_realises hp
      exact ⟨f,e0,e1,h,e0.symm ▸ mark⟩
    · rintro ⟨f,e0,e1,h,mark⟩
      have hp := prune_preserves h (pairs w) (fun _ => allPairs _) 0
      rw [e0,e1] at hp
      exact ⟨hp,e0 ▸ mark⟩
  | succ d ih =>
    rw [backward, List.mem_filter, step_iff]
    constructor
    · rintro ⟨_,q,hq,hr,he⟩
      obtain ⟨f,e0,e1,h,mark⟩ := ih.mp hq
      let g : Nat → Mask w := fun i => Nat.casesOn i p.1 f
      refine ⟨g,rfl,e0.trans he.symm,?_,mark⟩
      intro i
      cases i with
      | zero =>
        change R p.1 (f 0) (f 1) = true
        rw [e0,e1,← he]
        exact hr
      | succ i => exact h i
    · rintro ⟨f,e0,e1,h,mark⟩
      have hp := h 0
      rw [e0,e1] at hp
      refine ⟨allPairs _,(f 1, f 2),ih.mpr ?_,hp,e1.symm⟩
      exact ⟨fun i => f (i+1),rfl,rfl,fun i => h (i+1),mark⟩

/-- Exact, terminating test. No stage or guess of a period is needed. -/
def test (R0 : Start w) (R : Rule w) (site : Nat × Fin w) : Bool :=
  (backward R site.2 site.1).any fun p => R0 p.1 p.2

theorem test_iff {R0 : Start w} {R : Rule w} {site : Nat × Fin w} :
    test R0 R site = true ↔ Closed R0 R site := by
  rw [test,List.any_eq_true]
  constructor
  · rintro ⟨p,hp,h0⟩
    obtain ⟨f,e0,e1,h,mark⟩ := backward_iff.mp hp
    exact ⟨f,mark,by rw [e0,e1]; exact h0,h⟩
  · rintro ⟨f,mark,h0,h⟩
    exact ⟨(f 0,f 1),backward_iff.mpr ⟨f,rfl,rfl,h,mark⟩,h0⟩

#print axioms test_iff

end StripStatic
