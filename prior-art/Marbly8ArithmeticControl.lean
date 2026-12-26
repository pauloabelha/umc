import Marbly8ControlArtifact
import CPUArithUniform
import DecdHonestyProgress

namespace MarbleCore.Marbly8Uniform
open Lean PriorArt Certificate Common RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.Marbly8Fetch
open MarbleCore.CPUArith

structure ArithmeticControlArtifact where
  control : ControlArtifact
  arithmetic : Projection
  decrement : List MarbleCore.Marbly8Decd.Path
  deriving FromJson

def arithTableCheck (d : Compact) (l : Layout) (a : ArithmeticControlArtifact) : Bool :=
  checkArith d a.arithmetic && arithReadyCheck l a.arithmetic && arithSuffixCheck l &&
  arithmeticQuietCheck d a.arithmetic false && arithmeticQuietCheck d a.arithmetic true &&
  a.control.fetch.all (fun f =>
    if f.op=3 then arithInstructionCheck d l a.arithmetic false f
    else if f.op=14 then arithInstructionCheck d l a.arithmetic true f else true)

def decdTableCheck (d : Compact) (l : Layout) (a : ArithmeticControlArtifact) : Bool :=
  MarbleCore.DecdCanonical.dIsolationCheck l &&
  indexedCheck a.decrement 16 (fun i p => p.fetch.pc==i && MarbleCore.DecdCanonical.canonicalPathCheck d l p)

def arithControlCheck (d : Compact) (l : Layout) (a : ArithmeticControlArtifact) : Bool :=
  controlCheck d l a.control && arithTableCheck d l a && decdTableCheck d l a

theorem fetch_certificate_mem {d : Compact} {l : Layout} {a : ControlArtifact}
    (h : controlCheck d l a=true) (pc op : Nat) (hp : pc<16) (ho : op<16) :
    ∃ q : FetchProof, q∈a.fetch ∧ q.pc=pc ∧ q.op=op ∧ fetchCheck d l q=true := by
  simp only [controlCheck,Bool.and_eq_true] at h
  have ht := h.1.2
  unfold fetchTableCheck at ht
  obtain ⟨bound,z⟩ := indexed_checked ht (16*pc+op) (by omega)
  refine ⟨a.fetch[16*pc+op]'bound,List.getElem_mem bound,?_⟩
  simp only [Bool.and_eq_true,beq_iff_eq] at z
  have p : (16*pc+op)/16=pc := by omega
  have o : (16*pc+op)%16=op := by omega
  exact ⟨z.1.1.trans p,z.1.2.trans o,z.2⟩

theorem arith_honesty {d : Compact} {l : Layout} {a : ArithmeticControlArtifact}
    (h : arithControlCheck d l a=true) {rom : Array Word} {s : State} {pc : Nat}
    (legal : Legal rom s pc) (op : rom[pc]!.op=3 ∨ rom[pc]!.op=14) :
    HonestyProgress d l rom s pc := by
  simp only [arithControlCheck,Bool.and_eq_true] at h
  have base := control_base h.1.1
  have ha := h.1.2
  simp only [arithTableCheck,Bool.and_eq_true] at ha
  have shape := ha.1.1.1.1.1
  have ready := ha.1.1.1.1.2
  have suffix := ha.1.1.1.2
  have quiet0 := ha.1.1.2
  have quiet1 := ha.1.2
  obtain ⟨f,mem,fpc,fop,fc⟩ := fetch_certificate_mem h.1.1 pc rom[pc]!.op legal.2.2.2.1 (source_op_bound legal)
  have ok := List.all_eq_true.mp ha.2 f mem
  subst pc
  rcases op with h3|h14
  · have op3 : f.op=3 := fop.trans h3
    simp [op3] at ok
    exact arith_honesty_progress ok base.2.2.1 shape ready suffix quiet0 legal fop.symm
  · have op14 : f.op=14 := fop.trans h14
    simp [op14] at ok
    exact arith_honesty_progress ok base.2.2.1 shape ready suffix quiet1 legal fop.symm

theorem decd_honesty {d : Compact} {l : Layout} {a : ArithmeticControlArtifact}
    (h : arithControlCheck d l a=true) {rom : Array Word} {s : State} {pc : Nat}
    (legal : Legal rom s pc) (op : rom[pc]!.op=5) :
    HonestyProgress d l rom s pc := by
  simp only [arithControlCheck,Bool.and_eq_true,decdTableCheck] at h
  have base := control_base h.1.1
  obtain ⟨bound,z⟩ := indexed_checked h.2.2 pc legal.2.2.2.1
  simp only [Bool.and_eq_true,beq_iff_eq] at z
  let p := a.decrement[pc]'bound
  have fpc : p.fetch.pc=pc := z.1
  have cert : MarbleCore.DecdCanonical.canonicalPathCheck d l p=true := z.2
  have legal' : Legal rom s p.fetch.pc := by rwa [fpc]
  have op' : rom[p.fetch.pc]!.op=5 := by rwa [fpc]
  have res := MarbleCore.DecdHonestyProgress.decd_honesty_progress cert h.2.1 base.2.2.2 legal' op'
  rwa [fpc] at res

/-- Six structurally closed opcodes. Other instruction bodies are
independent obligations, not assumed by this partial theorem. -/
theorem six_opcode_honesty_progress {d : Compact} {l : Layout} {a : ArithmeticControlArtifact}
    (h : arithControlCheck d l a=true) {rom : Array Word} {s : State} {pc : Nat}
    (legal : Legal rom s pc)
    (op : rom[pc]!.op=0 ∨ rom[pc]!.op=1 ∨ rom[pc]!.op=3 ∨ rom[pc]!.op=5 ∨ rom[pc]!.op=6 ∨ rom[pc]!.op=14) :
    HonestyProgress d l rom s pc := by
  have hc := (show controlCheck d l a.control=true ∧ arithTableCheck d l a=true ∧ decdTableCheck d l a=true from
    by simpa [arithControlCheck,Bool.and_eq_true,and_assoc] using h).1
  rcases op with z|j|add|dec|br|sub
  · exact control_honesty_progress hc legal (Or.inl z)
  · exact control_honesty_progress hc legal (Or.inr (Or.inl j))
  · exact arith_honesty h legal (Or.inl add)
  · exact decd_honesty h legal dec
  · exact control_honesty_progress hc legal (Or.inr (Or.inr br))
  · exact arith_honesty h legal (Or.inr sub)

#print axioms arith_honesty
#print axioms decd_honesty
#print axioms six_opcode_honesty_progress
end MarbleCore.Marbly8Uniform
