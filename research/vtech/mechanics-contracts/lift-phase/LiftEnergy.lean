import Std

/-! Exact discrete energy ledger, conditional on an implementation's
physical energy balance. The unit can be a common exact energy quantum.
This does not derive the laws of a contact solver or a motor model. -/
namespace UMC.Mechanics.Energy

/-- Count all nonnegative energy inside the chosen system boundary, not
only the marble's height. External work and irreversible losses are
separate quantities. No concealed external work is allowed. -/
structure Balance where
  before : Nat
  after : Nat
  supplied : Nat
  lost : Nat
  law : before + supplied = after + lost

inductive Ledger : Nat → Nat → Nat → Nat → Nat → Prop
  | empty (initial) : Ledger initial initial 0 0 0
  | next {middle finish work loss n} (b : Balance)
      (h : b.after = middle) (tail : Ledger middle finish work loss n) :
      Ledger b.before finish (b.supplied + work) (b.lost + loss) (n+1)

theorem ledger_balance {a b w d n : Nat} (h : Ledger a b w d n) :
    a + w = b + d := by
  induction h with
  | empty => omega
  | next s hs tail ih =>
    have e := s.law
    omega

/-- Same stored energy after a complete cycle implies supplied work equals
loss, not total gravitational rise. -/
theorem cycle_work_eq_loss {a w d n : Nat} (h : Ledger a a w d n) : w = d := by
  have := ledger_balance h
  omega

theorem no_supply_bounded_loss {a b d n : Nat}
    (h : Ledger a b 0 d n) : d ≤ a := by
  have := ledger_balance h
  omega

theorem finite_passive_budget {a b d n ε : Nat}
    (h : Ledger a b 0 d n) (hd : n * ε ≤ d) (positive : 0 < ε) :
    n ≤ a := by
  have hd' := no_supply_bounded_loss h
  have hm : n * 1 ≤ n * ε := Nat.mul_le_mul_left n positive
  omega

/-- A positive observed height increment is not in general an electrical
work lower bound. It becomes a lower bound on nonnegative mechanical work
only if all other stored energy has not decreased over that lift. -/
theorem lift_bound {g rise other other' w loss : Nat}
    (balance : g + other + w = g + rise + other' + loss)
    (stored : other ≤ other') : rise ≤ w := by omega

/-- For bounded possible decrease of other energy, obtain a weaker bound. -/
theorem lift_bound_with_drawdown {g rise other other' w loss draw : Nat}
    (balance : g + other + w = g + rise + other' + loss)
    (stored : other ≤ other' + draw) : rise ≤ w + draw := by omega

theorem height_alone_not_work :
    ∃ g rise other other' work loss : Nat,
      g + other + work = g + rise + other' + loss ∧
      rise = 2943 ∧ work = 0 ∧ rise > work := by
  exact ⟨0,2943,2943,0,0,0,rfl,rfl,rfl,by decide⟩

/-- Source-model nominal mass 5 g, gravity 981 cm/s² and port rise 6 cm.
Their product is in ergs, ten ergs per microjoule. Equal center offsets
are required. This is a gravitational difference, not electrical work. -/
theorem nominal_ferry_height_energy : (5*981*6 : Nat) = 10*2943 := by decide

/-- The previous source two-bit counter audit has four 6 cm lift rises per
lap. Under the nondecreasing-other-energy hypothesis on every lift, this
is a lower bound in microjoules on nonregenerative supplied lift work.
No assertion that the existing fixture satisfies that hypothesis. -/
theorem four_lift_conditional_bound {w₁ w₂ w₃ w₄ : Nat}
    (a : 2943 ≤ w₁) (b : 2943 ≤ w₂) (c : 2943 ≤ w₃) (d : 2943 ≤ w₄) :
    11772 ≤ w₁+w₂+w₃+w₄ := by omega

#print axioms ledger_balance
#print axioms cycle_work_eq_loss
#print axioms no_supply_bounded_loss
#print axioms finite_passive_budget
#print axioms lift_bound
#print axioms lift_bound_with_drawdown
#print axioms height_alone_not_work
#print axioms nominal_ferry_height_energy
#print axioms four_lift_conditional_bound
end UMC.Mechanics.Energy
