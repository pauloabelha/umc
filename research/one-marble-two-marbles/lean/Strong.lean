import Wire
import Machine

/-!
A cyclic alternative to a first-arrival limiter. Each return processor
performs a shifted division by m+1, where m is the number of clauses.
The carried remainder is one bit, recording whether any later layer
contains an error. No gate has a transient.
-/
namespace Strong
open Dilate
variable (S : System)

def ceil (x : Nat) := (x + S.clauses.length) / (S.clauses.length+1)
def charge (n i : Nat) :=
  S.clauses.length * (X S.d 1 n i + X S.d 2 n i + X S.d 3 n i)
def flag (n i : Nat) := ((List.range (n+1)).any fun j =>
  decide (i ≤ j ∧ errors S n j ≠ 0)).toNat

def inbox (n i : Nat) :=
  layer S n i + S.clauses.length * charge S n i +
    (charge S n (i+1) + flag S n (i+1))

def output (n : Nat) :=
  (ceil S (inbox S n 0) + correction S n) / (3 * S.clauses.length + 1)

theorem unary_ceil : Unary (ceil S) := unary_floor (Nat.lt_succ_self _)

theorem ceil_mono {x y : Nat} (h : x ≤ y) : ceil S x ≤ ceil S y :=
  Nat.div_le_div_right (Nat.add_le_add_right h _)

theorem ceil_zero : ceil S 0 = 0 := (unary_ceil S).1

theorem flag_bit (n i : Nat) : flag S n i ≤ 1 := Bool.toNat_le _

theorem flag_zero (n i : Nat) :
    flag S n i = 0 ↔ ∀ j, i ≤ j → errors S n j = 0 := by
  unfold flag
  rw [Bool.toNat_eq_zero,Bool.eq_false_iff,Ne,List.any_eq_true]
  simp only [List.mem_range,decide_eq_true_eq]
  constructor
  · intro no j hi
    by_cases e : j < n+1
    · exact Classical.byContradiction (fun h => no ⟨j,e,hi,h⟩)
    · exact errors_vanish S (by omega)
  · rintro h ⟨j,_,hi,bad⟩
    exact bad (h j hi)

theorem charge_zero {n i : Nat} (h : n ≤ i) : charge S n i = 0 := by
  simp [charge,X_vanish S.base (r:=1) (by decide) h, X_vanish S.base (r:=2) (by decide) h,
    X_vanish S.base (r:=3) (by decide) h]

