import Fixture
theorem nativeAllArcs : allArcsOK = true := by native_decide
#print axioms nativeAllArcs
#eval (List.range 28).map checkArc
