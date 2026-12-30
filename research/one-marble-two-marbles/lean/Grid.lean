import Dilate

/-!
Multiplicatively indexed digit constraints and ordinary grid constraints.
The encoding uses i = 2^x 3^y and sends every index outside that component
to zero. Distinct coordinates have distinct indices. Neither multiplying
by 2 nor multiplying by 3 can bring an outside index into the component.
-/
namespace Dilate

def Grid (S : System) : Prop :=
  ∃ f : Nat → Nat → Nat, (∀ x y, f x y < S.d) ∧
    (∃ k, ∀ x y, k ≤ x ∨ k ≤ y → f x y = 0) ∧
    S.rootBad (f 0 0) = false ∧
    ∀ x y, ∀ c ∈ S.clauses, forbidden c (f x y) (f (x+1) y) (f x (y+1)) = false

namespace Radix

def point (x y : Nat) := 2^x * 3^y

theorem origin : point 0 0 = 1 := rfl
theorem pos (x y : Nat) : 0 < point x y :=
  Nat.mul_pos (Nat.pow_pos (by decide)) (Nat.pow_pos (by decide))

theorem east (x y : Nat) : point (x+1) y = 2 * point x y := by
  unfold point
  rw [Nat.pow_succ',Nat.mul_assoc]

theorem south (x y : Nat) : point x (y+1) = 3 * point x y := by
  unfold point
  rw [Nat.pow_succ',Nat.mul_left_comm]

theorem xBound (x y : Nat) : x < point x y :=
  Nat.lt_of_lt_of_le Nat.lt_two_pow_self (Nat.le_mul_of_pos_right _ (Nat.pow_pos (by decide)))

theorem yBound (x y : Nat) : y < point x y :=
  Nat.lt_of_lt_of_le (Nat.lt_pow_self (by decide : 1 < 3)) (Nat.le_mul_of_pos_left _
    (Nat.pow_pos (by decide)))

theorem odd (y : Nat) : 3^y % 2 = 1 := by
  rw [Nat.pow_mod]; simp

theorem notThree (x : Nat) : 2^x % 3 ≠ 0 := by
  induction x with
  | zero => decide
  | succ x h =>
    have le := Nat.mod_lt (2^x) (by decide : 0 < 3)
    rw [Nat.pow_succ,Nat.mul_mod]
    have cases : 2^x % 3 = 1 ∨ 2^x % 3 = 2 := by omega
    rcases cases with e|e <;> rw [e] <;> decide

theorem deEast {i x y : Nat} (h : 2*i = point x y) :
    ∃ u, x = u+1 ∧ i = point u y := by
  cases x with
  | zero =>
    have he := congrArg (fun n => n % 2) h
    simp [point,odd] at he
  | succ x =>
    rw [east] at h
    exact ⟨x,rfl,Nat.mul_left_cancel (by decide) h⟩

theorem deSouth {i x y : Nat} (h : 3*i = point x y) :
    ∃ v, y = v+1 ∧ i = point x v := by
  cases y with
  | zero =>
    have he := congrArg (fun n => n % 3) h
    simp [point] at he
    exact False.elim (notThree x he.symm)
  | succ y =>
    rw [south] at h
    exact ⟨y,rfl,Nat.mul_left_cancel (by decide) h⟩

theorem point_inj {x y u v : Nat} (h : point x y = point u v) : x=u ∧ y=v := by
  induction x generalizing u with
  | zero =>
    cases u with
    | zero =>
      simp only [point,Nat.pow_zero,Nat.one_mul] at h
      exact ⟨rfl,Nat.le_antisymm
        ((Nat.pow_le_pow_iff_right (by decide : 1 < 3)).mp (Nat.le_of_eq h))
        ((Nat.pow_le_pow_iff_right (by decide : 1 < 3)).mp (Nat.le_of_eq h.symm))⟩
    | succ u =>
      rw [east] at h
      obtain ⟨_,a,_⟩ := deEast h.symm
      omega
  | succ x ih =>
    rw [east] at h
    obtain ⟨u',a,b⟩ := deEast h
    obtain ⟨e,f⟩ := ih b
    exact ⟨by omega,f⟩

/-- Every finite digit word can be realised by a natural number. -/
def encode (d : Nat) : Nat → (Nat → Nat) → Nat
  | 0, _ => 0
  | k+1, f => f 0 + d * encode d k (fun i => f (i+1))

theorem decode {d : Nat} (hd : 2 ≤ d) (k : Nat) (f : Nat → Nat)
    (bounds : ∀ i, f i < d) (support : ∀ i, k ≤ i → f i = 0) :
    ∀ i, digit d (encode d k f) i = f i := by
  induction k generalizing f with
  | zero =>
    intro i
    simp [encode,digit,support i (Nat.zero_le _)]
  | succ k ih =>
    intro i
    cases i with
    | zero =>
      simp [digit,encode,Nat.add_mul_mod_self_left,Nat.mod_eq_of_lt (bounds 0)]
    | succ i =>
      rw [digit,Nat.pow_succ',← Nat.div_div_eq_div_mul,encode,
        Nat.add_mul_div_left _ _ (by omega),Nat.div_eq_of_lt (bounds 0),Nat.zero_add]
      exact ih (fun j => f (j+1)) (fun j => bounds _) (fun j h => support _ (by omega)) i

def indexed (i : Nat) := ∃ x y, point x y = i

theorem outside {i : Nat} (h : ¬indexed i) : ¬indexed (2*i) ∧ ¬indexed (3*i) := by
  constructor
  · rintro ⟨x,y,e⟩
    obtain ⟨u,_,f⟩ := deEast e.symm
    exact h ⟨u,y,f.symm⟩
  · rintro ⟨x,y,e⟩
    obtain ⟨v,_,f⟩ := deSouth e.symm
    exact h ⟨x,v,f.symm⟩

theorem flatten (f : Nat → Nat → Nat) :
    ∃ g : Nat → Nat, (∀ x y, g (point x y) = f x y) ∧ ∀ i, ¬indexed i → g i = 0 := by
  classical
  let g (i : Nat) := if h : indexed i then f h.choose h.choose_spec.choose else 0
  refine ⟨g,?_,?_⟩
  · intro x y
    have hx : indexed (point x y) := ⟨x,y,rfl⟩
    have e := point_inj hx.choose_spec.choose_spec
    simp only [g,dif_pos hx]
    rw [e.2,e.1]
  · intro i h
    simp [g,h]

end Radix
open Radix

theorem grid_iff (S : System) : Grid S ↔ ∃ n, Valid S n := by
  constructor
  · rintro ⟨f,hf,⟨k,hk⟩,root,tests⟩
    obtain ⟨g,onGrid,offGrid⟩ := flatten f
    have bounds (i : Nat) : g i < S.d := by
      by_cases h : indexed i
      · obtain ⟨x,y,rfl⟩ := h
        rw [onGrid]; exact hf _ _
      · rw [offGrid i h]; exact Nat.lt_of_lt_of_le (by decide) S.base
    have finite (i : Nat) (big : point k k + 1 ≤ i) : g i = 0 := by
      by_cases h : indexed i
      · obtain ⟨x,y,rfl⟩ := h
        rw [onGrid]
        apply hk
        by_cases a : k ≤ x
        · exact Or.inl a
        · right
          by_cases b : k ≤ y
          · exact b
          · have le : point x y ≤ point k k :=
              Nat.mul_le_mul (Nat.pow_le_pow_right (by decide) (by omega))
                (Nat.pow_le_pow_right (by decide) (by omega))
            omega
      · exact offGrid i h
    have e := decode S.base (point k k+1) g bounds finite
    refine ⟨encode S.d (point k k+1) g,?_,?_⟩
    · rw [e,← origin,onGrid]; exact root
    · intro i _ c hc
      rw [e,e,e]
      by_cases h : indexed i
      · obtain ⟨x,y,rfl⟩ := h
        rw [← east,← south,onGrid,onGrid,onGrid]
        exact tests x y c hc
      · rw [offGrid _ h,offGrid _ (outside h).1,offGrid _ (outside h).2]
        exact c.blank
  · rintro ⟨n,root,tests⟩
    refine ⟨fun x y => digit S.d n (point x y), ?_,⟨n,?_⟩,root,?_⟩
    · intro x y
      exact Nat.mod_lt _ (Nat.lt_of_lt_of_le (by decide) S.base)
    · intro x y h
      have := xBound x y
      have := yBound x y
      exact digit_vanish S.base (by omega)
    · intro x y c hc
      simp only [east,south]
      exact tests _ (pos x y) c hc

theorem grid_fixed (S : System) : Grid S ↔ ∃ n, feedback S n = n := by
  simp only [grid_iff,fixed_iff]

#print axioms grid_iff
#print axioms grid_fixed

end Dilate
