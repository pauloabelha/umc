import Std

/-! A local algebraic step of the passive-grid argument.
The graph may be infinite. Each destination has a finite list of sources.
This file does not construct the circulation or prove global decidability. -/
namespace GridPop
variable {V : Type}

abbrev Vec (V : Type) := V → Nat
def Below (a b : Vec V) : Prop := ∀ x, a x ≤ b x
def add (a b : Vec V) : Vec V := fun x => a x + b x
def meet (a b : Vec V) : Vec V := fun x => min (a x) (b x)
def Budget (F : Vec V → Vec V) (s u : Vec V) : Prop := Below (add s (F u)) u
def Least (F : Vec V → Vec V) (s u : Vec V) : Prop :=
  Budget F s u ∧ ∀ z, Budget F s z → Below u z
def IsMono (F : Vec V → Vec V) : Prop := ∀ a b, Below a b → Below (F a) (F b)
def Live (c : Vec V) : Prop := ∃ x, 0 < c x

/-- Minimality is only required among lossless budgets below c. -/
def Minimal (F : Vec V → Vec V) (free : V → Nat → Prop) (c : Vec V) : Prop :=
  ∀ z, Below z c → Live z → Below (F z) z → (∀ x, free x (z x)) → Below c z

theorem active_covers {F : Vec V → Vec V} {free : V → Nat → Prop} {c u : Vec V}
    (mono : IsMono F) (minimal : Minimal F free c)
    (hc : Below (F c) c) (hu : Below (F u) u) (fc : ∀ x, free x (c x))
    (fu : ∀ x, 0 < c x → free x (u x)) (live : Live (meet u c)) :
    Below c u := by
  have lu : Below (meet u c) u := fun x => Nat.min_le_left _ _
  have lc : Below (meet u c) c := fun x => Nat.min_le_right _ _
  have ok : Below (F (meet u c)) (meet u c) := by
    intro x
    exact Nat.le_min.mpr ⟨Nat.le_trans (mono _ _ lu x) (hu x), Nat.le_trans (mono _ _ lc x) (hc x)⟩
  have freeMeet : ∀ x, free x (meet u c x) := by
    intro x
    unfold meet
    by_cases h : c x ≤ u x
    · rw [Nat.min_eq_right h]
      exact fc x
    · rw [Nat.min_eq_left (by omega)]
      exact fu x (by omega)
  exact fun x => Nat.le_trans (minimal _ lc live ok freeMeet x) (lu x)

structure Network (V : Type) where
  incoming : V → List V
  emit : V → V → Nat → Nat
  zero : ∀ x y, emit x y 0 = 0
  inc : ∀ x y i j, i ≤ j → emit x y i ≤ emit x y j

def prod (g : Network V) (v : Vec V) : Vec V :=
  fun y => ((g.incoming y).map (fun x => g.emit x y (v x))).sum

def advance (g : Network V) (p : Vec V) : Network V where
  incoming := g.incoming
  emit x y k := g.emit x y (p x + k) - g.emit x y (p x)
  zero := by intros; simp
  inc := by
    intro x y i j h
    exact Nat.sub_le_sub_right (g.inc x y _ _ (Nat.add_le_add_left h _)) _

theorem prod_mono (g : Network V) : IsMono (prod g) := by
  intro a b h y
  unfold prod
  induction g.incoming y with
  | nil => exact Nat.le_refl _
  | cons x xs ih =>
    simp only [List.map_cons, List.sum_cons]
    exact Nat.add_le_add (g.inc x y _ _ (h x)) ih

