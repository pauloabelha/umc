import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc14 : checkArc 14 = true := by decide +kernel
#print axioms arc14
