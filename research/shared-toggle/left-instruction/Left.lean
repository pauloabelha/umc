import Phase3
namespace MinskyParity
open S

/-- In left orientation, A represents the right of the current head and B
    the left. The moved-to bit is the low bit of the old left stack. -/
def decodeLeftMove (left right written : Nat) : Nat × Nat × Nat :=
  (left / 2, 2*right + written, left % 2)

theorem leftZeroEven (k right : Nat) :
    let (l', r', bit) := decodeLeftMove (2*k) right 0
    bit = 0 ∧ SafeRun (5*right+4*k+6)
      (A :: a :: (pairs a right ++ B :: b :: pairs b (2*k)))
      (A0 :: a0 :: (pairs a0 r' ++ B0 :: b0 :: pairs b0 l')) := by
  dsimp [decodeLeftMove]
  have h : 2*k/2=k := by omega
  rw [h, Nat.add_zero]
  exact ⟨by omega, fullWriteRightEven right k⟩

theorem leftZeroOdd (k right : Nat) :
    let (l', r', bit) := decodeLeftMove (2*k+1) right 0
    bit = 1 ∧ SafeRun (5*right+4*k+7)
      (A :: a :: (pairs a right ++ B :: b :: pairs b (2*k+1)))
      (A1 :: a1 :: (pairs a1 r' ++ B1 :: b1 :: pairs b1 l')) := by
  dsimp [decodeLeftMove]
  have h : (2*k+1)/2=k := by omega
  rw [h, Nat.add_zero]
  exact ⟨by omega, fullWriteRightOdd right k⟩
#print axioms leftZeroEven
#print axioms leftZeroOdd
end MinskyParity
