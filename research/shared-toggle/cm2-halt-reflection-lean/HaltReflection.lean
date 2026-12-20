import CM2Refinement

namespace UMC.CM2HaltReflection

open UMC.CM2Dispatch
open UMC.CM2Refinement
open UMC.CounterDispatch (Side Banks)


/-- An unfitting next configuration can only be caused by increasing
    an already full register. Both forms of decrement preserve fit. -/
theorem rejected {p : Program} {widths : Widths} {c d : Config}
    (oldOK : Fits widths c) (next : step p c = some d) (bad : ¬ Fits widths d) :
    ∃ side, lookup p c.pc = some (.inc side) ∧ c.regs.get side+1 = 2^widths.get side := by
  cases ins : lookup p c.pc with
  | none => simp [step,ins] at next
  | some i =>
    cases i with
    | inc r =>
      simp [step,ins] at next
      subst d
      have old := oldOK r
      have bound : ¬ c.regs.get r + 1 < 2 ^ widths.get r := by
        intro good
        apply bad
        intro s
        have a := oldOK .a
        have b := oldOK .b
        cases r <;> cases s <;> simp_all [Registers.put,Registers.get]
      exact ⟨r,rfl,by omega⟩
    | dec r j =>
      cases read : c.regs.get r with
      | zero =>
        simp [step,ins,read] at next
        subst d
        exact False.elim (bad oldOK)
      | succ n =>
        simp [step,ins,read] at next
        subst d
        apply False.elim
        apply bad
        intro s
        have oldA := oldOK .a
        have oldB := oldOK .b
        cases r <;> cases s <;> simp [Registers.put,Registers.get] at * <;> omega

theorem stoppedPositive (p : Program) (r : Stop) (banks : Banks) (tags : List Nat) (n : Nat) :
    UMC.CM2Dispatch.run p (n+1) (.stopped r banks tags) = none := rfl

theorem haltNoSuffix {p : Program} {n : Nat} {why : Stop} {banks final : Banks} {tags done : List Nat}
    (exec : UMC.CM2Dispatch.run p n (.stopped why banks tags) = some (.stopped .halt final done)) :
    n = 0 ∧ why = .halt ∧ banks = final ∧ tags = done := by
  cases n with
  | zero => simpa [UMC.CM2Dispatch.run] using exec
  | succ n => rw [stoppedPositive] at exec; contradiction

/-- Consume a returning first checkpoint from an observed halt trace.
    If the halt were at a smaller delay it would itself violate the
    no-earlier-checkpoint guarantee. At or after the checkpoint the
    deterministic run equation yields the literal suffix. -/
theorem haltAfterFirst {p : Program} {n k : Nat} {start next : State} {out : Banks} {tags : List Nat}
    (ready : ∃ pc b t, start = .ready pc b t)
    (seg : firstCheckpoint p k start = some next)
    (exec : UMC.CM2Dispatch.run p n start = some (.stopped .halt out tags)) :
    ∃ rem, n = (k+1)+rem ∧ UMC.CM2Dispatch.run p rem next = some (.stopped .halt out tags) := by
  cases n with
  | zero =>
    obtain ⟨pc,b,t,eq⟩ := ready
    simp [eq,UMC.CM2Dispatch.run] at exec
  | succ n =>
    have enough : k ≤ n := by
      by_cases e : k ≤ n
      · exact e
      · have h : k = n+((k-n-1)+1) := by omega
        rw [h] at seg
        exact False.elim (noEarlierCheckpoint seg exec rfl)
    let rem := n-k
    have eq : n+1 = (k+1)+rem := by dsimp [rem]; omega
    refine ⟨rem,eq,?_⟩
    rw [eq,run_append,firstRealizes seg] at exec
    exact exec

theorem capacityCannotHalt {p : Program} {c : Config} {widths : Widths} {w : Words} {r : Side}
    {ticks : Nat} {out : Banks} {tags : List Nat}
    (sized : Positive widths) (written : Represents widths c w)
    (wired : lookup p c.pc = some (.inc r))
    (full : c.regs.get r+1 = 2^widths.get r) :
    UMC.CM2Dispatch.run p ticks (UMC.CM2Refinement.observe p c w) ≠ some (.stopped .halt out tags) := by
  intro exec
  obtain ⟨changed,k,d,source,over,zero,cap⟩ := fullInc written sized wired full
  obtain ⟨_,_,rest⟩ := haltAfterFirst ⟨_,_,_,observationAt w r wired⟩ cap exec
  have impossible := (haltNoSuffix rest).2.1
  contradiction

/-- Reflection of every observed ideal-board halt, not just preselected
    successful source traces. In addition to the canonical source
    halt, the witness recovers the exact times and arithmetic outputs. -/
theorem reflects {p : Program} {widths : Widths} {ticks : Nat} {c : Config} {w : Words}
    {reported : Banks} {tags : List Nat}
    (sized : Positive widths) (written : Represents widths c w)
    (physicalHalt : UMC.CM2Dispatch.run p ticks (UMC.CM2Refinement.observe p c w) = some (.stopped .halt reported tags)) :
    ∃ d path out, SourcePath p c path d ∧ step p d = none ∧
      Lifted p widths c w path d out ticks ∧ Represents widths d out ∧
      reported = out.banks ∧ tags = clearTags p.length := by
  induction ticks using Nat.strongRecOn generalizing c w with
  | ind ticks ih =>
    cases ref : step p c with
    | none =>
      have atHalt := (stop_iff (p := p) (c := c) (w := w)).mpr ref
      rw [atHalt] at physicalHalt
      obtain ⟨zero,_,data,clean⟩ := haltNoSuffix physicalHalt
      subst ticks
      exact ⟨c,[],w,.nil,ref,.nil written,written,data.symm,clean.symm⟩
    | some d =>
      by_cases room : Fits widths d
      · obtain ⟨out,k,still,first,idle⟩ := single written sized ref room
        have ready : ∃ pc b t, UMC.CM2Refinement.observe p c w = .ready pc b t := by
          cases wire : lookup p c.pc with
          | none => simp [step,wire] at ref
          | some i => exact ⟨_,_,_,observationAt w i.port.1 wire⟩
        obtain ⟨rem,eq,rest⟩ := haltAfterFirst ready first physicalHalt
        have fewer : rem < ticks := by omega
        obtain ⟨fin,path,last,source,halt,lift,bits,data,clean⟩ := ih rem fewer still rest
        refine ⟨fin,d::path,last,.cons ref source,halt,?_ ,bits,data,clean⟩
        rw [eq]
        exact .cons written first idle lift
      · obtain ⟨side,wired,full⟩ := rejected (currentFits written) ref room
        exact False.elim (capacityCannotHalt sized written wired full physicalHalt)

