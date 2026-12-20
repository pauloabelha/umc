import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc20 : checkArc 20 = true := by decide +kernel
#print axioms arc20
