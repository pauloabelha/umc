import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc13 : checkArc 13 = true := by decide +kernel
#print axioms arc13
