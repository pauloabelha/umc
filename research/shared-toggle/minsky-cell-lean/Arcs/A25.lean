import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc25 : checkArc 25 = true := by decide +kernel
#print axioms arc25
