import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc3 : checkArc 3 = true := by decide +kernel
#print axioms arc3
