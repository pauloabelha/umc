import RegisterFlagWord
namespace MarbleCore.RegisterFlagWord

/-- Comparison modes do not alter either operand. The active control
    rail contains the only result; no host reads or computes a flag. -/
theorem compare_preserves (n : Nat) (m : Mode) (a b : Operand) (c : Bool)
    (hm : m = .cmp ∨ m = .eq) (i : Nat) (hi : i < n) :
    resultOperand n m a b c i = b i := by
  induction n generalizing a b c i with
  | zero => omega
  | succ n ih =>
    cases i with
    | zero => rcases hm with rfl|rfl <;> rfl
    | succ i => exact ih (shift a) (shift b) (flag m (a 0) (b 0) c) i (by omega)

theorem value_bound (n : Nat) (a : Operand) : value n a < 2^n := by
  induction n generalizing a with
  | zero => simp [value]
  | succ n ih =>
    have h := ih (shift a)
    rw [Nat.pow_succ]
    change (a 0).toNat+2*value n (shift a) < 2^n*2
    cases ha : a 0 <;> simp <;> omega

theorem compare_flag (n : Nat) (a b : Operand) (c : Bool) :
    finalFlag n .cmp a b c = finalFlag n .sub a b c := by
  induction n generalizing a b c with
  | zero => rfl
  | succ n ih =>
    exact ih (shift a) (shift b) (flag .cmp (a 0) (b 0) c)

theorem unsigned_less (n : Nat) (a b : Operand) (c : Bool) :
    finalFlag n .cmp a b c = true ↔ value n b < value n a+c.toNat := by
  rw [compare_flag]
  have h := subtraction n a b c
  have bd := value_bound n (resultOperand n .sub a b c)
  cases hflag : finalFlag n .sub a b c <;> simp [hflag] at h ⊢ <;> omega

theorem equality_flag (n : Nat) (a b : Operand) (c : Bool) :
    finalFlag n .eq a b c = true ↔ c = true ∧ ∀ i, i < n → a i = b i := by
  induction n generalizing a b c with
  | zero => simp [finalFlag]
  | succ n ih =>
    change finalFlag n .eq (shift a) (shift b) (c && (a 0 == b 0)) = true ↔ _
    rw [ih]
    simp only [Bool.and_eq_true,beq_iff_eq]
    constructor
    · rintro ⟨⟨hc,hzero⟩,rest⟩
      refine ⟨hc,?_⟩
      intro i hi
      cases i with
      | zero => exact hzero
      | succ i => exact rest i (by omega)
    · rintro ⟨hc,h⟩
      exact ⟨⟨hc,h 0 (by omega)⟩,fun i hi => h (i+1) (by omega)⟩

/-- A left shift is an actual bit transfer, with carry-out exactly the
    old most-significant bit. The input flag is the low fill bit. -/
theorem shift_left_value (n : Nat) (a b : Operand) (c : Bool) :
    value n (resultOperand n .shl a b c) + 2^n*(finalFlag n .shl a b c).toNat =
    2*value n b+c.toNat := by
  induction n generalizing a b c with
  | zero => simp [value,finalFlag]
  | succ n ih =>
    have h := ih (shift a) (shift b) (b 0)
    change c.toNat+2*value n (resultOperand n .shl (shift a) (shift b) (b 0)) +
      2^(n+1)*(finalFlag n .shl (shift a) (shift b) (b 0)).toNat =
      2*((b 0).toNat+2*value n (shift b))+c.toNat
    rw [Nat.pow_succ,Nat.mul_comm (2^n) 2,Nat.mul_assoc]
    omega

/-- The right shift receives its fill bit from the top; the low bit is
    delivered by the genuine outgoing terminal instead of discarded. -/
theorem shift_right_value (n : Nat) (b : Operand) (c : Bool) :
    2*value n (rightResult n b c)+(rightFlag n b c).toNat =
    value n b+2^n*c.toNat := by
  induction n generalizing b c with
  | zero => simp [value,rightFlag]
  | succ n ih =>
    have h := ih (shift b) c
    change 2*((rightFlag n (shift b) c).toNat+2*value n (rightResult n (shift b) c))+(b 0).toNat =
      (b 0).toNat+2*value n (shift b)+2^(n+1)*c.toNat
    rw [Nat.pow_succ,Nat.mul_comm (2^n) 2,Nat.mul_assoc]
    omega

#print axioms compare_preserves
#print axioms unsigned_less
#print axioms equality_flag
#print axioms shift_left_value
#print axioms shift_right_value
end MarbleCore.RegisterFlagWord
