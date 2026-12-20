import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc23 : checkArc 23 = true := by decide +kernel
#print axioms arc23
