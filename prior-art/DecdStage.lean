import DecdBody
import WriteGroup

namespace MarbleCore.DecdStage
open PriorArt Certificate Common RippleSeries RippleMeter FullImportCheck
open DecdBody

def bitsState (bits : List Bool) : List Nat := bits.flatMap RegisterCell.readyState

@[simp] theorem bitsState_append (a b : List Bool) :
    bitsState (a++b)=bitsState a++bitsState b := by simp [bitsState]
@[simp] theorem bitsState_cons (b : Bool) (bs : List Bool) :
    bitsState (b::bs)=RegisterCell.readyState b++bitsState bs := rfl
@[simp] theorem bitsState_length (bs : List Bool) : (bitsState bs).length=16*bs.length := by
  induction bs with
  | nil => rfl
  | cons b bs ih => simp [ih,RegisterBank.readyState_size]; omega

def Ready (header footer : List Nat) (width : Nat) (bs : List Bool) (s : List Nat) : Prop :=
  bs.length=width ∧ s=header++bitsState bs++footer

/-- All marker storage is outside the contiguous data register. A
certificate provides the fixed cuts of an arbitrary surrounding state,
not the contents of its unrelated active caller markers. -/
def ReadReady (footer : List Nat) (endData : Nat) (g : ReadGroup.Group) : Prop :=
  ∃ l r : List Nat, endData+l.length=g.bankBase ∧
    footer=l++ReadMarker.store g.count none++ReadMarker.store g.count none++r

def WriteReady (footer : List Nat) (endData : Nat) (g : WriteGroup.Group) : Prop :=
  ∃ l r : List Nat, endData+l.length=g.bankBase ∧
    footer=l++CallMarker.store g.count none++r

structure Stage where
  r : ReadGroup.Group
  w0 : WriteGroup.Group
  w1 : WriteGroup.Group
  readId : Nat
  write0Id : Nat
  write1Id : Nat
  deriving Lean.FromJson

def digit (a : Stage) : Digit :=
  ⟨ReadGroup.groupEntry a.r a.readId,
    fun v => if v then WriteGroup.groupEntry a.w1 a.write1Id else WriteGroup.groupEntry a.w0 a.write0Id,
    ReadGroup.half a.r a.readId, fun v => if v then WriteGroup.half a.w1 a.write1Id false
      else WriteGroup.half a.w0 a.write0Id true⟩

def checkStage (d : Compact) (base : Nat) (finish borrow : Position) (a : Stage) : Bool :=
  ReadGroup.groupCheck d a.r && ReadGroup.groupQuiet d a.r &&
  WriteGroup.groupCheck d a.w0 && WriteGroup.groupQuiet d a.w0 &&
  WriteGroup.groupCheck d a.w1 && WriteGroup.groupQuiet d a.w1 &&
  decide (a.r.dataBase=base ∧ a.w0.dataBase=base ∧ a.w1.dataBase=base ∧
    a.w0.target=false ∧ a.w1.target=true ∧
    a.readId<a.r.count ∧ a.write0Id<a.w0.count ∧ a.write1Id<a.w1.count ∧
    ReadGroup.result a.r a.readId false=(digit a).write true ∧
    ReadGroup.result a.r a.readId true=(digit a).write false ∧
    WriteGroup.result a.w0 a.write0Id=finish ∧
    WriteGroup.result a.w1 a.write1Id=borrow)

def Markers (footer : List Nat) (endData : Nat) (a : Stage) : Prop :=
  ReadReady footer endData a.r ∧ WriteReady footer endData a.w0 ∧ WriteReady footer endData a.w1

theorem quiet_convert {d : Compact} {q : Config} {n : Nat} {r : Result}
    (seg : QuietSegment.Segment d q n r) :
    CPUCheckpointSegment.Segment (Certificate.advance (decode d))
      (fun q => checkpoint d q=true) q r.finish n :=
  ⟨MarbleCore.RegisterALUWord.meter_runs seg.metered,
    fun j _ lt => by obtain ⟨t,h,k⟩ := seg.internal j lt; exact ⟨t,h,by simpa using k⟩⟩

