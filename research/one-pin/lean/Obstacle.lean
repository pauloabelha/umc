import Std

/-!
The least admissible count field on the empty square lattice.
The obstacle is a lower bound at the origin. Only the upper bound on
the resulting heights is imposed, with no restriction at infinity.
-/

namespace Pin

abbrev Field := Int → Int → Nat

/-- The inequality is the unnormalised lattice Laplacian at most three,
written without subtraction of natural numbers. -/
def Admissible (n : Nat) (f : Field) : Prop :=
  n ≤ f 0 0 ∧
  ∀ x y : Int,
    f (x - 1) y + f (x + 1) y + f x (y - 1) + f x (y + 1) ≤
      4 * f x y + 3

theorem constant_admissible (n : Nat) : Admissible n (fun _ _ => n) := by
  constructor
  · exact Nat.le_refl n
  · intro x y
    change n + n + n + n ≤ 4 * n + 3
    omega

private theorem minimum_nat (p : Nat → Prop) (hex : ∃ k, p k) :
    ∃ m, p m ∧ ∀ k, p k → m ≤ k := by
  classical
  obtain ⟨k, hk⟩ := hex
  induction k using Nat.strongRecOn with
  | ind k ih =>
    by_cases h : ∃ j, j < k ∧ p j
    · obtain ⟨j, hj, hp⟩ := h
      exact ih j hj hp
    · refine ⟨k, hk, ?_⟩
      intro j hj
      exact Nat.le_of_not_gt (fun hlt => h ⟨j, hlt, hj⟩)

/-- A separate minimizer is allowed at each site. -/
theorem site_minimum (n : Nat) (x y : Int) :
    ∃ m, (∃ f : Field, Admissible n f ∧ f x y = m) ∧
      ∀ g : Field, Admissible n g → m ≤ g x y := by
  let p := fun k => ∃ f : Field, Admissible n f ∧ f x y = k
  have hp : ∃ k, p k := ⟨n, fun _ _ => n, constant_admissible n, rfl⟩
  obtain ⟨m, hm, hmin⟩ := minimum_nat p hp
  exact ⟨m, hm, fun g hg => hmin (g x y) ⟨g, hg, rfl⟩⟩

noncomputable def U (n : Nat) (x y : Int) : Nat :=
  Classical.choose (site_minimum n x y)

theorem U_least (n : Nat) (g : Field) (hg : Admissible n g) (x y : Int) :
    U n x y ≤ g x y :=
  (Classical.choose_spec (site_minimum n x y)).2 g hg

theorem U_origin (n : Nat) : U n 0 0 = n := by
  obtain ⟨f, hf, hval⟩ := (Classical.choose_spec (site_minimum n 0 0)).1
  change f 0 0 = U n 0 0 at hval
  exact Nat.le_antisymm (U_least n _ (constant_admissible n) 0 0)
    (hval ▸ hf.1)

theorem U_admissible (n : Nat) : Admissible n (U n) := by
  refine ⟨Nat.le_of_eq (U_origin n).symm, ?_⟩
  intro x y
  obtain ⟨f, hf, hval⟩ := (Classical.choose_spec (site_minimum n x y)).1
  change f x y = U n x y at hval
  have h := hf.2 x y
  have h₁ := U_least n f hf (x - 1) y
  have h₂ := U_least n f hf (x + 1) y
  have h₃ := U_least n f hf x (y - 1)
  have h₄ := U_least n f hf x (y + 1)
  omega

theorem least_exists (n : Nat) :
    ∃ f : Field, Admissible n f ∧
      ∀ g : Field, Admissible n g → ∀ x y, f x y ≤ g x y :=
  ⟨U n, U_admissible n, U_least n⟩

/-- The parabola is independent of the vertical coordinate. It is an
admissible competitor at pin n whenever n ≤ j*j. -/
def parabola (j : Nat) (x _y : Int) : Nat :=
  (((j : Int) - x) * ((j : Int) - x)).toNat

private theorem square_nonneg (z : Int) : 0 ≤ z * z := by
  by_cases hz : 0 ≤ z
  · exact Int.mul_nonneg hz hz
  · have h : z ≤ 0 := by omega
    exact Int.mul_nonneg_of_nonpos_of_nonpos h h

theorem parabola_admissible (n j : Nat) (h : n ≤ j*j) :
    Admissible n (parabola j) := by
  constructor
  · unfold parabola
    rw [Int.sub_zero, ← Int.natCast_mul, Int.toNat_natCast]
    exact h
  · intro x y
    let z := (j : Int) - x
    have hc : (z+1)*(z+1) + (z-1)*(z-1) + z*z + z*z = 4*(z*z) + 2 := by
      simp only [Int.sub_mul, Int.mul_sub, Int.add_mul, Int.mul_add,
        Int.mul_one, Int.one_mul]
      omega
    have h₁ : (j : Int) - (x-1) = z+1 := by unfold z; omega
    have h₂ : (j : Int) - (x+1) = z-1 := by unfold z; omega
    unfold parabola
    rw [h₁, h₂]
    have ha := square_nonneg (z+1)
    have hb := square_nonneg (z-1)
    have hd := square_nonneg z
    change ((z+1)*(z+1)).toNat + ((z-1)*(z-1)).toNat +
      (z*z).toNat + (z*z).toNat ≤ 4 * (z*z).toNat + 3
    omega

theorem square_bound (n j : Nat) (h : 0 < U n (j:Int) 0) : j*j < n := by
  apply Nat.lt_of_not_ge
  intro hnj
  have hg := U_least n _ (parabola_admissible n j hnj) (j : Int) 0
  have hz : parabola j (j : Int) 0 = 0 := by simp [parabola]
  omega

theorem axis_unbounded (j : Nat) :
    ∀ k : Nat, ∃ n : Nat, k ≤ U n (j : Int) 0 := by
  induction j with
  | zero =>
    intro k
    exact ⟨k, Nat.le_of_eq (U_origin k).symm⟩
  | succ j ih =>
    intro k
    obtain ⟨n, hn⟩ := ih (4*k+3)
    have h := (U_admissible n).2 (j.succ : Int) 0
    have hp : (j.succ : Int) - 1 = (j : Int) := by omega
    rw [hp] at h
    refine ⟨n, ?_⟩
    change k ≤ U n (j.succ : Int) 0
    omega

theorem axis_hit (j : Nat) : ∃ n : Nat, 0 < U n (j:Int) 0 :=
  axis_unbounded j 1

end Pin
