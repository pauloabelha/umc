import Marbly8CanonicalPaths
import Dispatcher
import Marbly8ISALegal

namespace MarbleCore.Marbly8Uniform
open PriorArt Certificate Common HierarchicalReceipt RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.Marbly8Halt
open MarbleCore.Marbly8JMP MarbleCore.Marbly8JNZ MarbleCore.Marbly8Fetch MarbleCore.ROMReader
open MarbleCore.Dispatcher OneBarrelReceiptAdapter

/-- External state outcome is explicit; capacity is not successful
termination. All continuations, including self-jumps, are positive. -/
inductive Outcome where
  | step (pc : Nat)
  | halt
  | capacity
  deriving DecidableEq, Repr

def outcome (s : State) : Outcome :=
  if s.fault then .capacity else match s.pc with
  | none => .halt
  | some pc => .step pc

def architecturalPosition (d : Compact) (s : State) : Certificate.Position :=
  match outcome s with
  | .step pc => pcPosition d pc
  | .halt => .exit 0
  | .capacity => .exit 1

def representation (d : Compact) (l : Layout) (rom : Array Word) (s : State) : Config :=
  ⟨architecturalPosition d s,(canonical l rom s).toList⟩

/-- Legal logical source state. No assertion that a machine step exists
is part of this domain. The physical ready encoding derives from the
canonical plan, not from a supplied dynamic trace. -/
def Legal (rom : Array Word) (s : State) (pc : Nat) : Prop :=
  rom.size=16 ∧ (∀ w ∈ rom, w.op<16 ∧ w.arg<256) ∧
  s.pc=some pc ∧ pc<16 ∧ s.fault=false ∧
  s.a<256 ∧ s.b<256 ∧ s.c<256 ∧ s.d<256 ∧
  s.mem.size=16 ∧ (∀ x ∈ s.mem,x<256) ∧ s.addr<16

theorem legal_equivalence {rom : Array Word} {s : State} {pc : Nat} :
    Legal rom s pc ↔
      MarbleCore.Marbly8ISALegal.romLegal rom ∧
      MarbleCore.Marbly8ISALegal.legalStart s ∧ s.pc=some pc := by
  constructor
  · rintro ⟨sz,words,hpc,pcbound,nf,a,b,c,d,ms,mb,ad⟩
    refine ⟨⟨sz,?_⟩,⟨⟨a,b,c,d,ms,?_,ad⟩,pc,hpc,pcbound,nf⟩,hpc⟩
    · intro i hi
      rw [getElem!_pos rom i hi]
      exact words _ (Array.getElem_mem hi)
    · intro i hi
      rw [getElem!_pos s.mem i hi]
      exact mb _ (Array.getElem_mem hi)
  · rintro ⟨⟨sz,words⟩,⟨⟨a,b,c,d,ms,mb,ad⟩,pc',hpc',pcb,nf⟩,hpc⟩
    have eq : pc'=pc := Option.some.inj (hpc'.symm.trans hpc)
    subst pc'
    refine ⟨sz,?_,hpc,pcb,nf,a,b,c,d,ms,?_,ad⟩
    · intro w hw
      obtain ⟨i,hi,rfl⟩ := Array.mem_iff_getElem.mp hw
      simpa [getElem!_pos rom i hi] using words i hi
    · intro v hv
      obtain ⟨i,hi,rfl⟩ := Array.mem_iff_getElem.mp hv
      simpa [getElem!_pos s.mem i hi] using mb i hi

def HonestyProgress (d : Compact) (l : Layout) (rom : Array Word) (s : State) (pc : Nat) : Prop :=
  let source := representation d l rom s
  let target := representation d l rom (step rom[pc]! s)
  ∃ n ss ls, FirstExit (Certificate.advance (decode d)) (fun z => cpuBoundary d z=true)
    source target n ∧ meter (decode d) n source=some ⟨target,ss,ls⟩

theorem representation_pc {d : Compact} {l : Layout} {rom : Array Word} {s : State} {pc : Nat}
    (h : Legal rom s pc) :
    representation d l rom s=⟨pcPosition d pc,(canonical l rom s).toList⟩ := by
  simp [representation,architecturalPosition,outcome,h.2.2.1,h.2.2.2.2.1]

theorem source_op_bound {rom : Array Word} {s : State} {pc : Nat} (h : Legal rom s pc) :
    rom[pc]!.op<16 := by
  have hp : pc<rom.size := by rw [h.1]; exact h.2.2.2.1
  rw [getElem!_pos rom pc hp]
  exact (h.2.1 _ (Array.getElem_mem hp)).1

