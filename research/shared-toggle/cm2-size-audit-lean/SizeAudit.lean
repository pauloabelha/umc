import PolygameBoard

namespace UMC.CM2SizeAudit

open UMC
open UMC.FractionLayout

def localCost (f : F) : Nat := 3*(f.p+f.q)+9
def labelsCost (P : List F) : Nat := P.length+1+(P.map localCost).sum

theorem localLength (f : F) : (locals f).length = localCost f := by
  simp [locals,transfers,divides,localCost]
  omega

theorem activeLength (P : List F) (start : Nat) :
    ((P.zipIdx start).map (fun pair => localCost pair.1)).sum =
      (P.map localCost).sum := by
  induction P generalizing start with
  | nil => rfl
  | cons f P ih =>
    simp only [List.zipIdx_cons, List.map_cons, List.sum_cons, ih]

theorem labelLength (P : List F) : (labels P).length = labelsCost P := by
  simp [labels,labelsCost,localLength,activeLength]

/-- Structural count; does not evaluate the compiler's per-label address lookup. -/
theorem compiledLength (P : List F) : (FractionBoard.program P).length = 3*labelsCost P := by
  simp [FractionBoard.program, CompilerBridge.program, machine, CM2Lower.codeLength,
    CM2Lower.addr, graph,labelLength]

theorem fixedLabels : (labels Polygame.table).length = 23740 := by
  rw [labelLength]
  decide

theorem fixedInstructions : (FractionBoard.program Polygame.table).length = 71220 := by
  rw [compiledLength]
  decide

/-- Counts the finite literal flat compiler's concrete active leaf units,
    not 3-D placements, casework, track or lift assemblies. -/
def leaves (instructions a b : Nat) : Nat := 32*instructions+12+2*(a+b)
def connectors (instructions : Nat) : Nat := 4*instructions+8
def edges (instructions a b : Nat) : Nat := 3*leaves instructions a b + connectors instructions

theorem fixedControlOnly : leaves (FractionBoard.program Polygame.table).length 0 0 = 2279052 := by
  rw [fixedInstructions]
  decide

theorem fixedBoardAtMeasuredWidths :
    leaves (FractionBoard.program Polygame.table).length 15 23 = 2279128 ∧
    edges (FractionBoard.program Polygame.table).length 15 23 = 7122272 := by
  rw [fixedInstructions]
  decide

theorem littleCrossCheck :
    (labels halves).length = 20 ∧ (FractionBoard.program halves).length = 60 := by decide

/-- Arithmetic translation of the independently audited register peaks.
    The peak receipt is not assumed to be a Lean-certified execution. -/
theorem widthsForPeaks (a b : Nat)
    (boundA : 24545 < 2^a) (boundB : 5133899 < 2^b) : 15 ≤ a ∧ 23 ≤ b := by
  constructor
  · by_cases good : 15 ≤ a
    · exact good
    · have smaller : 2^a ≤ 2^14 := Nat.pow_le_pow_right (by decide) (by omega)
      have e : 2^14 ≤ 24545 := by decide
      omega
  · by_cases good : 23 ≤ b
    · exact good
    · have smaller : 2^b ≤ 2^22 := Nat.pow_le_pow_right (by decide) (by omega)
      have e : 2^22 ≤ 5133899 := by decide
      omega

#print axioms compiledLength
#print axioms fixedLabels
#print axioms fixedInstructions
#print axioms fixedControlOnly
#print axioms fixedBoardAtMeasuredWidths
#print axioms littleCrossCheck
#print axioms widthsForPeaks

end UMC.CM2SizeAudit
