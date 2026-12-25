import Std

/-! A height-only obligation for gravity circuits.
All units are integer lattice cells. This does not certify a stock part,
a three-dimensional route, a support structure or rolling dynamics. -/
namespace UMC.L0.HeightBudget

structure Edge (V : Type) where
  src : V
  dst : V
  cost : Int

inductive Walk {V : Type} : V → V → List (Edge V) → Prop where
  | nil (x) : Walk x x []
  | cons (e : Edge V) {z : V} {es : List (Edge V)} :
      Walk e.dst z es → Walk e.src z (e :: es)

def total {V : Type} (f : Edge V → Int) (es : List (Edge V)) : Int :=
  (es.map f).sum

/-- Each edge lowers the depth by no less than its required loss, except
    for the explicit supplied lift gain. Depth increases downwards. -/
def Meets {V : Type} (depth : V → Int) (gain : Edge V → Int) (e : Edge V) : Prop :=
  depth e.src + e.cost ≤ depth e.dst + gain e

theorem walk_budget {V : Type} (depth : V → Int) (gain : Edge V → Int)
    {x y : V} {es : List (Edge V)} (p : Walk x y es)
    (ok : ∀ e ∈ es, Meets depth gain e) :
    depth x + total Edge.cost es ≤ depth y + total gain es := by
  induction p with
  | nil _ => simp [total]
  | cons e p ih =>
    have first := ok e (by simp)
    have tail := ih (fun f hf => ok f (by simp [hf]))
    simp [total] at tail ⊢
    unfold Meets at first
    omega

/-- No positive-loss closed walk can be traversed with zero supplied gain.
    This is a telescoping potential inequality, not thermodynamic proof. -/
theorem cycle_budget {V : Type} (depth : V → Int) (gain : Edge V → Int)
    {x : V} {es : List (Edge V)} (p : Walk x x es)
    (ok : ∀ e ∈ es, Meets depth gain e) :
    total Edge.cost es ≤ total gain es := by
  have h := walk_budget depth gain p ok
  omega

inductive Node where
  | b0 | b1 | s0 | s1 | s2 | dm0 | dt0 | dm1 | dt1
  | im0 | it0 | im1 | it1 | im2 | it2
  deriving DecidableEq, Repr

open Node
-- These integer losses are the model port-height difference plus a
-- requested transport drop of two cells, except for exact vertical mates.
def e (a b : Node) (n : Int) : Edge Node := ⟨a,b,n⟩

def reduced : List (Edge Node) :=
  [e b0 b1 4, e s0 s1 4, e s1 s2 4, e b0 dm0 4,
   e b1 dm0 4, e s0 im0 4, e s1 im0 4, e it0 im2 8,
   e it2 b0 6, e dm0 dt0 0, e im0 it0 0, e im2 it2 0,
   e dt0 s0 8, e s2 im2 4]

def depths : Node → Int
  | b0 => 0 | b1 => 4 | dm0 => 8 | dt0 => 8
  | s0 => 16 | s1 => 20 | s2 => 24 | im0 => 24 | it0 => 24
  | im2 => 32 | it2 => 32 | _ => 0

def returnGain (g : Int) (a : Edge Node) : Int :=
  if a.src = it2 ∧ a.dst = b0 then g else 0

instance (d : Node → Int) (g : Edge Node → Int) (a : Edge Node) :
    Decidable (Meets d g a) :=
  inferInstanceAs (Decidable (d a.src + a.cost ≤ d a.dst + g a))

/-- The height constraints pass for one powered return with gain 38. -/
theorem one_return_certificate :
    ∀ a ∈ reduced, Meets depths (returnGain 38) a := by
  intro a ha
  simp only [reduced, List.mem_cons, List.not_mem_nil, or_false] at ha
  rcases ha with h|h|h|h|h|h|h|h|h|h|h|h|h|h <;> subst a <;> decide

def longestCycle : List (Edge Node) :=
  [e b0 b1 4, e b1 dm0 4, e dm0 dt0 0, e dt0 s0 8,
   e s0 s1 4, e s1 im0 4, e im0 it0 0, e it0 im2 8,
   e im2 it2 0, e it2 b0 6]

theorem longest_walk : Walk b0 b0 longestCycle := by
  exact .cons (e b0 b1 4) (.cons (e b1 dm0 4) (.cons (e dm0 dt0 0)
    (.cons (e dt0 s0 8) (.cons (e s0 s1 4) (.cons (e s1 im0 4)
    (.cons (e im0 it0 0) (.cons (e it0 im2 8) (.cons (e im2 it2 0)
    (.cons (e it2 b0 6) (.nil b0))))))))))

/-- 38 cells is a necessary bound for any depth assignment satisfying
    these same constraints with only the return edge powered. -/
theorem one_return_minimal (d : Node → Int) (g : Int)
    (valid : ∀ a ∈ reduced, Meets d (returnGain g) a) : 38 ≤ g := by
  have inc : ∀ a ∈ longestCycle, a ∈ reduced := by
    intro a ha
    simp only [longestCycle, List.mem_cons, List.not_mem_nil, or_false] at ha
    rcases ha with h|h|h|h|h|h|h|h|h|h <;> subst a <;> simp [reduced]
  have bound := cycle_budget d (returnGain g) longest_walk (fun a ha => valid a (inc a ha))
  simpa [longestCycle, total, e, returnGain] using bound

#print axioms walk_budget
#print axioms cycle_budget
#print axioms one_return_certificate
#print axioms one_return_minimal
end UMC.L0.HeightBudget
