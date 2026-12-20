import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc26 : checkArc 26 = true := by decide +kernel
#print axioms arc26
