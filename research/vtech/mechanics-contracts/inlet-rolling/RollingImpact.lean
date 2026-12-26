import Std

/-! Exact cross-multiplied algebra of the ideal single-contact sphere
impact and rolling model. Momentum variables are nonnegative scaled
integers; the real Newton-Coulomb derivation and numerical model comparison
are documented separately. No general contact solver or ODE theorem. -/
namespace UMC.Mechanics.RollingImpact

/-- Initial tangential momentum p, friction impulse magnitude j,
remaining tangential momentum u. Solid-sphere inertia 2mr²/5 and
no slip yield 5j=2u; impulse-momentum balance yields p=u+j. -/
theorem impulse_split {p j u : Nat} (balance : p=u+j)
    (noSlip : 5*j=2*u) : 7*j=2*p ∧ 7*u=5*p := by omega

/-- With nonzero tangential momentum and zero tangential impulse the
same ideal no-slip impact conditions are impossible. -/
theorem frictionless_negative {p j u : Nat} (hp : 0<p)
    (balance : p=u+j) (hj : j=0) : ¬ (5*j=2*u) := by omega

/-- For slope tan(theta)=1/13, required normalized tangential/normal
impulse and static-friction ratios 2/91 are strictly below 1/10. -/
theorem nominal_friction_margin : 2*10 < 91 := by decide

theorem acceleration_bounds :
    535*119 < 63765 ∧ 63765 < 536*119 := by decide

/-- Incoming vertical speed in [147.15,264.87] mm/s. The exact factor
(5/7)(13/170)=65/1190 maps it to initial positive z speed in (8,15). -/
theorem initial_speed_bound :
    8*1190*100 < 65*14715 ∧ 65*26487 < 15*1190*100 := by decide

/-- Exact endpoint displacement inequalities, with t in milliseconds:
15*0.378 + 536*0.378²/2 < 44 mm and
8*0.401 + 535*0.401²/2 > 46 mm. -/
theorem passage_time_bounds :
    2*15*378*1000 + 536*378*378 < 2*44*1000000 ∧
    2*46*1000000 < 2*8*401*1000 + 535*401*401 := by decide

theorem total_time_bounds : 15+378=393 ∧ 27+401=428 := by decide

/-- Energy endpoint bounds on the z speed before the interior plane. -/
theorem speed_squared_bounds :
    217*217 < 8*8+2*535*44 ∧
    15*15+2*536*46 < 223*223 := by decide

/-- sqrt170 enclosure [13.0384,13.0385] converts z to tangent speed;
r=10.9..11.1 converts tangent speed to angular speed. -/
theorem spin_envelope :
    217*13*10000 < 217*130384 ∧
    223*130385 < 224*13*10000 ∧
    195*111 < 217*100 ∧
    224*100 < 206*109 := by decide

/-- Whole-ball clearance from the next possible body's earliest z
bounding plane, at interior plane z=50mm and r<=11.1mm. -/
theorem interior_clearance : 500+111 < 630 := by decide

#print axioms impulse_split
#print axioms frictionless_negative
#print axioms nominal_friction_margin
#print axioms acceleration_bounds
#print axioms initial_speed_bound
#print axioms passage_time_bounds
#print axioms total_time_bounds
#print axioms speed_squared_bounds
#print axioms spin_envelope
#print axioms interior_clearance
end UMC.Mechanics.RollingImpact
