import CPUArith
import RegisterFlagWordSpec

namespace MarbleCore.CPUArith
open MarbleCore.RegisterFlagWord

/-- The actual traversing operand is the updated B register. -/
theorem add_value8 (a b : Operand) :
    value 8 (resultOperand 8 .add a b false) = (value 8 a + value 8 b)%256 := by
  have h := addition 8 a b false
  have r := value_bound 8 (resultOperand 8 .add a b false)
  have ha := value_bound 8 a
  have hb := value_bound 8 b
  cases hf : finalFlag 8 .add a b false <;> simp only [hf,Bool.toNat_false,Bool.toNat_true] at h <;> omega

theorem sub_value8 (a b : Operand) :
    value 8 (resultOperand 8 .sub a b false) = (value 8 b+256-value 8 a)%256 := by
  have h := subtraction 8 a b false
  have r := value_bound 8 (resultOperand 8 .sub a b false)
  have ha := value_bound 8 a
  have hb := value_bound 8 b
  cases hf : finalFlag 8 .sub a b false <;> simp only [hf,Bool.toNat_false,Bool.toNat_true] at h <;> omega

#print axioms add_value8
#print axioms sub_value8
end MarbleCore.CPUArith