/-- p is the applied phase shift and a counts only the active copies. -/
theorem transport (g : Network V) (p a z : Vec V)
    (phase : ∀ x, p x = a x ∨ z x = 0) (y : V) :
    prod g (add a z) y = prod g a y + prod (advance g p) z y := by
  unfold prod
  change ((g.incoming y).map _).sum =
    ((g.incoming y).map _).sum + ((g.incoming y).map (fun x => (advance g p).emit x y (z x))).sum
  induction g.incoming y with
  | nil => simp
  | cons x xs ih =>
    have step : g.emit x y (add a z x) = g.emit x y (a x) + (advance g p).emit x y (z x) := by
      rcases phase x with h | h
      · have hh := g.inc x y (a x) (a x + z x) (by omega)
        simp only [add, advance, h]
        omega
      · simp only [add, h, Nat.add_zero, Network.zero]
    simp only [List.map_cons, List.sum_cons, step, ih]
    omega

/-- Subtract all active copies. Inactive advanced copies have zero residual.
A competing budget need not be below v, so first take a meet. -/
theorem least_after_pop (g : Network V) (s p a v : Vec V)
    (fixed : ∀ x, prod g a x = a x)
    (phase : ∀ x, p x = a x ∨ v x = 0)
    (old : Least (prod g) s (add a v)) :
    Least (prod (advance g p)) s v := by
  have vb : Budget (prod (advance g p)) s v := by
    intro x
    have hx := old.1 x
    unfold add at hx ⊢
    have eq := transport g p a v phase x
    rw [fixed] at eq
    unfold add at eq
    omega
  refine ⟨vb, ?_⟩
  intro b hb
  have lv : Below (meet b v) v := fun x => Nat.min_le_right _ _
  have lb : Below (meet b v) b := fun x => Nat.min_le_left _ _
  have aux : ∀ x, p x = a x ∨ meet b v x = 0 := by
    intro x
    specialize phase x
    have hx := lv x
    omega
  have lifted : Budget (prod g) s (add a (meet b v)) := by
    intro x
    have h₁ := prod_mono (advance g p) _ _ lv x
    have h₂ := prod_mono (advance g p) _ _ lb x
    have h₃ := vb x
    have h₄ := hb x
    have eq := transport g p a (meet b v) aux x
    rw [fixed] at eq
    change s x + prod g (add a (meet b v)) x ≤ a x + meet b v x
    unfold add at h₃ h₄
    rw [eq]
    unfold meet at *
    omega
  intro x
  have hx := old.2 _ lifted x
  have h := lb x
  unfold add at hx
  omega

/-- The residual support must still meet each active circulation. -/
theorem surviving_site (g : Network V) (s c z : Vec V)
    (live : Live c) (fixed : ∀ x, prod g c x = c x)
    (old : Least (prod g) s (add c z)) : Live (meet c z) := by
  apply Classical.byContradiction
  intro dead
  have split : ∀ x, (fun _ : V => 0) x = c x ∨ z x = 0 := by
    intro x
    by_cases h : c x = 0
    · exact Or.inl h.symm
    · right
      apply Classical.byContradiction
      intro hn
      exact dead ⟨x, by unfold meet; omega⟩
  have budget : Budget (prod g) s z := by
    intro y
    have eq := transport g (fun _ => 0) c z split y
    have same : prod (advance g (fun _ => 0)) z y = prod g z y := by
      simp [prod, advance, g.zero]
    rw [fixed, same] at eq
    have hy := old.1 y
    unfold add at hy eq ⊢
    omega
  obtain ⟨x, hx⟩ := live
  have h := old.2 z budget x
  unfold add at h
  omega

end GridPop
#print axioms GridPop.active_covers
#print axioms GridPop.prod_mono
#print axioms GridPop.transport
#print axioms GridPop.least_after_pop
#print axioms GridPop.surviving_site

/-! The strip-width step after the support has been charged to finitely
many parallel bands. The projections and radii are integers. -/
namespace GridPop

def Near (r x y : Int) : Prop := x ≤ y + r ∧ y ≤ x + r

def collapse (b t x : Int) : Int :=
  if x ≤ t-b then x else if t+b ≤ x then x-2*b else t-b

def warp (b : Int) : List Int → Int → Int
  | [], x => x
  | t :: rest, x => collapse b (warp b rest t) (warp b rest x)

