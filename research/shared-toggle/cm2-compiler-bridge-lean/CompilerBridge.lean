import CM2Lower
import CM2Refinement

/-! The two independent proof developments use different datatypes.
This file checks that the compiler's flat instruction list is exactly
the arithmetic reference of the ideal marble dispatcher. -/
namespace UMC.CompilerBridge

open UMC

def side : CM2Lower.Reg → CounterDispatch.Side
  | .a => .a
  | .b => .b

def instruction : CM2Lower.Instr → CM2Dispatch.Instr
  | .inc r => .inc (side r)
  | .dec r q => .dec (side r) q

def program (code : List CM2Lower.Instr) : CM2Dispatch.Program :=
  code.map instruction

def config (s : CM2Lower.State) : CM2Refinement.Config :=
  ⟨s.pc, ⟨s.word.a, s.word.b⟩⟩

theorem fetch (code : List CM2Lower.Instr) (pc : Nat) :
    CM2Dispatch.lookup (program code) pc = (code[pc]?).map instruction := by
  induction code generalizing pc with
  | nil => cases pc <;> rfl
  | cons i rest ih =>
    cases pc with
    | zero => rfl
    | succ n => exact ih n

theorem executes (i : CM2Lower.Instr) (s : CM2Lower.State) :
    (match i with
    | .inc r => (some ⟨s.pc+1,(config s).regs.put ((config s).regs.get (side r)+1) (side r)⟩ :
        Option CM2Refinement.Config)
    | .dec r j =>
        match (config s).regs.get (side r) with
        | 0 => some ⟨s.pc+1,(config s).regs⟩
        | n+1 => some ⟨j,(config s).regs.put n (side r)⟩) =
      some (config (CM2Lower.tgtAtomic i s)) := by
  cases i with
  | inc r => cases r <;> rfl
  | dec r j =>
    cases s with
    | mk pc w =>
      cases w with
      | mk a b =>
        cases r with
        | a => cases a <;> rfl
        | b => cases b <;> rfl

/-- Same instruction and halt point, not just equal final numbers. -/
theorem refStep (code : List CM2Lower.Instr) (s : CM2Lower.State) :
    CM2Refinement.step (program code) (config s) =
      (code[s.pc]?).map (fun i => config (CM2Lower.tgtAtomic i s)) := by
  unfold CM2Refinement.step
  change (match CM2Dispatch.lookup (program code) s.pc with
    | none => none
    | some (.inc r) => some (CM2Refinement.Config.mk (s.pc+1)
        ((config s).regs.put ((config s).regs.get r+1) r))
    | some (.dec r j) => match (config s).regs.get r with
      | 0 => some (CM2Refinement.Config.mk (s.pc+1) (config s).regs)
      | n+1 => some (CM2Refinement.Config.mk j ((config s).regs.put n r))) = _
  rw [fetch]
  cases h : code[s.pc]? with
  | none => rfl
  | some i =>
    cases i with
    | inc r => exact executes (.inc r) s
    | dec r j => exact executes (.dec r j) s

theorem halt (code : List CM2Lower.Instr) (s : CM2Lower.State) :
    CM2Refinement.step (program code) (config s) = none ↔
      CM2Lower.targetHalted code s := by
  rw [refStep]
  simp [CM2Lower.targetHalted]

/-- Convert the board-reference instruction path back to the compiler
    machine without inventing ticks after an absent instruction. -/
theorem ticksOfPath (code : List CM2Lower.Instr) {c dest : CM2Refinement.Config}
    {path : List CM2Refinement.Config}
    (walk : CM2Refinement.SourcePath (program code) c path dest)
    (s : CM2Lower.State) (start : config s = c) :
    config (CM2Lower.iter (CM2Lower.tgtStep code) path.length s) = dest := by
  induction walk generalizing s with
  | nil => exact start
  | @cons c mid rest dest next _ ih =>
    rw [← start, refStep] at next
    cases slot : code[s.pc]? with
    | none => simp [slot] at next
    | some i =>
      have midEq : config (CM2Lower.tgtAtomic i s) = mid := by simpa [slot] using next
      simpa only [List.length_cons, CM2Lower.iter, CM2Lower.tgtStep, slot] using
        ih (CM2Lower.tgtAtomic i s) midEq

