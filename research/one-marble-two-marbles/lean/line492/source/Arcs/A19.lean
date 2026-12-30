import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc19 : checkArc 19 = true := by decide +kernel
#print axioms arc19
