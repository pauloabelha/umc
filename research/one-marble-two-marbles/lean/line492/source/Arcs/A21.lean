import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc21 : checkArc 21 = true := by decide +kernel
#print axioms arc21