/-- Canonical independent arithmetic input with the exact binary encoding. -/
theorem canonicalHalt {p : Program} {widths : Widths} {ticks : Nat} {c : Config}
    {reported : Banks} {tags : List Nat}
    (sized : Positive widths) (fits : Fits widths c)
    (seen : UMC.CM2Dispatch.run p ticks (UMC.CM2Dispatch.init p c.pc (digits widths.a c.regs.a) (digits widths.b c.regs.b)) =
      some (.stopped .halt reported tags)) :
    ∃ d path out, SourcePath p c path d ∧ step p d = none ∧
      Lifted p widths c (encode widths c) path d out ticks ∧ Represents widths d out ∧
      reported = out.banks ∧ tags = clearTags p.length :=
  reflects sized (encodeRep fits) seen

/-- Read only the first physical replica at each limb. Canonical
    representation in the reflected theorem establishes both replicas
    agree and the operation tags are restored; this decoder does not
    turn malformed internal or capacity states into a source result. -/
def decode (bank : UMC.CounterDispatch.Parked) : Nat :=
  UMC.CounterLimbs.value (bank.memory.map UMC.CounterLimbs.Limb.a)

@[simp] theorem decodePhysical (word : List Bool) :
    decode (UMC.CounterDispatch.physical word) = UMC.CounterLimbs.value word := by
  induction word with
  | nil => rfl
  | cons bit rest ih =>
    simp only [decode,UMC.CounterDispatch.physical,UMC.CounterLimbs.paired,List.map_cons,
      UMC.CounterLimbs.Limb.pair,UMC.CounterLimbs.value] at *
    rw [ih]

theorem reflectsReadback {p : Program} {widths : Widths} {ticks : Nat} {c : Config}
    {reported : Banks} {tags : List Nat}
    (sized : Positive widths) (fits : Fits widths c)
    (seen : UMC.CM2Dispatch.run p ticks (UMC.CM2Dispatch.init p c.pc (digits widths.a c.regs.a)
      (digits widths.b c.regs.b)) = some (.stopped .halt reported tags)) :
    ∃ d path, SourcePath p c path d ∧ step p d = none ∧
      d.regs = ⟨decode reported.a,decode reported.b⟩ ∧ tags = clearTags p.length := by
  obtain ⟨d,path,out,source,finished,_,answers,data,clean⟩ := canonicalHalt sized fits seen
  refine ⟨d,path,source,finished,?_,clean⟩
  rw [data]
  simp only [Words.banks,decodePhysical]
  have a := (answers .a).2.symm
  have b := (answers .b).2.symm
  cases d with
  | mk pc regs => cases regs; simpa using And.intro a b

private theorem initialRep {p : Program} {widths : Widths} {c d : Config}
    {w out : Words} {path : List Config} {ticks : Nat}
    (lift : Lifted p widths c w path d out ticks) : Represents widths c w := by
  cases lift with
  | nil represented => exact represented
  | cons represented _ _ _ => exact represented

/-- Final output-preserving correspondence for the family of all
    finite adequate-width boards. The existential width is not a
    computed online resource bound and no single finite board is universal. -/
theorem familyHaltIff (p : Program) (c : Config) (output : Registers Nat) :
    (∃ d path, SourcePath p c path d ∧ step p d = none ∧ d.regs = output) ↔
    (∃ (widths : Widths) (ticks : Nat) (actual : Banks) (tags : List Nat),
      Positive widths ∧ Fits widths c ∧
      UMC.CM2Dispatch.run p ticks
        (UMC.CM2Dispatch.init p c.pc (digits widths.a c.regs.a) (digits widths.b c.regs.b)) =
        some (.stopped .halt actual tags) ∧ output = ⟨decode actual.a,decode actual.b⟩) := by
  constructor
  · rintro ⟨d,path,source,halts,result⟩
    obtain ⟨width,out,n,sized,lift,seen,rep⟩ := finiteHaltingTrace source halts
    refine ⟨width,n,out.banks,clearTags p.length,sized,currentFits (initialRep lift),seen,?_⟩
    rw [← result]
    simp only [Words.banks,decodePhysical]
    have a := (rep .a).2.symm
    have b := (rep .b).2.symm
    cases d with
    | mk pc regs => cases regs; simpa using And.intro a b
  · rintro ⟨width,n,out,tags,sized,fits,seen,data⟩
    obtain ⟨d,path,source,halts,result,_⟩ := reflectsReadback sized fits seen
    exact ⟨d,path,source,halts,result.trans data.symm⟩

#print axioms rejected
#print axioms haltNoSuffix
#print axioms haltAfterFirst
#print axioms capacityCannotHalt
#print axioms reflects
#print axioms canonicalHalt
#print axioms reflectsReadback
#print axioms familyHaltIff

end UMC.CM2HaltReflection
