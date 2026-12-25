import HeightBudget

namespace UMC.L0.HeightBudget

/-- A change of reference depths can redistribute gain over edges.
    It preserves local slack exactly, and must separately respect nonnegative gain. -/
def shiftGain {V : Type} (g : Edge V → Int) (p : V → Int) (e : Edge V) : Int :=
  g e + p e.src - p e.dst


theorem shift_identity {V : Type} (g : Edge V → Int) (a : Edge V) :
    shiftGain g (fun _ => 0) a = g a := by
  simp [shiftGain]

theorem shift_compose {V : Type} (g : Edge V → Int) (p q : V → Int) (a : Edge V) :
    shiftGain (shiftGain g p) q a = shiftGain g (fun v => p v + q v) a := by
  unfold shiftGain
  dsimp only
  omega

def shiftDepth {V : Type} (d p : V → Int) (v : V) : Int := d v + p v

def slack {V : Type} (d : V → Int) (g : Edge V → Int) (e : Edge V) : Int :=
  d e.dst + g e - d e.src - e.cost

theorem shift_preserves_slack {V : Type} (d p : V → Int)
    (g : Edge V → Int) (a : Edge V) :
    slack (shiftDepth d p) (shiftGain g p) a = slack d g a := by
  unfold slack shiftDepth shiftGain
  omega

theorem shift_path_gain {V : Type} (g : Edge V → Int) (p : V → Int)
    {x y : V} {es : List (Edge V)} (w : Walk x y es) :
    total (shiftGain g p) es = total g es + p x - p y := by
  induction w with
  | nil _ => simp [total]
  | cons a w ih =>
    simp only [total, List.map_cons, List.sum_cons] at ih ⊢
    simp only [shiftGain] at ih ⊢
    omega

theorem shift_cycle_gain {V : Type} (g : Edge V → Int) (p : V → Int)
    {x : V} {es : List (Edge V)} (w : Walk x x es) :
    total (shiftGain g p) es = total g es := by
  have h := shift_path_gain g p w
  omega

/-- Tight connections pay exactly the required loss on every closed walk. -/
theorem tight_path_gain {V : Type} (d : V → Int) (g : Edge V → Int)
    {x y : V} {es : List (Edge V)} (w : Walk x y es)
    (h : ∀ a ∈ es, slack d g a = 0) :
    total g es = total Edge.cost es + d x - d y := by
  induction w with
  | nil _ => simp [total]
  | cons a w ih =>
    have ha := h a (by simp)
    have hb := ih (fun b hb => h b (by simp [hb]))
    simp only [total, List.map_cons, List.sum_cons] at hb ⊢
    unfold slack at ha
    omega

theorem tight_cycle_gain {V : Type} (d : V → Int) (g : Edge V → Int)
    {x : V} {es : List (Edge V)} (w : Walk x x es)
    (h : ∀ a ∈ es, slack d g a = 0) :
    total g es = total Edge.cost es := by
  have h' := tight_path_gain d g w h
  omega

open Node

def distributedDepth : Node → Int
  | b0 => 0 | b1 => 4 | dm0 => 4 | dt0 => 4
  | s0 => 12 | s1 => 16 | s2 => 20 | im0 => 16 | it0 => 16
  | im2 => 24 | it2 => 24 | _ => 0

def compactDepth : Node → Int
  | b0 => 0 | b1 => 0 | dm0 => 4 | dt0 => 4
  | s0 => 0 | s1 => 0 | s2 => 4 | im0 => 4 | it0 => 4
  | im2 => 8 | it2 => 8 | _ => 0

def tightGain {V : Type} (d : V → Int) (a : Edge V) : Int :=
  d a.src + a.cost - d a.dst


