import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc4 : checkArc 4 = true := by decide +kernel
#print axioms arc4
