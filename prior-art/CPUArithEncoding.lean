import CPUArithCanonical

namespace MarbleCore.CPUArith
open PriorArt Certificate Common RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.RegisterFlagWord

theorem shift_operand (x : Nat) :
    shift (operandFrom x)=operandFrom (x/2) := by
  funext i
  simp only [shift,operandFrom,MarbleCore.Marbly8Checked.bit,Nat.div_div_eq_div_mul,Nat.pow_succ]
  rw [Nat.mul_comm 2]

theorem value_operand (n x : Nat) : value n (operandFrom x)=x%2^n := by
  induction n generalizing x with
  | zero => simp [value,Nat.mod_one]
  | succ n ih =>
    simp only [value,shift_operand,bit_bool,MarbleCore.Marbly8Checked.bit,Nat.pow_zero,Nat.div_one,ih,Nat.pow_succ]
    rw [Nat.mul_comm (2^n) 2, Nat.mod_mul]

theorem value_cut_digit (n : Nat) (a : Operand) (i : Nat) (hi : i<n) :
    operandFrom (value n a) i=a i := by
  induction n generalizing a i with
  | zero => omega
  | succ n ih =>
    cases i with
    | zero =>
      unfold operandFrom MarbleCore.Marbly8Checked.bit
      simp only [value,Nat.pow_zero,Nat.div_one,Nat.add_mul_mod_self_left]
      cases a 0 <;> rfl
    | succ i =>
      have div : value (n+1) a / 2=value n (shift a) := by
        simp only [value,Nat.add_mul_div_left _ _ (by decide : 0<2)]
        have h := Nat.div_eq_of_lt (Bool.toNat_lt (a 0))
        simp [h]
      have eq : operandFrom (value (n+1) a) (i+1)=operandFrom (value n (shift a)) i := by
        simp only [operandFrom,MarbleCore.Marbly8Checked.bit,Nat.pow_succ,←div,Nat.div_div_eq_div_mul]
        rw [Nat.mul_comm 2]
      rw [eq,ih (shift a) i (by omega)]
      rfl

theorem load_congr (n : Nat) (a b a' b' : Operand)
    (ha : ∀ i<n, a i=a' i) (hb : ∀ i<n, b i=b' i) :
    load n a b=load n a' b' := by
  induction n generalizing a b a' b' with
  | zero => rfl
  | succ n ih =>
    have ha0 := ha 0 (by omega)
    have hb0 := hb 0 (by omega)
    simp only [load,ha0,hb0]
    rw [ih (shift a) (shift b) (shift a') (shift b') (by intro i hi; exact ha (i+1) (by omega))
      (by intro i hi; exact hb (i+1) (by omega))]

theorem result_word_encoding (sub : Bool) (a b : Nat)
    (ha : a<256) (hb : b<256) :
    load 8 (operandFrom a) (resultOperand 8 (arithMode sub) (operandFrom a) (operandFrom b) false)=
      load 8 (operandFrom a) (operandFrom (if sub then (b+256-a)%256 else (a+b)%256)) := by
  have av : value 8 (operandFrom a)=a := by rw [value_operand]; exact Nat.mod_eq_of_lt ha
  have bv : value 8 (operandFrom b)=b := by rw [value_operand]; exact Nat.mod_eq_of_lt hb
  let result := resultOperand 8 (arithMode sub) (operandFrom a) (operandFrom b) false
  have eq : value 8 result=(if sub then (b+256-a)%256 else (a+b)%256) := by
    cases sub
    · simpa [result,arithMode,av,bv] using add_value8 (operandFrom a) (operandFrom b)
    · simpa [result,arithMode,av,bv] using sub_value8 (operandFrom a) (operandFrom b)
  apply load_congr 8 _ _ _ _ (by intro; simp)
  intro i hi
  rw [←eq]
  exact (value_cut_digit 8 result i hi).symm

#print axioms value_operand
#print axioms value_cut_digit
#print axioms result_word_encoding
end MarbleCore.CPUArith