theorem stage_local {d : Compact} {header footer : List Nat} {width : Nat}
    {finish : Position} {preBits : List Bool} {a : Stage} {rest : List Digit}
    (h : checkStage d (header.length+16*preBits.length) finish (entry finish rest) a=true)
    (marks : Markers footer (header.length+16*width) a) :
    Local (decode d) (fun q => checkpoint d q=true) (Ready header footer width)
      finish preBits (digit a) rest := by
  simp only [checkStage,Bool.and_eq_true,decide_eq_true_eq] at h
  rcases h with ⟨⟨⟨⟨⟨⟨rg,rq⟩,w0g⟩,w0q⟩,w1g⟩,w1q⟩,dataR,data0,data1,t0,t1,rBound,w0Bound,w1Bound,r0,r1,w0,w1⟩
  have read : ∀ b bs s, Ready header footer width (preBits++b::bs) s →
      QuietSegment.Segment d ⟨(digit a).read,s⟩ (2*(digit a).readHalf)
        ⟨⟨(digit a).write (!b),s⟩,(digit a).readHalf,(digit a).readHalf⟩ := by
    intro b bs s rd
    rcases rd with ⟨len,rfl⟩
    obtain ⟨l,r,lb,fb⟩ := marks.1
    let f : ReadGroup.Frame := ⟨header++bitsState preBits,bitsState bs++l,r⟩
    have valid : ReadGroup.frameValid a.r f := by
      simp [ReadGroup.frameValid,f,dataR]
      simp at len
      omega
    have z := ReadGroup.read_group_segment rg rq f valid a.readId rBound b
    have n : ReadGroup.visits a.r a.readId=2*(digit a).readHalf := by simp [ReadGroup.visits,ReadGroup.half,digit]; omega
    rw [n] at z
    have out : ReadGroup.result a.r a.readId b=(digit a).write (!b) := by cases b <;> assumption
    rw [out] at z
    simpa [ReadGroup.cfg,ReadGroup.state,f,digit,fb,List.append_assoc] using z
  have write : ∀ b bs s, Ready header footer width (preBits++b::bs) s →
      QuietSegment.Segment d ⟨(digit a).write (!b),s⟩ (2*(digit a).writeHalf (!b))
        ⟨⟨(if b then finish else entry finish rest),
            header++bitsState (preBits++(!b)::bs)++footer⟩,
          (digit a).writeHalf (!b),(digit a).writeHalf (!b)⟩ := by
    intro b bs s rd
    rcases rd with ⟨len,rfl⟩
    cases b with
    | true =>
      obtain ⟨l,r,lb,fb⟩ := marks.2.1
      let f : WriteGroup.Frame := ⟨header++bitsState preBits,bitsState bs++l,r⟩
      have valid : WriteGroup.frameValid a.w0 f := by
        simp [WriteGroup.frameValid,f,data0]
        simp at len
        omega
      have z := WriteGroup.write_group_segment w0g w0q f valid a.write0Id w0Bound true
      have n : WriteGroup.visits a.w0 a.write0Id true=2*(digit a).writeHalf false := by
        simp [WriteGroup.visits,WriteGroup.half,CallMux.count,CallMux.half,RegisterCell.visits,digit]; omega
      rw [n] at z
      simpa [WriteGroup.cfg,WriteGroup.state,f,digit,w0,t0,fb,List.append_assoc] using z
    | false =>
      obtain ⟨l,r,lb,fb⟩ := marks.2.2
      let f : WriteGroup.Frame := ⟨header++bitsState preBits,bitsState bs++l,r⟩
      have valid : WriteGroup.frameValid a.w1 f := by
        simp [WriteGroup.frameValid,f,data1]
        simp at len
        omega
      have z := WriteGroup.write_group_segment w1g w1q f valid a.write1Id w1Bound false
      have n : WriteGroup.visits a.w1 a.write1Id false=2*(digit a).writeHalf true := by
        simp [WriteGroup.visits,WriteGroup.half,CallMux.count,CallMux.half,RegisterCell.visits,digit]; omega
      rw [n] at z
      simpa [WriteGroup.cfg,WriteGroup.state,f,digit,w1,t1,fb,List.append_assoc] using z
  -- The region quiet checker examines each inlet within the entire marker bank.
  have quietAt {base n i : Nat} (h : QuietSegment.quietRegion d base n=true) (hi : i<n) :
      ∀ s : List Nat, ¬ checkpoint d ⟨.inlet (base+i) 1,s⟩=true := by
    intro s t
    have al := List.all_eq_true.mp h (2*i+1) (List.mem_range.mpr (by omega))
    simp only [Bool.not_eq_true'] at al
    change d.entries.contains (2*(base+i)+1)=true at t
    rw [show 2*(base+i)+1=2*base+(2*i+1) by omega] at t
    rw [al] at t; contradiction
  have writeInternal (b : Bool) (s : List Nat) : ¬ checkpoint d ⟨(digit a).write b,s⟩=true := by
    simp only [WriteGroup.groupQuiet,Bool.and_eq_true] at w0q w1q
    cases b
    · exact quietAt w0q.2 (by omega : 4*a.write0Id<4*a.w0.count) s
    · exact quietAt w1q.2 (by omega : 4*a.write1Id<4*a.w1.count) s
  have readInternal (s : List Nat) : ¬ checkpoint d ⟨(digit a).read,s⟩=true := by
    simp only [ReadGroup.groupQuiet,Bool.and_eq_true] at rq
    exact quietAt rq.1.2 (by omega : 6*a.readId+2<6*a.r.count) s
  refine ⟨?_,?_,writeInternal,readInternal⟩
  · intro b bs s rd
    have seg := read b bs s rd
    exact ⟨seg.metered,quiet_convert seg⟩
  · intro b bs s rd
    have seg := write b bs s rd
    refine ⟨_,⟨?_,rfl⟩,seg.metered,quiet_convert seg⟩
    simpa using rd.1

#print axioms stage_local
end MarbleCore.DecdStage
