import Routes
namespace Libbey.LowerBound

/-- Same numbered outlets C,D,F,E of D, P, Q as the historical comparator. -/
def witnessWire : Wire := fun o =>
  [3,4,2,0,5,6,0,1,7,8,1,4][o]?.getD 0

theorem witness_bounded : ∀ o, witnessWire o < 9 := by
  intro o
  by_cases h : o < 12
  · have cases : o=0 ∨ o=1 ∨ o=2 ∨ o=3 ∨ o=4 ∨ o=5 ∨ o=6 ∨ o=7 ∨ o=8 ∨ o=9 ∨ o=10 ∨ o=11 := by omega
    rcases cases with rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl <;> decide
  · have e : 12 ≤ o := by omega
    have hnone : ([3,4,2,0,5,6,0,1,7,8,1,4] : List Nat)[o]? = none := List.getElem?_eq_none_iff.mpr (by simpa using e)
    simp [witnessWire,hnone]

/-- A helper applies a positive local contact; all paths are written in
actual source port order (not computed by the desired output). -/
theorem witness_s0 : Route 6 witnessWire 0 0 [(0,0),(3,0),(0,2),(3,2),(1,2),(2,3)] 6 1 := by
  repeat' apply Route.visit (by decide)
  exact Route.stop (by decide)

theorem witness_s1 : Route 6 witnessWire 0 1 [(0,1),(4,0)] 7 0 := by
  repeat' apply Route.visit (by decide)
  exact Route.stop (by decide)

theorem witness_t0 : Route 6 witnessWire 2 0 [(2,0),(5,0),(1,4),(2,5),(5,5),(4,5)] 8 1 := by
  repeat' apply Route.visit (by decide)
  exact Route.stop (by decide)

theorem witness_t1 : Route 6 witnessWire 2 1 [(2,1),(5,1),(1,5),(0,5),(4,4)] 8 0 := by
  repeat' apply Route.visit (by decide)
  exact Route.stop (by decide)

theorem three_rocker_realizes : Realizes 6 witnessWire (calls 6 0 2 1) :=
  .cons witness_s0 (.cons witness_s1 (.cons witness_t0 (.cons witness_t1 .nil)))

#print axioms three_rocker_realizes
#print axioms witness_bounded
end Libbey.LowerBound
