import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc11 : checkArc 11 = true := by decide +kernel
#print axioms arc11
