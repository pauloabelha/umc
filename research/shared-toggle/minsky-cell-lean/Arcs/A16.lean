import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc16 : checkArc 16 = true := by decide +kernel
#print axioms arc16
