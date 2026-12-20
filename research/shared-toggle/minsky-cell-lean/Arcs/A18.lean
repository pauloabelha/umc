import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc18 : checkArc 18 = true := by decide +kernel
#print axioms arc18
