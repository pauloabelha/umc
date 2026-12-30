import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc6 : checkArc 6 = true := by decide +kernel
#print axioms arc6