theorem inbox_zero {n i : Nat} (h : n ≤ i) : inbox S n i = 0 := by
  have f := (flag_zero S n (i+1)).mpr (fun j h' => errors_vanish S (by omega))
  simp [inbox,layer_vanish S h,charge_zero S h,charge_zero S (Nat.le_succ_of_le h),f]

theorem flag_step (n i : Nat) :
    flag S n i = 0 ↔ errors S n i + flag S n (i+1) = 0 := by
  rw [flag_zero,Nat.add_eq_zero,flag_zero]
  constructor
  · exact fun h => ⟨h i (Nat.le_refl _),fun j h' => h j (by omega)⟩
  · rintro ⟨h,q⟩ j hj
    by_cases e : j=i
    · exact e.symm ▸ h
    · exact q j (by omega)

theorem errors_bound (n i : Nat) : errors S n i ≤ S.clauses.length := by
  unfold errors
  induction S.clauses with
  | nil => exact Nat.le_refl _
  | cons c cs ih =>
    have h : violation c n i ≤ 1 := by
      unfold violation
      split
      · exact Nat.zero_le _
      · exact Bool.toNat_le _
    simp only [List.map_cons,List.sum_cons,List.length_cons]
    omega

theorem charge_step (n i : Nat) :
    layer S n i + charge S n (i+1) = charge S n i + errors S n i := by
  have a : baseline S.d n i +
      (X S.d 1 n (i+1) + X S.d 2 n (i+1) + X S.d 3 n (i+1)) =
      X S.d 1 n i + X S.d 2 n i + X S.d 3 n i := by
    have h1 := Nat.div_le_self (X S.d 1 n i) (S.d^1)
    have h2 := Nat.div_le_self (X S.d 2 n i) (S.d^2)
    have h3 := Nat.div_le_self (X S.d 3 n i) (S.d^3)
    simp only [baseline,A,X_succ]
    omega
  rw [layer_eq,charge,charge,Nat.add_right_comm,← Nat.mul_add,a]

theorem limited (n i : Nat) :
    ceil S (errors S n i + flag S n (i+1)) = flag S n i := by
  have a := flag_step S n i
  have b := errors_bound S n i
  have c := flag_bit S n (i+1)
  have e := flag_bit S n i
  by_cases h : flag S n i = 0
  · rw [a.mp h,ceil_zero,h]
  · rw [show flag S n i = 1 by omega]
    unfold ceil
    exact Nat.div_eq_of_lt_le (by omega) (by omega)

theorem aggregate (n i : Nat) :
    ceil S (inbox S n i) = charge S n i + flag S n i := by
  have e : inbox S n i + S.clauses.length =
      (S.clauses.length+1)*charge S n i +
      (errors S n i + flag S n (i+1) + S.clauses.length) := by
    have t := charge_step S n i
    rw [inbox,Nat.add_mul,Nat.one_mul]
    omega
  rw [ceil,e,Nat.mul_add_div (Nat.succ_pos _)]
  exact congrArg (charge S n i + ·) (limited S n i)

theorem inbox_eq (n i : Nat) :
    inbox S n i = layer S n i + S.clauses.length * (S.clauses.length *
      (X S.d 1 n i + X S.d 2 n i + X S.d 3 n i)) + ceil S (inbox S n (i+1)) := by
  rw [aggregate]; rfl

theorem flag_valid (n : Nat) :
    Valid S n ↔ flag S n 0 + (S.rootBad (digit S.d n 1)).toNat = 0 := by
  rw [valid_iff,Nat.add_eq_zero,Nat.add_eq_zero,total_zero_iff,flag_zero]
  apply and_congr_left
  intro _
  constructor
  · intro h j _
    by_cases hj : j<n+1
    · exact h _ hj
    · exact errors_vanish S (by omega)
  · exact fun h j _ => h j (Nat.zero_le _)

theorem effective (n : Nat) :
    ceil S (inbox S n 0) + correction S n + 1 =
      (3*S.clauses.length+1)*n +
        (flag S n 0 + (S.rootBad (digit S.d n 1)).toNat) := by
  have h : correction S n + 1 = n + (S.rootBad (digit S.d n 1)).toNat := by
    unfold correction
    apply Nat.sub_add_cancel
    by_cases e : n=0
    · simp [e,digit,S.root0]
    · omega
  have f : charge S n 0 = 3*S.clauses.length*n := by
    simp only [charge,X_zero,Nat.mul_add,Nat.mul_assoc]
    omega
  rw [aggregate,f,Nat.add_mul,Nat.one_mul]
  omega

theorem tight (n : Nat) :
    output S n ≤ n ∧ n ≤ output S n + 1 ∧ (output S n < n ↔ Valid S n) := by
  have a := effective S n
  have e := flag_bit S n 0
  have b := Bool.toNat_le (S.rootBad (digit S.d n 1))
  have bound : flag S n 0 ≤ S.clauses.length := by
    by_cases h : S.clauses.length=0
    · have f := (flag_zero S n 0).mpr (fun j _ => Nat.eq_zero_of_le_zero (by
        have := errors_bound S n j; omega))
      omega
    · omega
  have pos : 0 < 3*S.clauses.length+1 := Nat.succ_pos _
  unfold output
  rw [Nat.div_le_iff_le_mul pos,Nat.div_lt_iff_lt_mul pos,flag_valid,
    Nat.mul_comm n]
  refine ⟨by omega,?_,by omega⟩
  cases n with
  | zero => exact Nat.zero_le _
  | succ n =>
    rw [Nat.succ_le_succ_iff,Nat.le_div_iff_mul_le pos,Nat.mul_comm n]
    rw [Nat.mul_succ] at a
    omega

theorem identity : (∀ n, output S n = n) ↔ ¬Production.Drains (Production.graph S) := by
  rw [Production.reduction]
  constructor
  · rintro h ⟨n,v⟩
    have := (tight S n).2.2.mpr v
    rw [h] at this
    omega
  · intro h n
    exact Nat.le_antisymm (tight S n).1
      (Nat.le_of_not_gt fun lt => h ⟨n,(tight S n).2.2.mp lt⟩)

theorem machine {Q G : Type} [DecidableEq Q] [DecidableEq G] (M : Machine.TM Q G) :
    (∀ n, output (Machine.compile M) n = n) ↔ ¬Machine.Halts M := by
  rw [identity,Machine.reduction]

#print axioms inbox_eq
#print axioms tight
#print axioms machine
end Strong