theorem warp_contraction {b d x y : Int} (hb : 0 ≤ b) (cs : List Int)
    (h : Near d x y) : Near d (warp b cs x) (warp b cs y) := by
  induction cs with
  | nil => exact h
  | cons t cs ih =>
    simp only [warp, collapse, Near] at *
    repeat' first | split | omega

theorem warp_bounds {b : Int} (hb : 0 ≤ b) (cs : List Int) (x : Int) :
    warp b cs x ≤ x ∧ x ≤ warp b cs x + 2*b*cs.length := by
  induction cs with
  | nil => simp [warp]
  | cons t cs ih =>
    simp only [warp, collapse, List.length_cons, Int.natCast_add,
      Int.natCast_one, Int.mul_add, Int.mul_one]
    repeat' first | split | omega

theorem warp_eq {r d x y t : Int} (hr : 0 ≤ r) (hd : 0 ≤ d) (cs : List Int)
    (ht : t ∈ cs) (hx : Near r x t) (hxy : Near d x y) :
    warp (r+d) cs x = warp (r+d) cs y := by
  induction cs with
  | nil => simp at ht
  | cons s cs ih =>
    rcases List.mem_cons.mp ht with h | h
    · subst s
      have a := warp_contraction (b := r+d) (by omega) cs hx
      have c := warp_contraction (b := r+d) (by omega) cs hxy
      unfold Near at a c
      simp only [warp, collapse]
      repeat' first | split | omega
    · simp only [warp, ih h]

inductive CoveredPath (cs : List Int) (r d start : Int) : Int → Prop where
  | first : CoveredPath cs r d start start
  | step {x y t : Int} : CoveredPath cs r d start x →
      t ∈ cs → Near r x t → Near d x y → CoveredPath cs r d start y

theorem strip_bound {r d start x : Int} {cs : List Int} (hr : 0 ≤ r) (hd : 0 ≤ d)
    (path : CoveredPath cs r d start x) :
    Near (2*(r+d)*cs.length) start x := by
  have hb : 0 ≤ r+d := by omega
  have eq : warp (r+d) cs start = warp (r+d) cs x := by
    induction path with
    | first => rfl
    | step _ mem near move ih => exact ih.trans (warp_eq hr hd cs mem near move)
  have a := warp_bounds hb cs start
  have b := warp_bounds hb cs x
  unfold Near
  omega

end GridPop
#print axioms GridPop.warp_contraction
#print axioms GridPop.warp_bounds
#print axioms GridPop.warp_eq
#print axioms GridPop.strip_bound

/-! Discrete planar step. The second closed walk is represented by its
additive integral on edge labels. No topology or simplicity is needed. -/
namespace GridPop
variable {T : Type}

structure Cell (T : Type) where
  pts : List T
  zero : T
  e : T → T
  n : T → T
  w : T → T
  s : T → T
  mix : T → T → T
  we : ∀ x, w (e x) = x
  sn : ∀ x, s (n x) = x
  base : ∀ x, mix zero x = x
  xe : ∀ t x, mix (e t) x = e (mix t x)
  ye : ∀ t x, mix (n t) x = n (mix t x)
  ex : ∀ t x, mix t (e x) = e (mix t x)
  ey : ∀ t x, mix t (n x) = n (mix t x)
  horizontal : ∀ x, (pts.map (fun t => w (mix t x))).Perm pts
  vertical : ∀ x, (pts.map (fun t => s (mix t x))).Perm pts
  generates : ∀ f : T → Int, (∀ x, f (e x) = f x) → (∀ x, f (n x) = f x) →
    ∀ x, f x = f zero

structure Integral (c : Cell T) where
  val : (T → Int) → (T → Int) → Int
  dx : Int
  dy : Int
  plus : ∀ a b f g, val (fun x => a x + f x) (fun x => b x + g x) =
    val a b + val f g
  constant : ∀ i j, val (fun _ => i) (fun _ => j) = dx*i + dy*j
  closed : ∀ f : T → Int, val (fun x => f (c.e x) - f x)
    (fun x => f (c.n x) - f x) = 0

