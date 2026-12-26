import Check

/-! The whole-table statement is derived from the 28 independently
kernel-checked rows. The native evaluation below is a diagnostic only,
not a proof premise. -/
theorem nativeAllArcs : allArcsOK = true := by
  apply List.all_eq_true.mpr
  intro n hn
  exact allArcs n (List.mem_range.mp hn)

#print axioms nativeAllArcs
#eval (List.range 28).map checkArc