theorem tight_layout_morphism {V : Type} (d d' : V → Int) (a : Edge V) :
    shiftGain (tightGain d) (fun v => d' v - d v) a = tightGain d' a := by
  unfold shiftGain tightGain
  dsimp only
  omega

theorem tightGain_slack {V : Type} (d : V → Int) (a : Edge V) :
    slack d (tightGain d) a = 0 := by
  unfold slack tightGain
  omega

theorem tight_meets {V : Type} (d : V → Int) (a : Edge V) :
    Meets d (tightGain d) a := by
  unfold Meets tightGain
  omega

theorem distributed_nonnegative :
    ∀ a ∈ reduced, 0 ≤ tightGain distributedDepth a := by
  intro a ha
  simp only [reduced, List.mem_cons, List.not_mem_nil, or_false] at ha
  rcases ha with h|h|h|h|h|h|h|h|h|h|h|h|h|h <;> subst a <;> decide

theorem compact_nonnegative :
    ∀ a ∈ reduced, 0 ≤ tightGain compactDepth a := by
  intro a ha
  simp only [reduced, List.mem_cons, List.not_mem_nil, or_false] at ha
  rcases ha with h|h|h|h|h|h|h|h|h|h|h|h|h|h <;> subst a <;> decide

theorem distributed_budget : total (tightGain distributedDepth) reduced = 38 := by decide
theorem compact_budget : total (tightGain compactDepth) reduced = 38 := by decide

def outsideCritical : List (Edge Node) :=
  [e s1 s2 4, e b0 dm0 4, e s0 im0 4, e s2 im2 4]

theorem total_split (g : Edge Node → Int) :
    total g reduced = total g longestCycle + total g outsideCritical := by
  simp [total, reduced, longestCycle, outsideCritical]
  omega

theorem outside_nonnegative (g : Edge Node → Int)
    (h : ∀ a ∈ reduced, 0 ≤ g a) :
    0 ≤ total g outsideCritical := by
  have h1 := h (e s1 s2 4) (by simp [reduced])
  have h2 := h (e b0 dm0 4) (by simp [reduced])
  have h3 := h (e s0 im0 4) (by simp [reduced])
  have h4 := h (e s2 im2 4) (by simp [reduced])
  simp [total, outsideCritical]
  omega

theorem critical_lower_bound (d : Node → Int) (g : Edge Node → Int)
    (h : ∀ a ∈ reduced, Meets d g a) :
    38 ≤ total g longestCycle := by
  have inc : ∀ a ∈ longestCycle, a ∈ reduced := by
    intro a ha
    simp only [longestCycle, List.mem_cons, List.not_mem_nil, or_false] at ha
    rcases ha with h|h|h|h|h|h|h|h|h|h <;> subst a <;> simp [reduced]
  have hc := cycle_budget d g longest_walk (fun a ha => h a (inc a ha))
  have cost : total Edge.cost longestCycle = 38 := by decide
  omega

theorem installed_minimal (d : Node → Int) (g : Edge Node → Int)
    (h : ∀ a ∈ reduced, Meets d g a)
    (hn : ∀ a ∈ reduced, 0 ≤ g a) :
    38 ≤ total g reduced := by
  have h1 := critical_lower_bound d g h
  have h2 := outside_nonnegative g hn
  have h3 := total_split g
  omega

/-- At the minimum budget, every edge outside the critical walk has zero gain.
    Two such edges force an eight-cell separation of component base depths. -/
theorem minimum_budget_span (d : Node → Int) (g : Edge Node → Int)
    (h : ∀ a ∈ reduced, Meets d g a)
    (hn : ∀ a ∈ reduced, 0 ≤ g a)
    (budget : total g reduced ≤ 38) :
    8 ≤ d im2 - d s1 := by
  have h1 := critical_lower_bound d g h
  have h2 := total_split g
  have h3 := hn (e s1 s2 4) (by simp [reduced])
  have h4 := hn (e b0 dm0 4) (by simp [reduced])
  have h5 := hn (e s0 im0 4) (by simp [reduced])
  have h6 := hn (e s2 im2 4) (by simp [reduced])
  have hc := h (e s1 s2 4) (by simp [reduced])
  have hd := h (e s2 im2 4) (by simp [reduced])
  have ho : total g outsideCritical = g (e s1 s2 4) + g (e b0 dm0 4) + g (e s0 im0 4) + g (e s2 im2 4) := by
    simp [total, outsideCritical]
    omega
  rw [ho] at h2
  change d s1 + 4 ≤ d s2 + g (e s1 s2 4) at hc
  change d s2 + 4 ≤ d im2 + g (e s2 im2 4) at hd
  omega

theorem compact_span : ∀ v : Node, 0 ≤ compactDepth v ∧ compactDepth v ≤ 8 := by
  intro v
  cases v <;> decide

/-- In series, the worst independent branch choice can be computed
    separately. This is the elementary max-plus law. -/
theorem maxplus_serial (a b c d : Int) :
    max (max (a+c) (a+d)) (max (b+c) (b+d)) = max a b + max c d := by
  omega

#print axioms shift_identity
#print axioms shift_compose
#print axioms tight_layout_morphism
#print axioms tight_meets
#print axioms shift_preserves_slack
#print axioms shift_path_gain
#print axioms shift_cycle_gain
#print axioms tight_cycle_gain
#print axioms distributed_nonnegative
#print axioms compact_nonnegative
#print axioms distributed_budget
#print axioms compact_budget
#print axioms installed_minimal
#print axioms minimum_budget_span
#print axioms compact_span
#print axioms maxplus_serial

end UMC.L0.HeightBudget
