import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc27 : checkArc 27 = true := by decide +kernel
#print axioms arc27
