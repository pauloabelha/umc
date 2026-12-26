import Std
/-! Exact point-impulse geometry for a sphere in an outward/vertical plane.
The ledger uses linear momentum p and angular momentum h about the
centre. Radius r and offsets x,y share units. An actual solver must
justify the supplied contact positions and impulses. -/
namespace UMC.Mechanics.RollingBudget

def ledger (r p h : Int) : Int := r*p-h

def torque (x y jx jy : Int) : Int := x*jy-y*jx

/-- The moment of a point impulse about the centre. -/
theorem ledger_delta (r p h x y jx jy : Int) :
    ledger r (p+jx) (h+torque x y jx jy) - ledger r p h =
      (r+y)*jx-x*jy := by
  simp only [ledger, torque, Int.mul_add, Int.add_mul]
  omega

/-- For a bottom contact, arbitrary tangential impulse cancels exactly;
no Coulomb coefficient or no-overshoot assumption is needed. -/
theorem bottom_invariant (r p h jx jy : Int) :
    ledger r (p+jx) (h+torque 0 (-r) jx jy) = ledger r p h := by
  have e := ledger_delta r p h 0 (-r) jx jy
  simp at e
  omega

/-- An off-centre floor contact or cheek produces a residual. -/
theorem contact_cost (r p h x y jx jy : Int) :
    (ledger r (p+jx) (h+torque x y jx jy) - ledger r p h).natAbs ≤
      (r+y).natAbs*jx.natAbs + x.natAbs*jy.natAbs := by
  rw [ledger_delta]
  simpa only [Int.natAbs_mul] using Int.natAbs_sub_le ((r+y)*jx) (x*jy)

/-- A measured or certified rectangle for the contact position and impulse
bounds the adverse ledger change; the rectangular envelope may be loose. -/
theorem rectangle_cost (r p h x y jx jy : Int) (a b j k : Nat)
    (hx : x.natAbs ≤ a) (hy : (r+y).natAbs ≤ b)
    (hj : jx.natAbs ≤ j) (hk : jy.natAbs ≤ k) :
    (ledger r (p+jx) (h+torque x y jx jy) - ledger r p h).natAbs ≤ b*j+a*k := by
  have t := contact_cost r p h x y jx jy
  have h1 := Nat.mul_le_mul hy hj
  have h2 := Nat.mul_le_mul hx hk
  omega

/-- Exact finite prefix ledger budget including unmodeled adverse effects. -/
inductive Run : Int → Int → Nat → Prop
  | nil (p : Int) : Run p p 0
  | cons {p q z : Int} {a b : Nat}
      (step : p-(a:Int) ≤ q) (tail : Run q z b) : Run p z (a+b)

theorem run_lower {p q : Int} {c : Nat} (run : Run p q c) :
    p-(c:Int) ≤ q := by
  induction run with
  | nil => omega
  | cons step tail ih => omega

/-- With u=-r*omega_z and v outward, the solid-sphere rolling ledger
is proportional to 5v+2u = 7v-2(v-u). A lower bound on the ledger alone
does not bound translation unless the slip is bounded too. -/
def scaledSpeedLedger (v u : Int) : Int := 5*v+2*u

theorem speed_slip_identity (v u : Int) :
    scaledSpeedLedger v u = 7*v-2*(v-u) := by
  simp [scaledSpeedLedger]
  omega

theorem positive_translation {p v u s : Int} {cost : Nat}
    (run : Run p (scaledSpeedLedger v u) cost)
    (slipLower : -s ≤ v-u) (margin : (cost:Int)+2*s < p) :
    0 < v := by
  have hl := run_lower run
  have hi := speed_slip_identity v u
  omega

theorem positive_prefix {p v u z s : Int} {a b : Nat}
    (pre : Run p (scaledSpeedLedger v u) a)
    (_suffix : Run (scaledSpeedLedger v u) z b)
    (slipLower : -s ≤ v-u) (margin : (a+b:Int)+2*s < p) :
    0 < v := by
  exact positive_translation pre slipLower (by omega)

/-- A positive ledger without a lower slip bound permits backwards translation. -/
theorem spin_counterexample :
    scaledSpeedLedger (-1) 4 > 0 ∧ (-1:Int) < 0 := by decide

/-- The sign of the vertical impulse matters at lateral contact offsets;
a bottom impulse with the same jx cannot be substituted. -/
theorem cheek_counterexample :
    ledger 10 2 0 = 20 ∧
    ledger 10 (2+0) (0+torque 10 0 0 3) = -10 := by decide

#print axioms ledger_delta
#print axioms bottom_invariant
#print axioms contact_cost
#print axioms rectangle_cost
#print axioms run_lower
#print axioms speed_slip_identity
#print axioms positive_translation
#print axioms positive_prefix
#print axioms spin_counterexample
#print axioms cheek_counterexample
end UMC.Mechanics.RollingBudget
