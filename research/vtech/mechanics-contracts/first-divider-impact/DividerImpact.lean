import Std

/-! Rational interval checks for the nominal first divider impact.
The contact geometry and Coulomb impulse law are stated model premises,
not a proof of real hardware or a mechanized rigid-body dynamics model. -/
namespace UMC.Mechanics.DividerImpact

-- Taylor bounds after clearing the positive denominators.
theorem sine_bracket :
    389*6*5^3 < 1000*(2*6*5^2-2^3) ∧
    1000*(2*120*5^4-20*2^3*5^2+2^5) < 390*120*5^5 := by decide

theorem cosine_bracket :
    921*720*5^6 < 1000*(720*5^6-360*2^2*5^4+30*2^4*5^2-2^6) ∧
    1000*(24*5^4-12*2^2*5^2+2^4) < 922*24*5^4 := by decide

-- 1000 scaled local positions at world y=47 for +.4 stop.
theorem divider_x_range :
    2000 < 22*389-4*922 ∧
    22*390+4*922-2000 < 10900 := by decide

theorem divider_y_range :
    18700 < 22*921-4*390 ∧
    22*922+4*390 < 25000 := by decide

theorem no_board_contact : 18700>2000+11100 := by decide

-- n_x=(localX-2)/r > 1/4.
theorem incident_normal_bound : 4*(22*389-4*922-2000)>11100 := by decide

-- q_y*n_x - 2*n_y > 18.7/4-2 = 2.675 mm.
-- Friction moment arm < 0.1*26 = 2.6 mm.
theorem torque_arm_bound :
    187-80 > 26*4 ∧ 2^2+25^2<26^2 := by decide

theorem strict_torque_margin_scaled : (187-80 : Int) - 26*4 = 3 := by decide

-- 65 - 127*.05 - 4905*.05² < 47.
theorem upper_flight_bound : 650000-127*500-4905*25 < 470000 := by decide

-- Nominal local center of mass y=12.5*.8 = 10 mm.
theorem center_of_mass : 125*8=100*10 := by decide

#print axioms sine_bracket
#print axioms cosine_bracket
#print axioms divider_x_range
#print axioms divider_y_range
#print axioms no_board_contact
#print axioms incident_normal_bound
#print axioms torque_arm_bound
#print axioms strict_torque_margin_scaled
#print axioms upper_flight_bound
#print axioms center_of_mass

end UMC.Mechanics.DividerImpact
