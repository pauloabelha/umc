import RAMControlPath

set_option maxHeartbeats 1500000
set_option maxRecDepth 4096
namespace MarbleCore.RAMControlPath
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.Marbly8RAMProjection
open MarbleCore.RAMRegions MarbleCore.CallerBody MarbleCore.ROMPath MarbleCore.ROMReader
open MarbleCore.Marbly8JNZ MarbleCore.Marbly8Fetch MarbleCore.Dispatcher MarbleCore.QuietSegment
open MarbleCore.Marbly8Uniform MarbleCore.CanonicalRAMCommand

/-- The complete RAM instruction is a real fetch, four literal retained
address writes, then a genuine LOAD/STORE transaction with all caller
markers restored. No arithmetic or address update is performed by host. -/
theorem ram_honesty_progress {d : Compact} {l : Layout} {q : Projection} {gs : Array Group}
    (ready : StaticReady d l q gs) (can : checkCanonical d l=true) (size : d.entries.size=16)
    {p : Path} {f : FetchProof} (h : pathCheckStatic d l gs p=true)
    (fetch : fetchCheck d l f=true) (fp : f.pc=p.pc) (fo : f.op=p.op) (link : f.target=p.start)
    {rom : Array Word} {s : State} (legal : Legal rom s p.pc)
    (op : rom[p.pc]!.op=p.op) (arg : p.arg=rom[p.pc]!.arg%16) : HonestyProgress d l rom s p.pc := by
  simp only [pathCheckStatic,Bool.and_eq_true,beq_iff_eq,decide_eq_true_eq,Bool.or_eq_true] at h
  have pbound : p.pc<16 := h.1.1.1.1.1.1
  have opcode : p.op=10 ∨ p.op=11 := h.1.1.1.1.1.2
  have ab : p.arg<16 := h.1.1.1.1.2
  have nstages : p.stages.length=4 := h.1.1.1.2
  have caller := h.1.1.2
  have pathEnd := h.1.2
  have ha := legal.2.2.2.2.2.2.2.2.2.2.2
  have ms := legal.2.2.2.2.2.2.2.2.2.1
  let sg := {s with addr:=p.arg}
  obtain ⟨half,sets⟩ := stages_segment ready can h.2 rom s arg
  rw [nstages,addressFold_correct s.addr p.arg ha ab] at sets
  have fr := fetch_ready can fetch rom s (by rw [fp,op,fo])
  have sourceEq := representation_pc (d:=d) (l:=l) legal
  have spc := legal.2.2.1
  have nf := legal.2.2.2.2.1
  rcases opcode with op10|op11
  · simp only [commandIndex,op10,if_true] at caller pathEnd sets
    obtain ⟨more,load⟩ := load_command ready.all ready.writeLinks ready.loadLinks ready.separate ready.command
      ready.pcArea ready.commandMarkers ready.ramCells ready.digits ready.markers ready.aluOwn ready.base
      rom sg ab p.finalCaller caller
    have body := seg_append sets load
    rw [show oneOut (CommandStatic.group gs 0) (p.finalCaller+2)=fallthrough d p.pc from pathEnd] at body
    rw [←link] at body
    have finishEq : representation d l rom (step rom[p.pc]! s) =
        ⟨fallthrough d p.pc,(canonical l rom {sg with b:=sg.mem[sg.addr]!}).toList⟩ := by
      unfold representation
      rw [Config.mk.injEq]
      constructor
      · unfold architecturalPosition outcome
        simp only [step,op,op10]
        by_cases last : p.pc=15
        · simp [spc,last,fallthrough,size]
        · simp [spc,last,nf,fallthrough,size,show p.pc+1<16 by omega]
      · simp only [step,op,op10]
        by_cases last : p.pc=15 <;> simp [spc,last,canonical,sg,arg]
    have ep : cpuBoundary d ⟨fallthrough d p.pc,(canonical l rom {sg with b:=sg.mem[sg.addr]!}).toList⟩=true :=
      fallthrough_boundary d _ _
    have result := dispatch fetch (canonical_length can rom s) fr body ep
    unfold HonestyProgress
    rw [sourceEq,finishEq]
    rw [fp] at result
    exact ⟨_,_,_,result.1,result.2⟩
  · simp only [commandIndex,op11,show (11:Nat)≠10 by decide,if_false] at caller pathEnd sets
    obtain ⟨more,store⟩ := store_command ready.all ready.readLinks ready.storeLinks ready.separate ready.command
      ready.pcArea ready.commandMarkers ready.ramCells ready.digits ready.markers ready.ramOwn ready.base
      rom sg ab (by simpa [sg,ms] using ab) p.finalCaller caller
    have body := seg_append sets store
    rw [show oneOut (CommandStatic.group gs 1) (p.finalCaller+2)=fallthrough d p.pc from pathEnd] at body
    rw [←link] at body
    have finishEq : representation d l rom (step rom[p.pc]! s) =
        ⟨fallthrough d p.pc,(canonical l rom {sg with mem:=sg.mem.set! sg.addr sg.b}).toList⟩ := by
      unfold representation
      rw [Config.mk.injEq]
      constructor
      · unfold architecturalPosition outcome
        simp only [step,op,op11]
        by_cases last : p.pc=15
        · simp [spc,last,fallthrough,size]
        · simp [spc,last,nf,fallthrough,size,show p.pc+1<16 by omega]
      · simp only [step,op,op11]
        by_cases last : p.pc=15 <;> simp [spc,last,canonical,sg,arg]
    have ep : cpuBoundary d ⟨fallthrough d p.pc,(canonical l rom {sg with mem:=sg.mem.set! sg.addr sg.b}).toList⟩=true :=
      fallthrough_boundary d _ _
    have result := dispatch fetch (canonical_length can rom s) fr body ep
    unfold HonestyProgress
    rw [sourceEq,finishEq]
    rw [fp] at result
    exact ⟨_,_,_,result.1,result.2⟩

#print axioms ram_honesty_progress
end MarbleCore.RAMControlPath
