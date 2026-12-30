import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc17 : checkArc 17 = true := by decide +kernel
#print axioms arc17
