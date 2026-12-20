import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc5 : checkArc 5 = true := by decide +kernel
#print axioms arc5