/-- A padding-insensitive run of the compiler reaches a genuine
    reference path. Padding at a halted state adds no fake instruction. -/
theorem pathOfTicks (code : List CM2Lower.Instr) (n : Nat) (s : CM2Lower.State) :
    ∃ path, CM2Refinement.SourcePath (program code) (config s) path
      (config (CM2Lower.iter (CM2Lower.tgtStep code) n s)) := by
  induction n generalizing s with
  | zero => exact ⟨[], .nil⟩
  | succ n ih =>
    cases h : code[s.pc]? with
    | none =>
      have stable : CM2Lower.tgtStep code s = s := by simp [CM2Lower.tgtStep,h]
      rw [CM2Lower.stable _ _ stable]
      exact ⟨[], .nil⟩
    | some i =>
      obtain ⟨path,hpath⟩ := ih (CM2Lower.tgtAtomic i s)
      have one : CM2Refinement.step (program code) (config s) =
          some (config (CM2Lower.tgtAtomic i s)) := by rw [refStep,h]; rfl
      exact ⟨_, by simpa only [CM2Lower.iter,CM2Lower.tgtStep,h] using
        CM2Refinement.SourcePath.cons one hpath⟩

/-- Any output-preserving halting run of a numbered source graph
    yields an arithmetic CM2 path with the same output registers. -/
theorem loweredHaltingPath (graph : List CM2Lower.Edge) (start : CM2Lower.State)
    (word : CM2Lower.Word)
    (source : ∃ k, let a := CM2Lower.iter (CM2Lower.srcStep graph) k start
      CM2Lower.sourceHalted graph a ∧ a.word = word) :
    ∃ path dest,
      CM2Refinement.SourcePath (program (CM2Lower.lower graph))
        (config (CM2Lower.encode start)) path dest ∧
      CM2Refinement.step (program (CM2Lower.lower graph)) dest = none ∧
      dest.regs = ⟨word.a,word.b⟩ := by
  obtain ⟨n,stopped,output⟩ := (CM2Lower.resultIff graph start word).2 source
  obtain ⟨path,hpath⟩ := pathOfTicks (CM2Lower.lower graph) n (CM2Lower.encode start)
  refine ⟨path, _, hpath, (halt _ _).2 stopped, ?_⟩
  exact congrArg (fun w : CM2Lower.Word => (⟨w.a,w.b⟩ : CM2Refinement.Registers Nat)) output

/-- Trace-level composition from a numbered counter graph all the way to
    a genuine halt of the ideal marble dispatcher. Width is chosen for
    the finite trace, which includes the compiler's transient instructions. -/
theorem idealBoardResult (graph : List CM2Lower.Edge) (start : CM2Lower.State)
    (word : CM2Lower.Word)
    (source : ∃ k, let a := CM2Lower.iter (CM2Lower.srcStep graph) k start
      CM2Lower.sourceHalted graph a ∧ a.word = word) :
    let p := program (CM2Lower.lower graph)
    let init := config (CM2Lower.encode start)
    ∃ (width : CM2Refinement.Widths) (out : CM2Refinement.Words) (n : Nat),
      CM2Refinement.Positive width ∧
      CM2Dispatch.run p n
        (CM2Refinement.observe p init (CM2Refinement.encode width init)) =
        some (.stopped .halt out.banks (CM2Dispatch.clearTags p.length)) ∧
      CounterLimbs.value out.a = word.a ∧ CounterLimbs.value out.b = word.b := by
  obtain ⟨path,dest,hpath,hhalt,hregs⟩ := loweredHaltingPath graph start word source
  obtain ⟨width,out,n,pos,_,run,stored⟩ := CM2Refinement.finiteHaltingTrace hpath hhalt
  refine ⟨width,out,n,pos,run,?_,?_⟩
  · simpa [CM2Refinement.Registers.get,hregs] using (stored .a).2
  · simpa [CM2Refinement.Registers.get,hregs] using (stored .b).2

#print axioms refStep
#print axioms halt
#print axioms ticksOfPath
#print axioms pathOfTicks
#print axioms loweredHaltingPath
#print axioms idealBoardResult
end UMC.CompilerBridge
