import Marbly8MoveControl

namespace MarbleCore.Marbly8Uniform
open Lean PriorArt Certificate Common RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical

structure FourteenArtifact where
  arithmeticControl : ArithmeticControlArtifact
  move : MoveArtifact
  deriving FromJson

def fourteenCheck (d : Compact) (l : Layout) (a : FourteenArtifact) : Bool :=
  arithControlCheck d l a.arithmeticControl &&
  moveCheck d l a.arithmeticControl.control a.move

theorem fourteen_opcode_honesty_progress {d : Compact} {l : Layout} {a : FourteenArtifact}
    (h : fourteenCheck d l a=true) {rom : Array Word} {s : State} {pc : Nat}
    (legal : Legal rom s pc) (notLoad : rom[pc]!.op≠10) (notStore : rom[pc]!.op≠11) :
    HonestyProgress d l rom s pc := by
  simp only [fourteenCheck,Bool.and_eq_true] at h
  have opLt := source_op_bound legal
  by_cases m : MoveOp rom[pc]!.op
  · have control := h.1
    simp only [arithControlCheck,Bool.and_eq_true] at control
    exact move_honesty control.1.1 h.2 legal m
  · unfold MoveOp at m
    have other : rom[pc]!.op=0 ∨ rom[pc]!.op=1 ∨ rom[pc]!.op=3 ∨ rom[pc]!.op=5 ∨ rom[pc]!.op=6 ∨ rom[pc]!.op=14 := by omega
    exact six_opcode_honesty_progress h.1 legal other

#print axioms fourteen_opcode_honesty_progress
end MarbleCore.Marbly8Uniform
