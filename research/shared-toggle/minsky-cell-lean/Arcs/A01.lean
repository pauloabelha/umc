import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc1 : checkArc 1 = true := by decide +kernel
#print axioms arc1
