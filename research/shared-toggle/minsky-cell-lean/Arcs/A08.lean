import Fixture
set_option maxRecDepth 100000
set_option maxHeartbeats 0
theorem arc8 : checkArc 8 = true := by decide +kernel
#print axioms arc8
