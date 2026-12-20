import Std.Tactic

/-! Two local obligations of the source-side port, independent of the board.
The instruction lemmas check a three-slot encoding's effects; they do not
compile a program or model finite capacity. The decoder assumes the output
shape delivered by the published non-erasing FRACTRAN compiler. -/
namespace UMC.MinskyReference

inductive Reg | a | b
  deriving DecidableEq, Repr

structure State where
  pc : Nat
  regs : Reg → Nat

inductive Instr
  | inc (r : Reg)
  | decJump (r : Reg) (positive : Nat)

def write (regs : Reg → Nat) (r : Reg) (n : Nat) : Reg → Nat :=
  fun x => if x = r then n else regs x

def tick (inst : Instr) (s : State) : State :=
  match inst with
  | .inc r => ⟨s.pc + 1, write s.regs r (s.regs r + 1)⟩
  | .decJump r target =>
    if s.regs r = 0 then ⟨s.pc + 1, s.regs⟩
    else ⟨target, write s.regs r (s.regs r - 1)⟩

/-- A trampoline: force the positive exit, restoring both registers. -/
theorem incThenDec (s : State) (r : Reg) (target : Nat) :
    tick (.decJump r target) (tick (.inc r) s) = ⟨target, s.regs⟩ := by
  have restore : write (write s.regs r (s.regs r + 1)) r (s.regs r) = s.regs := by
    funext x
    by_cases h : x = r <;> simp [write, h]
  have armed : write s.regs r (s.regs r + 1) r = s.regs r + 1 := by simp [write]
  simp [tick, armed, restore]

theorem sourceInc (s : State) (r : Reg) (next : Nat) :
    tick (.decJump r next) (tick (.inc r) (tick (.inc r) s)) =
      ⟨next, write s.regs r (s.regs r + 1)⟩ := by
  rw [incThenDec]
  rfl

theorem sourceDecZero (s : State) (r : Reg) (next zeroDest : Nat)
    (h : s.regs r = 0) :
    tick (.decJump r zeroDest) (tick (.inc r) (tick (.decJump r next) s)) =
      ⟨zeroDest, s.regs⟩ := by
  rw [incThenDec]
  simp [tick, h]

theorem sourceDecPositive (s : State) (r : Reg) (next : Nat)
    (h : 0 < s.regs r) :
    tick (.decJump r next) s = ⟨next, write s.regs r (s.regs r - 1)⟩ := by
  simp [tick, Nat.ne_of_gt h]

example : (tick (.decJump .a 99) ⟨4, fun _ => 0⟩).pc = 5 := rfl
example : (tick (.decJump .a 99) ⟨4, fun _ => 1⟩).pc = 99 := rfl

/-- The output decoder on canonical, nonzero register contents. -/
def val7 (n : Nat) : Nat :=
  if h : 0 < n ∧ n % 7 = 0 then 1 + val7 (n / 7) else 0
termination_by n
decreasing_by omega

theorem val7_encoded (j m : Nat) (hj : j % 7 ≠ 0) :
    val7 (j * 7^m) = m := by
  induction m with
  | zero => simp [val7, hj]
  | succ m ih =>
    rw [Nat.pow_succ, ← Nat.mul_assoc, val7]
    have hpos : 0 < j * 7 ^ m := Nat.mul_pos (by omega) (Nat.pow_pos (by decide))
    have h : 0 < j * 7 ^ m * 7 ∧ j * 7 ^ m * 7 % 7 = 0 := by
      simp [Nat.mul_pos hpos]
    rw [dif_pos h, Nat.mul_div_cancel _ (by decide : 0 < 7), ih]
    omega

example : val7 ((5 * 11^2) * 7^3) = 3 := val7_encoded _ _ (by decide)

#print axioms sourceInc
#print axioms sourceDecZero
#print axioms sourceDecPositive
#print axioms val7_encoded
end UMC.MinskyReference
