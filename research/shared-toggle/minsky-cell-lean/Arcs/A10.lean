import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc10 : checkArc 10 = true := by decide +kernel
#print axioms arc10
