import Std

/-! Arithmetic certificate for an ideal isolated Coulomb sliding model.
Continuous dynamics, contact selection, and real material validation are
outside these declarations. -/
namespace UMC.Mechanics.EdgeSeparation

-- q_s >= (20/7)g/10. q_lip <= g*.9971 - 253²/11.1.
theorem normal_start_lower : 20*9810 > 7*10*2800 := by decide
theorem normal_start_upper :
    9810*9971*111 - 640090*10000 < 4100*10000*111 := by decide

-- q' = -3g sin(theta) + 2 mu q while sliding.
theorem normal_decreases_at_bound : 2*4100 < 3*9810 := by decide

-- q_s - 3g(.995-.9) > 0.
theorem cannot_separate_at_nine_tenths :
    20*9810*1000 > 7*10*3*9810*95 := by decide

-- Taylor bound on cos(.65) <= 1-.65²/2+.65⁴/24 < .8.
theorem angle_limit : 24*100^4 - 12*65^2*100^2 + 65^4 <
    24*80*100^3 := by decide

-- At cos=.8 the positive-contact continuation would require both
-- u < g*.8 and u >= 253²/11.1+2g(.9797-.8)-820*.65.
theorem must_separate_before_four_fifths :
    640090*10000 + 111*2*9810*1797 - 111*820*6500 >
    111*10000*7848 := by decide

theorem velocity_increases_while_slipping : 9810 > 4100 := by decide

-- At separation v² = gr cos(theta). Radius unit .1 mm.
theorem speed_bounds :
    292^2*100 < 9810*109*8 ∧ 9810*111*9 < 314^2*100 := by decide

theorem sine_bounds :
    435^2 < 190000 ∧ 1000^2 < 170*77^2 := by decide

-- 10.9*.358/314 > .012 and 11.1*.65/253 < .029.
theorem duration_bounds :
    109*358 > 12*314*10 ∧ 111*65 < 29*253 := by decide

-- Lowest y of ball above edge = 53+26/s-.2*11.1 with s<13.0385.
theorem vertical_clearance :
    508*130385*10 < 5300*130385 + 2600*10000 - 222*130385 := by decide

-- z_edge<65.16, followed by sin(theta)<=.6 and r<=11.1.
theorem rear_clearance :
    65*130384 + 2*10000 < 66*130384 ∧
    6600+6*111+1110 < 11300 := by decide

theorem side_clearance : 860-111>730 ∧ 940+111<1070 := by decide

-- Spin positive; slipping branch has omega < v/r. 
theorem spin_bounds : 22*111 < 2530 ∧ 3140 < 29*109 := by decide

#print axioms normal_start_lower
#print axioms normal_start_upper
#print axioms normal_decreases_at_bound
#print axioms cannot_separate_at_nine_tenths
#print axioms angle_limit
#print axioms must_separate_before_four_fifths
#print axioms velocity_increases_while_slipping
#print axioms speed_bounds
#print axioms sine_bounds
#print axioms duration_bounds
#print axioms vertical_clearance
#print axioms rear_clearance
#print axioms side_clearance
#print axioms spin_bounds

end UMC.Mechanics.EdgeSeparation
