import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc22 : checkArc 22 = true := by decide +kernel
#print axioms arc22
