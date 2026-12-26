import CPUCanonicalGroup
import Marbly8Halt

namespace MarbleCore.CPUMoveBody
open PriorArt Certificate Common RippleSeries RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.CPUStaticGroup
open MarbleCore.QuietSegment MarbleCore.CPUCanonicalGroup

inductive Input where
  | reg (r : Reg)
  | imm (pc : Nat)
  deriving DecidableEq, Repr

def inputValue (rom : Array Word) (s : State) : Input → Nat
  | .reg r => regValue s r
  | .imm pc => rom[pc]!.arg

def disjointInput (src : Input) (dst : Reg) : Prop :=
  match src with | .reg r => r≠dst | .imm _ => True

structure BitPlan where
  start : Int
  finish : Int
  readGroup : Nat
  readCaller : Nat
  readerBase : Nat
  write0 : Nat
  caller0 : Nat
  write1 : Nat
  caller1 : Nat
  deriving Lean.FromJson, Inhabited

structure BodyPlan where
  pc : Nat
  op : Nat
  start : Int
  finish : Int
  bits : Array BitPlan
  deriving Lean.FromJson, Inhabited

def argCheck (d : Compact) (l : Layout) (pc k base : Nat) : Bool :=
  l.rom.any (fun x=>x.pc==pc && x.field=="arg" && x.k==k && x.site==base) &&
  MarbleCore.Marbly8Halt.shapeCheck d base &&
  quietRegion d base 4

def argEntry (base : Nat) := MarbleCore.ROMReader.entryAt base
def argResult (d : Compact) (base : Nat) (b : Bool) := MarbleCore.Marbly8Halt.outgoing d base b.toNat

theorem arg_segment {d : Compact} {l : Layout} {pc k base : Nat}
    (h : argCheck d l pc k base=true) (can : checkCanonical d l=true)
    (rom : Array Word) (s : State) :
    Segment d ⟨argEntry base,(canonical l rom s).toList⟩ 8
      ⟨⟨argResult d base ((rom[pc]!.arg).testBit k),(canonical l rom s).toList⟩,4,4⟩ := by
  simp only [argCheck,Bool.and_eq_true] at h
  have rd := arg_reader_ready can h.1.1 rom s
  have bv : (bit rom[pc]!.arg k == 1) = (rom[pc]!.arg).testBit k := by
    rw [←bit_testBit]
    cases (rom[pc]!.arg).testBit k <;> rfl
  rw [bv] at rd
  have shape := MarbleCore.Marbly8Halt.reader_shape_sound h.1.2 (canonical_length can rom s)
    ((rom[pc]!.arg).testBit k) rd
  obtain ⟨pre,post,left,right,hp,hl,hc,hs⟩ := shape
  have z := cut_segment (loc:=MarbleCore.ROMReader.localReader) (out:=MarbleCore.Marbly8Halt.outgoing d base) h.1.2 h.2 (OneBarrelReceiptAdapter.sharedCheck_sound (by decide :
    OneBarrelReceiptAdapter.sharedCheck MarbleCore.ROMReader.localReader=true))
    left right hl _ _ (by cases (rom[pc]!.arg).testBit k <;> decide) 8
    (MarbleCore.ROMReader.local_meter ((rom[pc]!.arg).testBit k))
  simpa [argEntry,argResult,MarbleCore.ROMReader.localEntry,MarbleCore.ROMReader.entryAt,
    shiftPos,←hs] using z

def writer (gs : Array Group) (p : BitPlan) (b : Bool) : Group :=
  gs[if b then p.write1 else p.write0]!
def writerCaller (p : BitPlan) (b : Bool) := if b then p.caller1 else p.caller0

def writeBitCheck (d : Compact) (l : Layout) (gs : Array Group) (p : BitPlan) (dst : Reg) (k : Nat) (b : Bool) : Bool :=
  decide ((if b then p.write1 else p.write0)<gs.size) &&
  decide (writerCaller p b<(writer gs p b).n) &&
  writeCanonicalCheck d l (writer gs p b) dst k b &&
  decide (writeResult (writer gs p b) (writerCaller p b)=rawPosition p.finish)

