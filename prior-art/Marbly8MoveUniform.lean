import CPUMoveStaticCache
import Marbly8UniformBase

namespace MarbleCore.Marbly8Uniform
open PriorArt Certificate Common RippleSeries RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.Marbly8Fetch
open MarbleCore.Dispatcher MarbleCore.CPUMoveBody MarbleCore.CPUMoveStaticCache
open MarbleCore.CPUStaticGroup MarbleCore.CPUCanonicalGroup

theorem fallthrough_raw (d : Compact) (pc : Nat) :
    rawPosition (CPUMoveBody.fallthrough d pc)=MarbleCore.Marbly8JNZ.fallthrough d pc := by
  unfold CPUMoveBody.fallthrough MarbleCore.Marbly8JNZ.fallthrough
  split <;> rfl

theorem reg_byte {rom : Array Word} {s : State} {pc : Nat} (legal : Legal rom s pc) (r : Reg) :
    regValue s r<256 := by
  rcases legal with ⟨_,_,_,_,_,a,b,c,d,_,_,_⟩
  cases r <;> assumption

theorem arg_byte {rom : Array Word} {s : State} {pc : Nat} (legal : Legal rom s pc) :
    rom[pc]!.arg<256 := by
  have hp : pc<rom.size := by rw [legal.1]; exact legal.2.2.2.1
  rw [getElem!_pos rom pc hp]
  exact (legal.2.1 _ (Array.getElem_mem hp)).2

theorem body_after {d : Compact} {l : Layout} {rom : Array Word} {s : State}
    {p : BodyPlan} {src : Input} {dst : Reg}
    (legal : Legal rom s p.pc) (layoutSize : d.entries.size=16)
    (op : rom[p.pc]!.op=p.op) (decl : decodeBody p.pc p.op=some (src,dst)) :
    representation d l rom (step rom[p.pc]! s)=
      ⟨rawPosition (CPUMoveBody.fallthrough d p.pc),(canonical l rom (setReg s dst (inputValue rom s src))).toList⟩ := by
  have pc := legal.2.2.1
  have pcLt := legal.2.2.2.1
  have nf := legal.2.2.2.2.1
  unfold decodeBody at decl
  split at decl <;> simp_all
  all_goals
    obtain ⟨rfl,rfl⟩ := decl
    by_cases last : p.pc=15
    · simp_all [representation,architecturalPosition,outcome,CPUMoveBody.fallthrough,
        step,canonical,setReg,inputValue,regValue] <;> rfl
    · have next : p.pc+1<16 := by omega
      simp_all [representation,architecturalPosition,outcome,CPUMoveBody.fallthrough,
        step,canonical,setReg,inputValue,regValue,MarbleCore.Marbly8JMP.pcPosition]

/-- All copy and immediate-load opcodes use one checked static proof
    schema. The actual source and result are the common canonical
    representation and ISA step, including capacity at final PC. -/
theorem move_honesty_progress {d : Compact} {l : Layout} {gs : Array Group}
    {p : BodyPlan} {q : FetchProof} {src : Input} {dst : Reg}
    (can : checkCanonical d l=true) (layoutSize : d.entries.size=16)
    (cached : cacheCheck d l gs=true) (cert : fastBody d l gs p src dst=true)
    (fetch : fetchCheck d l q=true) (pcEq : q.pc=p.pc)
    (opEq : q.op=p.op) (targetEq : q.target=p.start)
    {rom : Array Word} {s : State} (legal : Legal rom s p.pc) (op : rom[p.pc]!.op=p.op) :
    HonestyProgress d l rom s p.pc := by
  have bodyCert := fastBody_sound cached cert
  have bc := bodyCert
  simp only [bodyCheck,Bool.and_eq_true,decide_eq_true_eq] at bc
  have decl := bc.1.1.1.1.1
  have srcByte : inputValue rom s src<256 := by
    cases src with
    | reg r => exact reg_byte legal r
    | imm pc =>
      have heq : pc=p.pc := by
        unfold decodeBody at decl
        split at decl <;> simp_all
      subst pc
      exact arg_byte legal
  obtain ⟨n,ss,ls,body⟩ := body_segment bodyCert can rom s (reg_byte legal dst) srcByte
  have ready := fetch_ready can fetch rom s (by rw [pcEq,op,opEq])
  rw [←targetEq] at body
  have endp : cpuBoundary d
      ⟨rawPosition (CPUMoveBody.fallthrough d p.pc),
        (canonical l rom (setReg s dst (inputValue rom s src))).toList⟩=true := by
    rw [fallthrough_raw]
    exact MarbleCore.Marbly8JNZ.fallthrough_boundary d p.pc _
  have run := dispatch fetch (canonical_length can rom s) ready body endp
  unfold HonestyProgress
  rw [representation_pc legal,body_after legal layoutSize op decl]
  rw [pcEq] at run
  exact ⟨_,_,_,run.1,run.2⟩

#print axioms move_honesty_progress
end MarbleCore.Marbly8Uniform
