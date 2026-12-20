import Checkpoint

namespace UMC.CM2Refinement

open UMC.CM2Dispatch
open UMC.CounterDispatch (Side physical replace)
open UMC.CounterLimbs (Direction capacity capacity_pow scan scan_length value value_lt_capacity)

structure Registers (α : Type) where
  a : α
  b : α
  deriving Repr, DecidableEq

def Registers.get (r : Registers α) : Side → α
  | .a => r.a
  | .b => r.b

def Registers.put (r : Registers α) (x : α) : Side → Registers α
  | .a => ⟨x,r.b⟩
  | .b => ⟨r.a,x⟩

def other : Side → Side
  | .a => .b
  | .b => .a

@[simp] theorem get_put_same (r : Registers α) (x : α) (side : Side) :
    (r.put x side).get side = x := by cases side <;> rfl

@[simp] theorem get_put_other (r : Registers α) (x : α) (side : Side) :
    (r.put x side).get (other side) = r.get (other side) := by cases side <;> rfl

structure Config where
  pc : Nat
  regs : Registers Nat
  deriving Repr, DecidableEq

/-- Arithmetic reference machine: no widths, carry, marbles, tags or timing.
    An absent instruction is halt, not overflow. -/
def step (p : Program) (c : Config) : Option Config :=
  match lookup p c.pc with
  | none => none
  | some (.inc r) => some ⟨c.pc+1,c.regs.put (c.regs.get r+1) r⟩
  | some (.dec r j) =>
    match c.regs.get r with
    | 0 => some ⟨c.pc+1,c.regs⟩
    | n+1 => some ⟨j,c.regs.put n r⟩

abbrev Words := Registers (List Bool)
abbrev Widths := Registers Nat

def Words.banks (w : Words) : UMC.CounterDispatch.Banks :=
  ⟨physical w.a, physical w.b⟩

theorem banks_put (w : Words) (word : List Bool) (r : Side) :
    Words.banks (w.put word r) = replace r (physical word) (physical (w.get (other r))) := by
  cases r <;> rfl

theorem banks_same (w : Words) (r : Side) :
    w.banks = replace r (physical (w.get r)) (physical (w.get (other r))) := by
  cases r <;> rfl

def Represents (widths : Widths) (c : Config) (w : Words) : Prop :=
  ∀ r, (w.get r).length = widths.get r ∧ value (w.get r) = c.regs.get r

def Fits (widths : Widths) (c : Config) : Prop :=
  ∀ r, c.regs.get r < 2 ^ widths.get r

def Positive (widths : Widths) : Prop := ∀ r, 0 < widths.get r

def observe (p : Program) (c : Config) (w : Words) : State :=
  arrive p c.pc w.banks (clearTags p.length)

theorem currentFits {widths : Widths} {c : Config} {w : Words}
    (ok : Represents widths c w) : Fits widths c := by
  intro r
  have h := value_lt_capacity (w.get r)
  rwa [capacity_pow,(ok r).1,(ok r).2] at h

theorem nonempty {widths : Widths} {c : Config} {w : Words}
    (ok : Represents widths c w) (widthOK : Positive widths) (r : Side) : w.get r ≠ [] := by
  intro h
  have len := (ok r).1
  rw [h] at len
  have := widthOK r
  simp at len
  omega

theorem writeRep {widths : Widths} {c : Config} {w : Words} {r : Side} {word : List Bool} {n pc : Nat}
    (ok : Represents widths c w) (sameLength : word.length = (w.get r).length) (stored : value word = n) :
    Represents widths ⟨pc,c.regs.put n r⟩ (w.put word r) := by
  intro s
  have a := ok .a
  have b := ok .b
  cases r <;> cases s <;> simp_all [Registers.put,Registers.get]

theorem observationAt {p : Program} {c : Config} (w : Words) (r : Side) {i : Instr}
    (wired : lookup p c.pc = some i) :
    observe p c w = .ready c.pc (replace r (physical (w.get r)) (physical (w.get (other r))))
      (clearTags p.length) := by
  unfold observe arrive
  rw [wired, banks_same w r]

/-- Head theorems use firstCheckpoint: even if the new PC equals the
    old one, the physical trace exited, rewired, and crossed this inlet again. -/
