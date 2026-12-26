import Std

/-! Conditional arithmetic for the ideal top-face rolling model and a
concrete model-observation witness. No proof of edge impact/rolling over
the corner, contact-model uniqueness, solver correctness, or stock behavior. -/
namespace UMC.Mechanics.LipEnvelope

-- The source ruler units here are tenths of a millimetre, and sqrt170
-- has denominator 10000. Lip centre z = 65 + (r+2)/sqrt170 mm.
theorem lip_z_endpoints :
    659*130385 < 650*130385 + 129*10000 ∧
    650*130384 + 131*10000 < 661*130384 := by decide

-- Lip bottom y-r=53+26/s+r*(13/s-1), with r<=11.1, s<=13.0385.
theorem lip_bottom_endpoint :
    549*130385 < 530*130385 + 260*10000 + 111*(130000-130385 : Int) := by
  decide

theorem rotor_clearance : 508 < 549 ∧ 480 < 549 := by decide

theorem travel_distance : 599 = 659-60 ∧ 621 = 661-40 := by decide

/-- Compare endpoint displacements for 445ms and 468ms against
59.9mm and 62.1mm. Clear denominators of v*t+a*t²/2. -/
theorem rolling_time_endpoints :
    10*(2*15*445*1000+536*445*445) < 2*599*1000000 ∧
    2*621*1000000 < 10*(2*8*468*1000+535*468*468) := by decide

theorem launch_time : 15+445=460 ∧ 27+468=495 := by decide

theorem lip_speed_endpoints :
    10*253*253 < 10*8*8+2*535*599 ∧
    10*15*15+2*536*621 < 10*259*259 := by decide

/-- Actual sampled trace x=86,y=73,z=5,r=11, raw pose=right.
First sampled lip=459, first rocker solver and floor solver active
together at 492. This witnesses failure of immediate-flight within 2 ticks. -/
theorem observed_late_floor : ¬ (492 ≤ 459+2) := by decide

#print axioms lip_z_endpoints
#print axioms lip_bottom_endpoint
#print axioms rotor_clearance
#print axioms travel_distance
#print axioms rolling_time_endpoints
#print axioms launch_time
#print axioms lip_speed_endpoints
#print axioms observed_late_floor
end UMC.Mechanics.LipEnvelope
