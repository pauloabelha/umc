import DepthLanes

/-! The conditional compact placement reuses depth lanes only when
the closed x intervals are separated. The original unbounded Interior
region was intentionally conservative: bounding its x-coordinate is
what makes lane reuse sound. Discrete centreline theorem only. -/
namespace UMC.DepthLanes

def InSpan (e : Edge) (x : Nat) : Prop :=
  min e.outX e.inX ≤ x ∧ x ≤ max e.outX e.inX

def SpanRegion (H : Nat) (e : Edge) (p : Point) : Prop :=
  Region H e p ∧ InSpan e p.x

def Separated (a b : Edge) : Prop :=
  max a.outX a.inX < min b.outX b.inX ∨
    max b.outX b.inX < min a.outX a.inX

/-- The two source-port orientations are equally valid. -/
theorem walk_in_span (e : Edge) (k : Nat) (bound : k ≤ dist e) :
    InSpan e (walkX e k) := by
  unfold InSpan walkX dist at *
  by_cases ord : e.outX ≤ e.inX
  · simp only [if_pos ord, Nat.min_eq_left ord, Nat.max_eq_right ord] at bound ⊢
    omega
  · have rev : e.inX ≤ e.outX := by omega
    simp only [if_neg ord, Nat.min_eq_right rev, Nat.max_eq_left rev] at bound ⊢
    omega

theorem out_in_span (e : Edge) : InSpan e e.outX := by
  simp [InSpan, Nat.min_le_left, Nat.le_max_left]

theorem in_in_span (e : Edge) : InSpan e e.inX := by
  simp [InSpan, Nat.min_le_right, Nat.le_max_right]

/-- All regions of different connections are disjoint even with shared
    depth lanes, when their x-intervals are disjoint. No new physical
    assumption is added: the old unique-shaft condition remains. -/
theorem reused_disjoint (H : Nat) (a b : Edge) (ports : DistinctPorts a b)
    (separation : a.lane ≠ b.lane ∨ Separated a b) (p : Point) :
    ¬ (SpanRegion H a p ∧ SpanRegion H b p) := by
  rintro ⟨⟨ha, hxa⟩, ⟨hb, hxb⟩⟩
  rcases separation with lanes | span
  · exact disjoint H a b ports lanes p ⟨ha,hb⟩
  · simp only [Separated, InSpan] at span hxa hxb
    rcases span with hab | hba <;> omega

/-- Every point of all seven generated segments belongs to the
    smaller SpanRegion. The two vertical shaft segments use these
    two shaft lemmas; the other five use the remaining lemmas. -/
theorem span_out_shaft (H : Nat) (e : Edge) (h : Nat) :
    SpanRegion H e ⟨e.outX,h,0⟩ :=
  ⟨out_shaft H e h, out_in_span e⟩

theorem span_in_shaft (H : Nat) (e : Edge) (h : Nat) :
    SpanRegion H e ⟨e.inX,h,0⟩ :=
  ⟨in_shaft H e h, in_in_span e⟩

theorem span_outward (H : Nat) (e : Edge) (k : Nat) (hk : k ≤ H) :
    SpanRegion H e ⟨e.outX,H-k,k⟩ :=
  ⟨outward H e k hk, out_in_span e⟩

theorem span_inbound (H : Nat) (e : Edge) (k : Nat) :
    SpanRegion H e ⟨e.inX,k+4,k⟩ :=
  ⟨inbound H e k, in_in_span e⟩

theorem span_across (H : Nat) (e : Edge) (k : Nat)
    (pos : 0 < e.lane) (hk : k ≤ dist e)
    (height : 2*e.lane + dist e + 6 ≤ H) :
    SpanRegion H e ⟨walkX e k,H-e.lane-1-k,e.lane⟩ :=
  ⟨across H e k pos hk height,walk_in_span e k hk⟩

theorem span_upper_drop (H : Nat) (e : Edge) (h : Nat)
    (pos : 0 < e.lane) (lo : e.lane+4 < h) (hi : h+e.lane ≤ H) :
    SpanRegion H e ⟨e.outX,h,e.lane⟩ :=
  ⟨upper_drop H e h pos lo hi,out_in_span e⟩