theorem single {p : Program} {c d : Config} {widths : Widths} {w : Words}
    (ok : Represents widths c w) (widthOK : Positive widths)
    (move : step p c = some d) (fits : Fits widths d) :
    ∃ next k, Represents widths d next ∧
      firstCheckpoint p k (observe p c w) = some (observe p d next) ∧
      ∀ i r, lookup p c.pc = some i → i.port.1 = r →
        next.get (other r) = w.get (other r) := by
  cases wire : lookup p c.pc with
  | none => simp [step,wire] at move
  | some instruction =>
    cases instruction with
    | inc r =>
      simp [step,wire] at move
      subst d
      have bounds := fits r
      have room : value (w.get r) + 1 < capacity (w.get r) := by
        rw [(ok r).2,capacity_pow,(ok r).1]
        simpa using bounds
      obtain ⟨walk,stored⟩ := incInstruction p c.pc r (physical (w.get (other r))) (w.get r) wire (nonempty ok widthOK r) room
      rw [(ok r).2] at stored
      refine ⟨w.put (scan .inc (w.get r)).bits r, 28+1+(scan .inc (w.get r)).visits+1+(44*c.pc+72+1),
        writeRep ok (scan_length .inc _) stored, ?_, ?_⟩
      · rw [observationAt w r wire]
        exact (by simpa only [observe,banks_put] using walk)
      · intro i s h hp
        cases h
        change r = s at hp
        subst s
        simp
    | dec r j =>
      cases z : c.regs.get r with
      | zero =>
        simp [step,wire,z] at move
        subst d
        have walk := zeroInstruction p c.pc j r (physical (w.get (other r))) (w.get r) wire
          (nonempty ok widthOK r) ((ok r).2.trans z)
        refine ⟨w, 28+1+(10+2*(w.get r).length+2*(w.get r).length+2)+1+(44*c.pc+72+1), ok, ?_, by intros; rfl⟩
        rw [observationAt w r wire]
        exact (by simpa only [observe,banks_same w r] using walk)
      | succ n =>
        simp [step,wire,z] at move
        subst d
        have pos : 0 < value (w.get r) := by rw [(ok r).2,z]; omega
        obtain ⟨walk, arithmetic⟩ := decInstruction p c.pc j r (physical (w.get (other r))) (w.get r) wire (nonempty ok widthOK r) pos
        have stored : value (scan .dec (w.get r)).bits = n := by
          rw [(ok r).2,z] at arithmetic
          omega
        refine ⟨w.put (scan .dec (w.get r)).bits r, 28+1+(10+(scan .dec (w.get r)).visits+6)+1+(44*c.pc+72+1),
          writeRep ok (scan_length .dec _) stored, ?_, ?_⟩
        · rw [observationAt w r wire]
          exact (by simpa only [observe,banks_put] using walk)
        · intro i s h hp
          cases h
          change r = s at hp
          subst s
          simp


theorem stop_iff {p : Program} {c : Config} {w : Words} :
    observe p c w = .stopped .halt w.banks (clearTags p.length) ↔ step p c = none := by
  cases wires : lookup p c.pc with
  | none => simp [observe,arrive,step,wires]
  | some i =>
    cases i with
    | inc r => simp [observe,arrive,step,wires]
    | dec r j => cases h : c.regs.get r <;> simp [observe,arrive,step,wires,h]

theorem fullInc {p : Program} {c : Config} {widths : Widths} {w : Words} {r : Side}
    (ok : Represents widths c w) (widthOK : Positive widths)
    (wired : lookup p c.pc = some (.inc r))
    (full : c.regs.get r + 1 = 2 ^ widths.get r) :
    ∃ changed k d, step p c = some d ∧ ¬ Fits widths d ∧ value changed = 0 ∧
      firstCheckpoint p k (observe p c w) =
        some (.stopped (.capacity r) (Words.banks (w.put changed r)) (armedAt p.length c.pc)) := by
  have edge : value (w.get r) + 1 = capacity (w.get r) := by
    rw [(ok r).2,capacity_pow,(ok r).1,full]
  obtain ⟨walk,wrap⟩ := capacityInstruction p c.pc r (physical (w.get (other r))) (w.get r)
    wired (nonempty ok widthOK r) edge
  refine ⟨(scan .inc (w.get r)).bits,28+1+((scan .inc (w.get r)).visits+2+10)+1,
    ⟨c.pc+1,c.regs.put (c.regs.get r+1) r⟩, by simp [step,wired], ?_, wrap, ?_⟩
  · intro noRoom
    have impossible := noRoom r
    simp [full] at impossible
  · rw [observationAt w r wired,banks_put]
    exact walk