def readBitCheck (d : Compact) (l : Layout) (gs : Array Group) (p : BitPlan) (src : Input) (k : Nat) : Bool :=
  match src with
  | .reg r =>
    decide (p.readGroup<gs.size) && decide (p.readCaller<gs[p.readGroup]!.n) &&
    readCanonicalCheck d l gs[p.readGroup]! r k &&
    decide (readEntry gs[p.readGroup]! p.readCaller=rawPosition p.start) &&
    decide (readResult gs[p.readGroup]! p.readCaller false=writeEntry (writer gs p false) (writerCaller p false)) &&
    decide (readResult gs[p.readGroup]! p.readCaller true=writeEntry (writer gs p true) (writerCaller p true))
  | .imm pc =>
    argCheck d l pc k p.readerBase &&
    decide (argEntry p.readerBase=rawPosition p.start) &&
    decide (argResult d p.readerBase false=writeEntry (writer gs p false) (writerCaller p false)) &&
    decide (argResult d p.readerBase true=writeEntry (writer gs p true) (writerCaller p true))

def bitCheck (d : Compact) (l : Layout) (gs : Array Group) (p : BitPlan)
    (src : Input) (dst : Reg) (k : Nat) : Bool :=
  readBitCheck d l gs p src k && writeBitCheck d l gs p dst k false && writeBitCheck d l gs p dst k true

theorem bit_segment {d : Compact} {l : Layout} {gs : Array Group} {p : BitPlan}
    {src : Input} {dst : Reg} {k : Nat}
    (h : bitCheck d l gs p src dst k=true) (can : checkCanonical d l=true)
    (rom : Array Word) (s : State) :
    ∃ n ns nl, Segment d ⟨rawPosition p.start,(canonical l rom s).toList⟩ n
      ⟨⟨rawPosition p.finish,(canonical l rom (writeBit s dst k ((inputValue rom s src).testBit k))).toList⟩,ns,nl⟩ := by
  simp only [bitCheck,Bool.and_eq_true] at h
  let b := (inputValue rom s src).testBit k
  have wh : writeBitCheck d l gs p dst k b=true := by
    cases b
    · exact h.1.2
    · exact h.2
  simp only [writeBitCheck,Bool.and_eq_true,decide_eq_true_eq] at wh
  have write := canonical_write wh.1.2 can (writerCaller p b) wh.1.1.2 rom s
  rw [wh.2] at write
  cases src with
  | reg r =>
    have rh := h.1.1
    simp only [readBitCheck,Bool.and_eq_true,decide_eq_true_eq] at rh
    have read := canonical_read rh.1.1.1.2 can p.readCaller rh.1.1.1.1.2 rom s
    rw [rh.1.1.2] at read
    have eq : bval s r k=b := rfl
    rw [eq] at read
    have link : readResult gs[p.readGroup]! p.readCaller b=writeEntry (writer gs p b) (writerCaller p b) := by
      cases b
      · exact rh.1.2
      · exact rh.2
    rw [link] at read
    exact ⟨_,_,_,seg_append read write⟩
  | imm pc =>
    have rh := h.1.1
    simp only [readBitCheck,Bool.and_eq_true,decide_eq_true_eq] at rh
    have read := arg_segment rh.1.1.1 can rom s
    rw [rh.1.1.2] at read
    have eq : (rom[pc]!.arg).testBit k=b := rfl
    rw [eq] at read
    have link : argResult d p.readerBase b=writeEntry (writer gs p b) (writerCaller p b) := by
      cases b
      · exact rh.1.2
      · exact rh.2
    rw [link] at read
    exact ⟨_,_,_,seg_append read write⟩


def decodeBody (pc : Nat) : Nat → Option (Input × Reg)
  | 2 => some (.reg .b,.c)
  | 4 => some (.reg .c,.a)
  | 7 => some (.imm pc,.d)
  | 8 => some (.imm pc,.b)
  | 9 => some (.imm pc,.a)
  | 12 => some (.reg .c,.b)
  | 13 => some (.reg .a,.c)
  | 15 => some (.reg .b,.d)
  | _ => none

def prefixEnd (p : BodyPlan) (n : Nat) : Int :=
  if n=0 then p.start else p.bits[n-1]!.finish

def fallthrough (d : Compact) (pc : Nat) : Int :=
  if pc+1<d.entries.size then Int.ofNat d.entries[pc+1]! else -3

def bodyCheck (d : Compact) (l : Layout) (gs : Array Group) (p : BodyPlan)
    (src : Input) (dst : Reg) : Bool :=
  decide (decodeBody p.pc p.op=some (src,dst)) && decide (p.pc<d.entries.size) &&
  decide (p.bits.size=8) && decide (prefixEnd p 8=p.finish) &&
  decide (p.finish=fallthrough d p.pc) &&
  (List.range 8).all (fun k => bitCheck d l gs p.bits[k]! src dst k &&
    decide (p.bits[k]!.start=prefixEnd p k))

def prefixState (rom : Array Word) (s : State) (src : Input) (dst : Reg) (n : Nat) : State :=
  setReg s dst (writeLowBits n (regValue s dst) (inputValue rom s src))

