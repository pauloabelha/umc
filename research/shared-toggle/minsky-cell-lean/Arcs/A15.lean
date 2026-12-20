import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc15 : checkArc 15 = true := by decide +kernel
#print axioms arc15