theorem first_boundary_of_checkpoint {d : Compact} {s t : Config} {n : Nat}
    (h : FirstExit (Certificate.advance (decode d)) (fun z => checkpoint d z=true) s t n) :
    FirstExit (Certificate.advance (decode d)) (fun z => cpuBoundary d z=true) s t n := by
  refine ⟨h.positive,h.result,by simp [cpuBoundary,h.finishReady],?_⟩
  intro j jp jl
  obtain ⟨u,pre,quiet⟩ := h.internal j jp jl
  have nofault := prefix_no_fault h.result pre jl
  exact ⟨u,pre,by simp [cpuBoundary,quiet,nofault]⟩

theorem halt_entry {d : Compact} {l : Layout} {q : HaltPath} (h : haltCheck d l q=true) :
    pcPosition d q.pc=entryAt q.a := by
  simp only [haltCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  have eq := h.1.1.1.1.1.1.1.1.1.1.1.1.2
  rw [pcPosition,eq]
  change rawPosition (Int.ofNat (2*(q.a+1)+1))=entryAt q.a
  unfold rawPosition
  rw [if_pos (show (0:Int)≤Int.ofNat (2*(q.a+1)+1) from Int.natCast_nonneg _)]
  change Position.inlet ((2*(q.a+1)+1)/2) ((2*(q.a+1)+1)%2)=Position.inlet (q.a+1) 1
  congr <;> omega

theorem halt_honesty_progress {d : Compact} {l : Layout} {q : HaltPath}
    (canonicalOk : checkCanonical d l=true) (cert : protectedHaltCheck d l q=true)
    {rom : Array Word} {s : State} (legal : Legal rom s q.pc) (op : rom[q.pc]!.op=0) :
    HonestyProgress d l rom s q.pc := by
  have c := cert
  simp only [protectedHaltCheck,Bool.and_eq_true] at c
  have shape := c.1.1.1.1
  have rd := halt_ready canonicalOk shape rom s op
  have h := halt_uniform shape (canonical_length canonicalOk rom s) rd
  have first := first_boundary_of_checkpoint (halt_checkpoint_uniform cert (canonical_length canonicalOk rom s) rd)
  have start := halt_entry shape
  rw [←start] at first
  have met := h.2
  rw [←start] at met
  unfold HonestyProgress
  rw [representation_pc legal]
  have after : representation d l rom (step rom[q.pc]! s)=⟨.exit 0,(canonical l rom s).toList⟩ := by
    simp [step,op,representation,architecturalPosition,outcome,canonical]
  rw [after]
  exact ⟨32,16,16,first,met⟩

theorem jump_honesty_progress {d : Compact} {l : Layout} {q : JumpProof}
    (canonicalOk : checkCanonical d l=true) (cert : jumpCheck d l q=true)
    {rom : Array Word} {s : State} (legal : Legal rom s q.pc) (op : rom[q.pc]!.op=1)
    (arg : rom[q.pc]!.arg%16=q.target) :
    HonestyProgress d l rom s q.pc := by
  have rd := jump_ready canonicalOk cert rom s op arg
  have h := jump_uniform cert (canonical_length canonicalOk rom s) rd
  have first := first_boundary_of_checkpoint h.1
  have met := h.2
  unfold HonestyProgress
  rw [representation_pc legal]
  have after : representation d l rom (step rom[q.pc]! s)=⟨pcPosition d q.target,(canonical l rom s).toList⟩ := by
    simp [step,op,arg,representation,architecturalPosition,outcome,canonical]
    split <;> rfl
  rw [after]
  exact ⟨64,32,32,first,met⟩

theorem byte_bits (x : Nat) (h : x<256) :
    value ((List.range 8).map (fun k => bit x k==1))=x := by
  have finite : ∀ y : Fin 256, value ((List.range 8).map (fun k => bit y.val k==1))=y.val := by decide +kernel
  exact finite ⟨x,h⟩

theorem branch_honesty_progress {d : Compact} {l : Layout} {q : BranchProof} {gs : List MarbleCore.ReadGroup.Group}
    (canonicalOk : checkCanonical d l=true) (layoutSize : d.entries.size=16)
    (cert : branchCheck d l gs q=true) (readyGroups : groupsCanonicalCheck l gs=true)
    {rom : Array Word} {s : State} (legal : Legal rom s q.pc) (op : rom[q.pc]!.op=6) :
    HonestyProgress d l rom s q.pc := by
  have h := cert
  simp only [branchCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  have fetchOk := h.1.1.1.1.1.1.1.1.2
  have pcEq := h.1.1.1.1.1.1.1.1.1.1.2
  have opEq := h.1.1.1.1.1.1.1.1.1.2
  have groupLen : gs.length=8 := h.1.1.1.1.1.1.1.2
  have callersLen : q.callers.length=8 := h.1.1.1.1.1.1.2
  let target := rom[q.pc]!.arg%16
  have targetBound : target<16 := Nat.mod_lt _ (by decide)
  let ars := q.argPaths[target]!
  have arg := branch_arg cert ⟨target,targetBound⟩
  have fr := fetch_ready canonicalOk fetchOk rom s (by rw [pcEq,op,opEq])
  let bs := (List.range gs.length).map (fun k => bit s.d k==1)
  have sr := branch_scan_ready gs q (by omega) readyGroups rom s
  have ar := branch_arg_ready canonicalOk arg rom s rfl
  have the := branch_uniform cert arg (canonical_length canonicalOk rom s) fr bs sr (fun _=>ar)
  have hD : s.d<256 := legal.2.2.2.2.2.2.2.2.1
  have val : value bs=s.d := by simp only [bs,groupLen]; exact byte_bits s.d hD
  have any : anySet bs=true ↔ s.d≠0 := by rw [←val]; exact any_correct bs
  let newState := step rom[q.pc]! s
  have finalSame : canonical l rom newState=canonical l rom s := by
    unfold newState
    simp [step,op,canonical]
    split <;> split <;> rfl
  have srcEq := representation_pc (d:=d) (l:=l) legal
  have dstEq : representation d l rom newState =
      ⟨if anySet bs then pcPosition d target else fallthrough d q.pc,(canonical l rom s).toList⟩ := by
    unfold representation
    rw [finalSame]
    congr 1
    by_cases z : s.d=0
    · have af : anySet bs=false := by
        cases t : anySet bs
        · rfl
        · exact False.elim ((any.mp t) z)
      simp only [af,Bool.false_eq_true,if_false]
      unfold newState architecturalPosition outcome
      have pc := legal.2.2.1
      have notFault := legal.2.2.2.2.1
      have pcLt := legal.2.2.2.1
      by_cases last : q.pc=15
      · have opLast : rom[15]!.op=6 := by rwa [←last]
        simp [step,opLast,z,pc,last,fallthrough,layoutSize]
      · simp [step,op,z,pc,last,notFault,fallthrough,layoutSize,show q.pc+1<16 by omega]
    · rw [show anySet bs=true from any.mpr z]
      unfold newState architecturalPosition outcome
      simp [step,op,z,target]
      all_goals first | rfl | split <;> rfl
  unfold HonestyProgress
  rw [srcEq]
  change ∃ n ss ls, FirstExit _ _ _ (representation d l rom newState) n ∧ _
  rw [dstEq]
  exact ⟨_,_,_,the.1,the.2⟩

/-- Any structurally established ISA step theorem lifts to all native
schedules with full actual matching helper residue. Its literal receipt
is constructed by the route proof, never a hypothesis. The top-level
uniform theorem will supply HonestyProgress for each supported opcode. -/
theorem native_of_honesty_progress {d : Compact} {l : Layout} {rom : Array Word} {s : State} {pc : Nat}
    (valid : check d=true) (h : HonestyProgress d l rom s pc) {x : Native}
    (same : FullMatches (decode d) (representation d l rom s) x) (schedule : Nat → Schedule) :
    let source := representation d l rom s
    let target := representation d l rom (step rom[pc]! s)
    ∃ n ss ls es y counts,
      FirstExit (Certificate.advance (decode d)) (fun z => cpuBoundary d z=true) source target n ∧
      es.length=n ∧ replay (decode d) es source=some target ∧
      RegisterCell.senseCount es=ss ∧ RegisterCell.lineCount es=ls ∧
      Metered (decode d) es schedule x y counts ∧ FullMatches (decode d) target y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire (decode d)) schedule es.length x=some y ∧
      ((List.range (decode d).sites.length).map counts).sum +
        ((List.range (decode d).sites.length).map (fun i => debt (y.stages i 0))).sum =
      2*n+10*ls+((List.range (decode d).sites.length).map (fun i => debt (x.stages i 0))).sum := by
  obtain ⟨n,ss,ls,first,met⟩ := h
  obtain ⟨es,y,counts,len,rep,senses,lines,hist,matchy,run,balance⟩ := dispatch_native valid met same schedule
  exact ⟨n,ss,ls,es,y,counts,first,len,rep,senses,lines,hist,matchy,run,balance⟩

#print axioms legal_equivalence
#print axioms halt_honesty_progress
#print axioms jump_honesty_progress
#print axioms branch_honesty_progress
#print axioms native_of_honesty_progress
end MarbleCore.Marbly8Uniform
