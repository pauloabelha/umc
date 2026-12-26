import Marbly8Fourteen
import Marbly8RepresentationReady

namespace MarbleCore.Marbly8Uniform
open PriorArt.FullImportCheck MarbleCore.Marbly8Checked

/-- Executing each Boolean check exactly once is equivalent to evaluating
its combined conjunction. No memoized acceptance or dynamic receipt is
trusted by the theorem. The same immutable values are used throughout. -/
theorem fourteen_factors {d : Compact} {l : Layout} {a : FourteenArtifact} :
    fourteenCheck d l a=true ↔
      controlCheck d l a.arithmeticControl.control=true ∧
      arithTableCheck d l a.arithmeticControl=true ∧
      decdTableCheck d l a.arithmeticControl=true ∧
      moveCheck d l a.arithmeticControl.control a.move=true := by
  simp [fourteenCheck,arithControlCheck,Bool.and_eq_true,and_assoc]

theorem fourteen_base {d : Compact} {l : Layout} {a : FourteenArtifact}
    (h : fourteenCheck d l a=true) :
    check d=true ∧ layoutCheck d l=true ∧ MarbleCore.Marbly8Canonical.checkCanonical d l=true ∧ d.entries.size=16 :=
  control_base (fourteen_factors.mp h).1

#print axioms fourteen_factors
end MarbleCore.Marbly8Uniform