theorem source_preserved (rom : Array Word) (s : State) (src : Input) (dst : Reg)
    (hd : disjointInput src dst) (n : Nat) :
    inputValue rom (prefixState rom s src dst n) src=inputValue rom s src := by
  cases src with
  | imm pc => rfl
  | reg r => cases r <;> cases dst <;> simp_all [disjointInput,inputValue,prefixState,regValue,setReg]

theorem prefix_zero (rom : Array Word) (s : State) (src : Input) (dst : Reg) :
    prefixState rom s src dst 0=s := by
  cases dst <;> rfl

theorem prefix_step (rom : Array Word) (s : State) (src : Input) (dst : Reg)
    (hd : disjointInput src dst) (n : Nat) :
    writeBit (prefixState rom s src dst n) dst n
      ((inputValue rom (prefixState rom s src dst n) src).testBit n) =
    prefixState rom s src dst (n+1) := by
  rw [source_preserved rom s src dst hd n]
  cases dst <;> rfl

/-- A uniform theorem over all register values, ROM values and RAM state;
    the only proof inputs are checked static routes and legal source
    values. Every intermediate bit is written via an actual call, not by
    setting the retained state in the simulator. -/
theorem prefix_segment {d : Compact} {l : Layout} {gs : Array Group} {p : BodyPlan}
    {src : Input} {dst : Reg} (h : bodyCheck d l gs p src dst=true)
    (can : checkCanonical d l=true) (rom : Array Word) (s : State)
    (hd : disjointInput src dst) (n : Nat) (bound : n≤8) :
    ∃ steps ss ls, Segment d ⟨rawPosition p.start,(canonical l rom s).toList⟩ steps
      ⟨⟨rawPosition (prefixEnd p n),(canonical l rom (prefixState rom s src dst n)).toList⟩,ss,ls⟩ := by
  induction n with
  | zero =>
    refine ⟨0,0,0,⟨?_,?_⟩⟩
    · rw [prefix_zero]; rfl
    · intro j hj
      omega
  | succ n ih =>
    obtain ⟨steps,ss,ls,prev⟩ := ih (by omega)
    have hh := h
    simp only [bodyCheck,Bool.and_eq_true] at hh
    have all := hh.2
    have checkBit := List.all_eq_true.mp all n (List.mem_range.mpr (by omega))
    simp only [Bool.and_eq_true,decide_eq_true_eq] at checkBit
    obtain ⟨nextSteps,nextSS,nextLS,next⟩ := bit_segment checkBit.1 can rom
      (prefixState rom s src dst n)
    rw [checkBit.2,prefix_step rom s src dst hd n] at next
    have endEq : prefixEnd p (n+1)=p.bits[n]!.finish := by simp [prefixEnd]
    rw [←endEq] at next
    exact ⟨_,_,_,seg_append prev next⟩

theorem map_disjoint {p : BodyPlan} {src : Input} {dst : Reg}
    (h : decodeBody p.pc p.op=some (src,dst)) : disjointInput src dst := by
  -- finite opcode dispatch, not finite data/ROM-state enumeration.
  unfold decodeBody at h
  split at h <;> simp_all [disjointInput]
  all_goals
    obtain ⟨rfl,rfl⟩ := h
    simp

theorem body_segment {d : Compact} {l : Layout} {gs : Array Group} {p : BodyPlan}
    {src : Input} {dst : Reg} (h : bodyCheck d l gs p src dst=true)
    (can : checkCanonical d l=true) (rom : Array Word) (s : State)
    (dstByte : regValue s dst<256) (srcByte : inputValue rom s src<256) :
    ∃ steps ss ls, Segment d ⟨rawPosition p.start,(canonical l rom s).toList⟩ steps
      ⟨⟨rawPosition (fallthrough d p.pc),(canonical l rom (setReg s dst (inputValue rom s src))).toList⟩,ss,ls⟩ := by
  have hc := h
  simp only [bodyCheck,Bool.and_eq_true,decide_eq_true_eq] at hc
  have hd := map_disjoint hc.1.1.1.1.1
  obtain ⟨steps,ss,ls,result⟩ := prefix_segment h can rom s hd 8 (by decide)
  rw [hc.1.1.2,hc.1.2] at result
  have eq : prefixState rom s src dst 8=setReg s dst (inputValue rom s src) := by
    simp [prefixState,writeLowBits_byte _ _ dstByte srcByte]
  rw [eq] at result
  exact ⟨steps,ss,ls,result⟩

#print axioms body_segment
#print axioms arg_segment
#print axioms bit_segment
end MarbleCore.CPUMoveBody