/-- A finite *exact* sequence of arithmetic steps, with all reached
    configurations in range (the first one's fit follows from representation). -/
inductive Prefix (p : Program) (widths : Widths) : Config → List Config → Config → Prop
  | nil : Prefix p widths c [] c
  | cons : step p c = some mid → Fits widths mid → Prefix p widths mid rest d →
      Prefix p widths c (mid :: rest) d

/-- A witness at every checkpoint, not just final numerical agreement. -/
inductive Lifted (p : Program) (widths : Widths) : Config → Words → List Config → Config → Words → Nat → Prop
  | nil : Represents widths c w → Lifted p widths c w [] c w 0
  | cons : Represents widths c w →
      firstCheckpoint p k (observe p c w) = some (observe p mid v) →
      (∀ i r, lookup p c.pc = some i → i.port.1 = r → v.get (other r) = w.get (other r)) →
      Lifted p widths mid v rest d out n →
      Lifted p widths c w (mid :: rest) d out ((k+1)+n)

theorem prefixLift {p : Program} {widths : Widths} {c d : Config} {path : List Config}
    (h : Prefix p widths c path d) (widthOK : Positive widths) {w : Words}
    (ok : Represents widths c w) : ∃ out n, Lifted p widths c w path d out n := by
  induction h generalizing w with
  | nil => exact ⟨w,0,.nil ok⟩
  | cons move fits _ ih =>
    obtain ⟨v,k,newOK,first,idle⟩ := single ok widthOK move fits
    obtain ⟨out,n,later⟩ := ih newOK
    exact ⟨out,_,.cons ok first idle later⟩

theorem Lifted.executes {p : Program} {widths : Widths} {c d : Config} {w out : Words}
    {path : List Config} {n : Nat} (h : Lifted p widths c w path d out n) :
    UMC.CM2Dispatch.run p n (observe p c w) = some (observe p d out) ∧ Represents widths d out := by
  induction h with
  | nil ok => exact ⟨rfl,ok⟩
  | cons _ first _ _ ih => exact ⟨chain (firstRealizes first) ih.1,ih.2⟩

theorem prefixHalts {p : Program} {widths : Widths} {c d : Config} {path : List Config}
    (h : Prefix p widths c path d) (halt : step p d = none) (widthOK : Positive widths)
    {w : Words} (ok : Represents widths c w) :
    ∃ out n, Lifted p widths c w path d out n ∧ Represents widths d out ∧
      UMC.CM2Dispatch.run p n (observe p c w) = some (.stopped .halt out.banks (clearTags p.length)) := by
  obtain ⟨out,n,lift⟩ := prefixLift h widthOK ok
  have execution := lift.executes
  exact ⟨out,n,lift,execution.2,execution.1.trans (congrArg some (stop_iff.mpr halt))⟩

theorem highZeros (xs : List Bool) (n : Nat) :
    value (xs ++ List.replicate n false) = value xs := by
  have zeroWord : ∀ m, value (List.replicate m false) = 0 := by
    intro m
    induction m with
    | zero => rfl
    | succ m ih => simp [List.replicate_succ, value, ih]
  induction xs with
  | nil => simpa [value] using zeroWord n
  | cons b tail ih => simp [value,ih]

def extend (w : Words) (extra : Widths) : Words :=
  ⟨w.a ++ List.replicate extra.a false, w.b ++ List.replicate extra.b false⟩

def wider (widths extra : Widths) : Widths := ⟨widths.a + extra.a, widths.b + extra.b⟩

theorem extendRep {widths : Widths} {c : Config} {w : Words} (ok : Represents widths c w)
    (extra : Widths) : Represents (wider widths extra) c (extend w extra) := by
  intro r
  have ⟨length,value⟩ := ok r
  cases r <;> simp_all [extend,wider,Registers.get,highZeros]

theorem Prefix.extend {p : Program} {widths : Widths} {c d : Config} {path : List Config}
    (h : Prefix p widths c path d) (extra : Widths) : Prefix p (wider widths extra) c path d := by
  induction h with
  | nil => exact .nil
  | cons move fits _ ih =>
    refine .cons move (fun r => Nat.lt_of_lt_of_le (fits r) ?_) ih
    cases r <;> simp only [Registers.get,wider] <;> exact Nat.pow_le_pow_right (by decide) (by omega)

theorem extension {p : Program} {widths : Widths} {c d : Config} {path : List Config}
    (h : Prefix p widths c path d) (widthOK : Positive widths) {w : Words}
    (ok : Represents widths c w) (extra : Widths) :
    ∃ out n, Lifted p (wider widths extra) c (extend w extra) path d out n := by
  refine prefixLift (h.extend extra) ?_ (extendRep ok extra)
  intro r
  have pos := widthOK r
  cases r <;> simp [Registers.get,wider] at * <;> omega


def digits : Nat → Nat → List Bool
  | 0, _ => []
  | width+1, n => (n % 2 == 1) :: digits width (n / 2)

theorem digits_length (width n : Nat) : (digits width n).length = width := by
  induction width generalizing n with
  | zero => rfl
  | succ k ih => simp [digits,ih]

theorem digits_value {width n : Nat} (fits : n < 2 ^ width) : value (digits width n) = n := by
  induction width generalizing n with
  | zero =>
    have z : n = 0 := by simpa using fits
    subst n
    rfl
  | succ k ih =>
    have bound : n / 2 < 2 ^ k := by rw [Nat.pow_succ] at fits; omega
    have bit : n % 2 < 2 := Nat.mod_lt _ (by decide)
    simp only [digits,value,ih bound,beq_iff_eq]
    split <;> omega

def encode (widths : Widths) (c : Config) : Words :=
  ⟨digits widths.a c.regs.a, digits widths.b c.regs.b⟩

theorem encodeRep {widths : Widths} {c : Config} (fits : Fits widths c) :
    Represents widths c (encode widths c) := by
  intro r
  cases r
  · exact ⟨digits_length _ _, digits_value (fits .a)⟩
  · exact ⟨digits_length _ _, digits_value (fits .b)⟩

/-- Finite reference paths without any machine-width dependency. -/
inductive SourcePath (p : Program) : Config → List Config → Config → Prop
  | nil : SourcePath p c [] c
  | cons : step p c = some mid → SourcePath p mid rest d → SourcePath p c (mid :: rest) d

def fitsBits (n : Nat) : Nat := n+1

theorem fitsBits_ok (n : Nat) : n < 2 ^ fitsBits n := by
  unfold fitsBits
  induction n with
  | zero => decide
  | succ n ih =>
    rw [Nat.pow_succ, Nat.pow_succ] at *
    have pos : 0 < 2 ^ n := Nat.two_pow_pos n
    omega

theorem eachFits (c : Config) : Fits ⟨fitsBits c.regs.a,fitsBits c.regs.b⟩ c := by
  intro r
  cases r <;> apply fitsBits_ok

def maxWidth (x y : Widths) : Widths := ⟨max x.a y.a,max x.b y.b⟩

theorem fitMax {widths after : Widths} {c : Config} (h : Fits widths c) :
    Fits (maxWidth widths after) c := by
  intro r
  apply Nat.lt_of_lt_of_le (h r)
  cases r <;> exact Nat.pow_le_pow_right (by decide) (Nat.le_max_left _ _)

theorem maxWider (a b : Widths) : maxWidth a b = wider a ⟨b.a-a.a,b.b-a.b⟩ := by
  cases a
  cases b
  simp only [maxWidth,wider,Registers.mk.injEq]
  omega

theorem SourcePath.allocate {p : Program} {c d : Config} {path : List Config}
    (h : SourcePath p c path d) :
    ∃ widths, Positive widths ∧ Fits widths c ∧ Prefix p widths c path d := by
  induction h with
  | @nil c =>
    exact ⟨⟨fitsBits c.regs.a,fitsBits c.regs.b⟩,by intro r; cases r <;> exact Nat.zero_lt_succ _,
      eachFits c,.nil⟩
  | @cons c mid rest d m _ ih =>
    obtain ⟨prev,pos,fit,bounded⟩ := ih
    let added : Widths := ⟨fitsBits c.regs.a, fitsBits c.regs.b⟩
    refine ⟨maxWidth prev added, ?_, ?_, .cons m (fitMax fit) ?_⟩
    · intro r
      have hpos := pos r
      cases r <;> simp only [maxWidth,Registers.get] at * <;> omega
    · have same : maxWidth prev added = maxWidth added prev := by
        simp [maxWidth,Nat.max_comm]
      rw [same]
      exact fitMax (eachFits c)
    · rw [maxWider]
      exact bounded.extend _

/-- Offline existence of an adequate finite board for every finite
    source trace. It does not choose a board for an unknown future run. -/
theorem finiteTrace {p : Program} {c d : Config} {path : List Config}
    (h : SourcePath p c path d) :
    ∃ width out n, Positive width ∧
      Lifted p width c (encode width c) path d out n ∧
      UMC.CM2Dispatch.run p n (observe p c (encode width c)) = some (observe p d out) ∧
      Represents width d out := by
  obtain ⟨width,positive,fits,bounds⟩ := h.allocate
  obtain ⟨out,n,lift⟩ := prefixLift bounds positive (encodeRep fits)
  exact ⟨width,out,n,positive,lift,lift.executes⟩

/-- Output correctness: the literal halt keeps both resulting counter
    words, not only an acceptance bit. -/
theorem finiteHaltingTrace {p : Program} {c d : Config} {path : List Config}
    (h : SourcePath p c path d) (halt : step p d = none) :
    ∃ width out n, Positive width ∧
      Lifted p width c (encode width c) path d out n ∧
      UMC.CM2Dispatch.run p n (observe p c (encode width c)) =
        some (.stopped .halt out.banks (clearTags p.length)) ∧
      Represents width d out := by
  obtain ⟨width,out,n,pos,lift,run,stored⟩ := finiteTrace h
  exact ⟨width,out,n,pos,lift,run.trans (congrArg some (stop_iff.mpr halt)),stored⟩

/-- A first-checkpoint segment obtained above genuinely hides no other
    checkpoint. This covers extended boards, without claiming equal
    microstates or latency after adding high zero limbs. -/
theorem noSkipped {p : Program} {c d : Config} {w out : Words} {k t : Nat} {state : State}
    (walk : firstCheckpoint p k (observe p c w) = some (observe p d out))
    (early : t < k) (seen : UMC.CM2Dispatch.run p (t+1) (observe p c w) = some state) :
    state.isCheckpoint = false := by
  cases test : state.isCheckpoint
  · rfl
  · have split : k = t + ((k-t-1)+1) := by omega
    rw [split] at walk
    exact False.elim (noEarlierCheckpoint walk seen test)

theorem wordDetermined (left right : List Bool)
    (len : left.length = right.length) (same : value left = value right) : left = right := by
  induction left generalizing right with
  | nil => cases right <;> simp_all
  | cons b bs ih =>
    cases right with
    | nil => simp at len
    | cons d ds =>
      simp only [List.length_cons,Nat.succ.injEq] at len
      have tails : value bs = value ds := by
        cases b <;> cases d <;> simp [value] at same <;> omega
      have heads : b = d := by
        cases b <;> cases d <;> simp [value] at same ⊢ <;> omega
      rw [heads,ih ds len tails]

theorem uniqueRepresentation {widths : Widths} {c : Config} {w v : Words}
    (left : Represents widths c w) (right : Represents widths c v) : w = v := by
  have a := wordDetermined w.a v.a ((left .a).1.trans (right .a).1.symm)
    ((left .a).2.trans (right .a).2.symm)
  have b := wordDetermined w.b v.b ((left .b).1.trans (right .b).1.symm)
    ((left .b).2.trans (right .b).2.symm)
  cases w
  cases v
  simpa using And.intro a b

/-- At any corresponding checkpoint along the same trace, the concrete
    wider payload is exactly the narrow payload plus high zero limbs.
    This is stronger than agreement only after numerical decoding. -/
theorem preciseExtension {widths extra : Widths} {c : Config} {w v : Words}
    (narrow : Represents widths c w) (wide : Represents (wider widths extra) c v) :
    v = extend w extra := uniqueRepresentation wide (extendRep narrow extra)

#print axioms single
#print axioms stop_iff
#print axioms fullInc
#print axioms prefixLift
#print axioms Lifted.executes
#print axioms prefixHalts
#print axioms extension
#print axioms digits_value
#print axioms finiteTrace
#print axioms finiteHaltingTrace
#print axioms noSkipped
#print axioms preciseExtension

end UMC.CM2Refinement
