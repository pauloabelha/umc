import CPUArithEncoding

namespace MarbleCore.CPUArith
open PriorArt Certificate Common RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.RegisterFlagWord
open MarbleCore.Marbly8Fetch MarbleCore.Dispatcher OneBarrelReceiptAdapter

def notB : Source → Bool
  | .reg .b _ => false
  | _ => true

def arithSuffixCheck (l : Layout) : Bool := ((plan l).toList.drop 2912).all notB

theorem suffix_unchanged (l : Layout) (h : arithSuffixCheck l=true)
    (rom : Array Word) (s t : State)
    (ha : s.a=t.a) (hc : s.c=t.c) (hd : s.d=t.d) (hm : s.mem=t.mem) (ha' : s.addr=t.addr) :
    (canonical l rom s).toList.drop 2912=(canonical l rom t).toList.drop 2912 := by
  rw [←canonical_plan,←canonical_plan,Array.toList_map,Array.toList_map,←List.map_drop,←List.map_drop]
  apply List.map_congr_left
  intro x hx
  have nx := List.all_eq_true.mp h x hx
  cases x with
  | literal n => rfl
  | rom pc field k => rfl
  | reg r k =>
    cases r <;> simp_all [evaluate,notB]
  | mem a k => simp [evaluate,hm]
  | address k => simp [evaluate,ha']

theorem canonical_successor_arith (l : Layout) (p : Projection) (sub : Bool)
    (ready : arithReadyCheck l p=true) (suffix : arithSuffixCheck l=true)
    (rom : Array Word) (s : State) (w : Word) (hop : w.op=arithOpcode sub)
    (ha : s.a<256) (hb : s.b<256) :
    load 8 (operandFrom s.a) (resultOperand 8 (arithMode sub) (operandFrom s.a) (operandFrom s.b) false) ++
      (canonical l rom s).toList.drop 2912 = (canonical l rom (step w s)).toList := by
  let t := step w s
  have ta : t.a=s.a := by cases sub <;> by_cases hpc : s.pc=some 15 <;> simp [t,step,hop,arithOpcode,hpc]
  have tc : t.c=s.c := by cases sub <;> by_cases hpc : s.pc=some 15 <;> simp [t,step,hop,arithOpcode,hpc]
  have td : t.d=s.d := by cases sub <;> by_cases hpc : s.pc=some 15 <;> simp [t,step,hop,arithOpcode,hpc]
  have tm : t.mem=s.mem := by cases sub <;> by_cases hpc : s.pc=some 15 <;> simp [t,step,hop,arithOpcode,hpc]
  have taddr : t.addr=s.addr := by cases sub <;> by_cases hpc : s.pc=some 15 <;> simp [t,step,hop,arithOpcode,hpc]
  have tb : t.b=(if sub then (s.b+256-s.a)%256 else (s.a+s.b)%256) := by
    cases sub <;> by_cases hpc : s.pc=some 15 <;> simp [t,step,hop,arithOpcode,hpc]
  have eqTail := suffix_unchanged l suffix rom s t ta.symm tc.symm td.symm tm.symm taddr.symm
  rw [result_word_encoding sub s.a s.b ha hb,←tb,←ta,eqTail]
  have readyT := (arith_ready l p ready sub rom t).1
  have hp : (arithPlan 8 0).length=2912 := by
    have h := congrArg List.length (arith_plan_map 8 0 rom t)
    simpa only [List.length_map,load_count] using h
  rw [hp] at readyT
  rw [←readyT,List.take_append_drop]

/-- Exact symbolic-to-literal instruction theorem, with both the first
    architectural checkpoint and canonical ISA successor state. -/
theorem exact_arithmetic_instruction {d : Compact} {l : Layout} {q : Projection} {sub : Bool}
    {f : FetchProof} (h : arithInstructionCheck d l q sub f=true)
    (canonicalCheck : checkCanonical d l=true) (shape : checkArith d q=true)
    (ready : arithReadyCheck l q=true) (suffix : arithSuffixCheck l=true)
    (quiet : arithmeticQuietCheck d q sub=true)
    (rom : Array Word) (s : State) (op : rom[f.pc]!.op=f.op)
    (ha : s.a<256) (hb : s.b<256) :
    let a := operandFrom s.a
    let b := operandFrom s.b
    let m := arithMode sub
    let steps := 32+(6+6+wordCost 8 m a b false+(12*(16-1-f.pc)+2)+10)
    let half := 16+(3+3+wordHalf 8 m a b false+(6*(16-1-f.pc)+1)+5)
    let start : Config := ⟨rawPosition (Int.ofNat d.entries[f.pc]!), (canonical l rom s).toList⟩
    let finish : Config := ⟨arithFinish d f.pc,(canonical l rom (step rom[f.pc]! s)).toList⟩
    FirstExit (Certificate.advance (decode d)) (fun z => cpuBoundary d z=true) start finish steps ∧
      meter (decode d) steps start=some ⟨finish,half,half⟩ := by
  dsimp only
  have good := h
  simp only [arithInstructionCheck,Bool.and_eq_true,decide_eq_true_eq] at good
  have hop : rom[f.pc]!.op=arithOpcode sub := op.trans good.1.1.1.2
  have res := canonical_arithmetic_instruction h canonicalCheck shape ready quiet rom s op
  dsimp only at res
  rw [canonical_successor_arith l q sub ready suffix rom s rom[f.pc]! hop ha hb] at res
  exact res

#print axioms canonical_successor_arith
#print axioms exact_arithmetic_instruction
end MarbleCore.CPUArith