theorem span_lower_drop (H : Nat) (e : Edge) (h : Nat)
    (pos : 0 < e.lane) (lo : e.lane+4 ≤ h) (hi : h+e.lane < H) :
    SpanRegion H e ⟨e.inX,h,e.lane⟩ :=
  ⟨lower_drop H e h pos lo hi,in_in_span e⟩

/-- The experimental allocator's four-cell gap implies strict disjointness;
    it is not asserted to be sufficient mechanical clearance. -/
theorem gap_separated (a b : Edge)
    (h : max a.outX a.inX + 4 ≤ min b.outX b.inX ∨
      max b.outX b.inX + 4 ≤ min a.outX a.inX) : Separated a b := by
  unfold Separated
  rcases h with h | h <;> omega

/-- A finite cardinality argument using only Std lists. -/
private theorem distinct_subset_length (xs ys : List Nat)
    (distinct : xs.Nodup) (inc : ∀ x ∈ xs, x ∈ ys) :
    xs.length ≤ ys.length := by
  induction xs generalizing ys with
  | nil => simp
  | cons a xs ih =>
    obtain ⟨notMem, tail⟩ := List.nodup_cons.mp distinct
    have mem : a ∈ ys := inc a (List.mem_cons_self)
    have rest : ∀ x ∈ xs, x ∈ ys.erase a := by
      intro x hx
      have ne : x ≠ a := by intro eq; subst x; exact notMem hx
      exact (List.mem_erase_of_ne ne).mpr (inc x (List.mem_cons_of_mem a hx))
    have k := ih (ys.erase a) tail rest
    have len := List.length_erase_of_mem mem
    have positive : 0 < ys.length := by
      cases ys with
      | nil => simp at mem
      | cons _ _ => simp
    simp only [List.length_cons]
    omega

/-- The allocator uses zero-based lane IDs; its physical depth is 4*(id+1). -/
structure Interval where
  lo : Nat
  hi : Nat
  laneID : Nat

def Compatible (a b : Interval) : Prop :=
  a.laneID ≠ b.laneID ∨ a.hi+4 ≤ b.lo ∨ b.hi+4 ≤ a.lo

def OpenAt (cut : Nat) (a : Interval) : Prop :=
  a.lo ≤ cut ∧ cut < a.hi+4

/-- At any common cut, compatible padded intervals need distinct lane IDs.
    Therefore their number is a lower bound on the number of lanes for
    this fixed placement, regardless of the coloring algorithm. -/
theorem cut_lower_bound (cut lanes : Nat) (xs : List Interval)
    (compatible : xs.Pairwise Compatible)
    (openAll : ∀ a ∈ xs, OpenAt cut a)
    (bounded : ∀ a ∈ xs, a.laneID < lanes) :
    xs.length ≤ lanes := by
  have pair : xs.Pairwise (fun a b => a.laneID ≠ b.laneID) := by
    induction xs with
    | nil => exact .nil
    | cons a xs ih =>
      obtain ⟨before,after⟩ := List.pairwise_cons.mp compatible
      apply List.Pairwise.cons
      · intro b hb
        have ha := openAll a List.mem_cons_self
        have hb' := openAll b (List.mem_cons_of_mem a hb)
        have rel := before b hb
        simp only [Compatible,OpenAt] at rel ha hb'
        rcases rel with ne | gap | gap
        · exact ne
        · omega
        · omega
      · exact ih after
          (fun b hb => openAll b (List.mem_cons_of_mem a hb))
          (fun b hb => bounded b (List.mem_cons_of_mem a hb))
  have nd : (xs.map Interval.laneID).Nodup := List.pairwise_map.mpr pair
  have inc : ∀ i ∈ xs.map Interval.laneID, i ∈ List.range lanes := by
    intro i hi
    obtain ⟨a,ha,rfl⟩ := List.mem_map.mp hi
    exact List.mem_range.mpr (bounded a ha)
  have h := distinct_subset_length (xs.map Interval.laneID) (List.range lanes) nd inc
  simpa using h

#print axioms cut_lower_bound
#print axioms walk_in_span
#print axioms reused_disjoint
#print axioms span_across
#print axioms gap_separated
end UMC.DepthLanes