theorem Integral.move {c : Cell T} (q : Integral c)
    (a b a' b' f : T → Int)
    (ha : ∀ x, a' x = a x + (f (c.e x) - f x))
    (hb : ∀ x, b' x = b x + (f (c.n x) - f x)) :
    q.val a' b' = q.val a b := by
  rw [funext ha, funext hb, q.plus, q.closed, Int.add_zero]

theorem Integral.sum {c : Cell T} (q : Integral c)
    (a b : T → T → Int) (l : List T) :
    q.val (fun x => (l.map (fun t => a t x)).sum)
          (fun x => (l.map (fun t => b t x)).sum) =
      (l.map (fun t => q.val (a t) (b t))).sum := by
  induction l with
  | nil => simp [q.constant]
  | cons x l ih => simp only [List.map_cons, List.sum_cons, q.plus, ih]

private theorem sumPerm {l r : List Int} (p : l.Perm r) : l.sum = r.sum := by
  induction p with
  | nil => rfl
  | cons _ _ ih => simp only [List.sum_cons, ih]
  | swap => simp only [List.sum_cons]; omega
  | trans _ _ ih ig => exact ih.trans ig

theorem crossing {c : Cell T} (q : Integral c) (H V : T → Int)
    (bal : ∀ x, H x - H (c.w x) + (V x - V (c.s x)) = 0)
    (off : q.val (fun x => V (c.s x)) (fun x => -H (c.w x)) = 0) :
    (c.pts.map H).sum * q.dy - (c.pts.map V).sum * q.dx = 0 := by
  let a := fun t x => V (c.s (c.mix t x))
  let b := fun t x => -H (c.w (c.mix t x))
  let I := fun t => q.val (a t) (b t)
  have eq : ∀ t, I t = I c.zero := by
    apply c.generates
    · intro t
      apply q.move (a t) (b t) (a (c.e t)) (b (c.e t)) (a t)
      · intro x
        simp only [a, c.xe, c.ex]
        omega
      · intro x
        have h := bal (c.mix t x)
        simp only [a, b, c.xe, c.ey, c.we, c.sn]
        omega
    · intro t
      apply q.move (a t) (b t) (a (c.n t)) (b (c.n t)) (b t)
      · intro x
        have h := bal (c.mix t x)
        simp only [a, b, c.ye, c.ex, c.sn, c.we]
        omega
      · intro x
        simp only [b, c.ye, c.ey]
        omega
  have vanish : ∀ t, I t = 0 := by
    intro t
    rw [eq]
    simpa only [I, a, b, c.base] using off
  have va : ∀ x, (c.pts.map (fun t => a t x)).sum = (c.pts.map V).sum := by
    intro x
    simpa only [List.map_map, Function.comp_def, a] using sumPerm ((c.vertical x).map V)
  have vb : ∀ x, (c.pts.map (fun t => b t x)).sum = -(c.pts.map H).sum := by
    intro x
    have h := sumPerm ((c.horizontal x).map (fun u => -H u))
    simp only [List.map_map, Function.comp_def] at h
    refine h.trans ?_
    induction c.pts with
    | nil => simp
    | cons y l ih => simp only [List.map_cons, List.sum_cons, ih]; omega
  have r := q.sum a b c.pts
  rw [funext va, funext vb, q.constant] at r
  have z : ∀ l : List T, (l.map I).sum = 0 := by
    intro l
    induction l with
    | nil => rfl
    | cons y l ih => simp only [List.map_cons, List.sum_cons, vanish, ih, Int.add_zero]
  have h := r.trans (z c.pts)
  rw [Int.mul_neg, Int.mul_comm q.dx, Int.mul_comm q.dy] at h
  omega
end GridPop
#print axioms GridPop.Integral.move
#print axioms GridPop.Integral.sum
#print axioms GridPop.crossing
