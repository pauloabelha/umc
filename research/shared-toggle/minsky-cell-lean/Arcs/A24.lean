import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc24 : checkArc 24 = true := by decide +kernel
#print axioms arc24
