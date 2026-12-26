import Std

/-! Exact sufficient geometric/time inequalities for the ideal first
rocker contact. The real ballistic and distance arguments are in prose. -/
namespace UMC.Mechanics.BallisticTransfer

-- Units: 1/100000000 mm, time index in 100 microseconds.
def frontVerticalLower (i : Nat) : Nat :=
  1570000000 - (1890000*(i+1) + 4905*(i+1)^2)

def frontLongitudinalLower (i : Nat) : Nat :=
  280000000 + 2330000*i

set_option maxRecDepth 10000 in
set_option maxHeartbeats 4000000 in
theorem front_clearance_all_cells :
    ∀ i : Fin 790,
      1110000000^2 <
      frontVerticalLower i.val ^ 2 + frontLongitudinalLower i.val ^ 2 := by
  decide

-- At 5 ms the bottom is above every rotor pose.
theorem initial_clearance :
    5080000000 < 6370000000 - 1890000*50 - 4905*50^2 - 1110000000 := by decide

-- At 79 ms the ideal free trajectory must have crossed y=25.
theorem forced_crossing :
    6500000000 - 1270000*790 - 4905*790^2 < 2500000000 := by decide

theorem rotor_longitudinal_span :
    6800000000 < 6980000000 ∧
    7200000000 + 2830000*790 < 11200000000 := by decide

theorem rear_clearance :
    7200000000 + 2830000*790 + 1110000000 < 11300000000 := by decide

theorem other_clearances :
    860-111>730 ∧ 940+111<1070 ∧ 250-111>30 ∧
    4*4<2*10 ∧ 4<45 := by decide

#print axioms front_clearance_all_cells
#print axioms initial_clearance
#print axioms forced_crossing
#print axioms rotor_longitudinal_span
#print axioms rear_clearance
#print axioms other_clearances

end UMC.Mechanics.BallisticTransfer
