import Marbly8ArithmeticControl
import Marbly8MoveUniform

namespace MarbleCore.Marbly8Uniform
open Lean PriorArt Certificate Common RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.Marbly8Fetch
open MarbleCore.CPUMoveBody MarbleCore.CPUCanonicalGroup MarbleCore.CPUMoveStaticCache
open MarbleCore.Dispatcher MarbleCore.QuietSegment MarbleCore.Marbly8JMP

structure MoveArtifact where
  groups : Array MarbleCore.CPUStaticGroup.Group
  plans : List BodyPlan
  deriving FromJson

def moveOps : Array Nat := #[2,4,12,13,15,7,8,9]
def MoveOp (op : Nat) : Prop := op=2 ∨ op=4 ∨ op=12 ∨ op=13 ∨ op=15 ∨ op=7 ∨ op=8 ∨ op=9

theorem move_index {op : Nat} (h : MoveOp op) : ∃ i : Fin 8, moveOps[i.val]! = op := by
  unfold MoveOp at h
  rcases h with rfl|rfl|rfl|rfl|rfl|rfl|rfl|rfl
  · exact ⟨0,rfl⟩
  · exact ⟨1,rfl⟩
  · exact ⟨2,rfl⟩
  · exact ⟨3,rfl⟩
  · exact ⟨4,rfl⟩
  · exact ⟨5,rfl⟩
  · exact ⟨6,rfl⟩
  · exact ⟨7,rfl⟩

/-- Cache only immutable group validation once; each actual bit plan
still checks its caller index, return rail, source identity, and next
body link. fastBody_sound derives the original un-memoized check. -/
def moveRowCheck (d : Compact) (l : Layout) (a : ControlArtifact) (m : MoveArtifact) (i : Nat) (p : BodyPlan) : Bool :=
  p.pc==i/8 && p.op==moveOps[i%8]! &&
  (match a.fetch[16*p.pc+p.op]? with
   | none => false
   | some f => f.target==p.start) &&
  match decodeBody p.pc p.op with
  | none => false
  | some (src,dst) => fastBody d l m.groups p src dst

def moveCheck (d : Compact) (l : Layout) (a : ControlArtifact) (m : MoveArtifact) : Bool :=
  cacheCheck d l m.groups && indexedCheck m.plans 128 (moveRowCheck d l a m)

theorem move_honesty {d : Compact} {l : Layout} {a : ControlArtifact} {m : MoveArtifact}
    (hc : controlCheck d l a=true) (hm : moveCheck d l a m=true)
    {rom : Array Word} {s : State} {pc : Nat}
    (legal : Legal rom s pc) (isMove : MoveOp rom[pc]!.op) :
    HonestyProgress d l rom s pc := by
  obtain ⟨i,oi⟩ := move_index isMove
  have pcLt := legal.2.2.2.1
  have opLt := source_op_bound legal
  have base := control_base hc
  have fTable := hc
  simp only [controlCheck,Bool.and_eq_true] at fTable
  have ft := fTable.1.2
  unfold fetchTableCheck at ft
  obtain ⟨fb,fok⟩ := indexed_checked ft (16*pc+rom[pc]!.op) (by omega)
  let f := a.fetch[16*pc+rom[pc]!.op]'fb
  simp only [Bool.and_eq_true,beq_iff_eq] at fok
  have fp : f.pc=pc := fok.1.1.trans (by omega)
  have fo : f.op=rom[pc]!.op := fok.1.2.trans (by omega)
  have fc : fetchCheck d l f=true := fok.2
  simp only [moveCheck,Bool.and_eq_true] at hm
  obtain ⟨mb,mok⟩ := indexed_checked hm.2 (8*pc+i.val) (by have := i.isLt; omega)
  let p := m.plans[8*pc+i.val]'mb
  simp only [moveRowCheck,Bool.and_eq_true,beq_iff_eq] at mok
  have pp : p.pc=pc := mok.1.1.1.trans (by have := i.isLt; omega)
  have po : p.op=rom[pc]!.op := by
    rw [mok.1.1.2,show (8*pc+i.val)%8=i.val by have := i.isLt; omega,oi]
  have link : f.target=p.start := by
    have link' := mok.1.2
    rw [pp,po] at link'
    simpa [List.getElem?_eq_getElem fb,f] using link'
  cases dec : decodeBody p.pc p.op with
  | none =>
    have z : (match decodeBody p.pc p.op with
      | none => false
      | some (src,dst) => fastBody d l m.groups p src dst)=true := mok.2
    rw [dec] at z
    contradiction
  | some x =>
    rcases x with ⟨src,dst⟩
    have z : (match decodeBody p.pc p.op with
      | none => false
      | some (src,dst) => fastBody d l m.groups p src dst)=true := mok.2
    rw [dec] at z
    have legal' : Legal rom s p.pc := by rwa [pp]
    have op' : rom[p.pc]!.op=p.op := by rw [pp,po]
    have cert := move_honesty_progress base.2.2.1 base.2.2.2 hm.1 z fc
      (fp.trans pp.symm) (fo.trans po.symm) link legal' op'
    rwa [pp] at cert

#print axioms move_honesty
end MarbleCore.Marbly8Uniform
