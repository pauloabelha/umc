import RegisterFlagLogic
import RegisterALUWord
import BidirectionalSeries

/-! Complete single-traversal word arithmetic and bitwise logic. Distinct
    local completion rails preserve operation identity at every digit.
    Each actual cell retains the same defined RegCell A/B stores, and
    no host selects an opcode or carry at intermediate boundaries. -/
set_option maxRecDepth 60000
set_option maxHeartbeats 0
namespace MarbleCore.RegisterFlagWord
open PriorArt Certificate Common RippleSeries RippleMeter BidirectionalSeries

inductive Mode where
  | add | sub | and | or | xor | cmp | eq | shl
  deriving DecidableEq, Repr

abbrev Cell := RegisterFlagLogic.Op
abbrev Operand := Nat → Bool
def shift (a : Operand) : Operand := fun i => a (i+1)

def arithOp (m : Mode) (c : Bool) : Cell :=
  match m,c with
  | .add,false => .add0
  | .add,true => .add1
  | .sub,false => .sub0
  | .sub,true => .sub1
  | .and,_ => .and
  | .or,_ => .or
  | .xor,_ => .xor
  | .cmp,false => .cmp0
  | .cmp,true => .cmp1
  | .eq,false => .eq0
  | .eq,true => .eq1
  | .shl,false => .shl0
  | .shl,true => .shl1

def terminal (m : Mode) (c : Bool) : Nat :=
  match m with
  | .add => c.toNat
  | .sub => 2+c.toNat
  | .and => 4
  | .or => 5
  | .xor => 6
  | .cmp => 7+c.toNat
  | .eq => 9+c.toNat
  | .shl => 11+c.toNat

def localPort (m : Mode) (c : Bool) : Nat :=
  match m with
  | .add => 8+c.toNat
  | .sub => 13+c.toNat
  | .and => 10
  | .or => 11
  | .xor => 12
  | .cmp => 15+c.toNat
  | .eq => 17+c.toNat
  | .shl => 19+c.toNat

def flag (m : Mode) (a b c : Bool) : Bool :=
  match m with
  | .add => RegisterFlagLogic.carryBit a b c
  | .sub => RegisterFlagLogic.borrowBit a b c
  | .cmp => RegisterFlagLogic.borrowBit a b c
  | .eq => c && (a == b)
  | .shl => b
  | _ => false

def bit (m : Mode) (a b c : Bool) : Bool :=
  match m with
  | .add => RegisterFlagLogic.resultBit a b c
  | .sub => RegisterFlagLogic.differenceBit a b c
  | .and => a && b
  | .or => a || b
  | .xor => a != b
  | .cmp | .eq => b
  | .shl => c

def entryWord : Nat → Mode → Bool → Position
  | 0,m,c => .exit (terminal m c)
  | n+1,m,c => shiftPos (364*n) (fun e => .exit e) (RegisterFlagLogic.entry (arithOp m c))

/-- Final outputs: add0/1, sub0/1, AND, OR, XOR, fault=7.
    External per-digit R/W results begin at 8. -/
def externalExit (k p : Nat) : Position := .exit (16+8*k+p)

def connect (n : Nat) (e : Nat) : Position :=
  if e < 8 then externalExit n e
  else if e < 10 then entryWord n .add (e == 9)
  else if e == 10 then entryWord n .and false
  else if e == 11 then entryWord n .or false
  else if e == 12 then entryWord n .xor false
  else if e < 15 then entryWord n .sub (e == 14)
  else if e < 17 then entryWord n .cmp (e == 16)
  else if e < 19 then entryWord n .eq (e == 18)
  else if e < 21 then entryWord n .shl (e == 20)
  else if e < 23 then .exit (13+(e-21))
  else .exit 15

def rightOp (c : Bool) : Cell := if c then .shr1 else .shr0

def entryRight : Nat → Bool → Position
  | 0,c => .exit (13+c.toNat)
  | _+1,c => RegisterFlagLogic.entry (rightOp c)

def rightConnect (n : Nat) (e : Nat) : Position :=
  if e = 13 then shiftPos (364*n) Position.exit (RegisterFlagLogic.entry .shr0)
  else if e = 14 then shiftPos (364*n) Position.exit (RegisterFlagLogic.entry .shr1)
  else .exit e

def wordAux (total : Nat) : Nat → Circuit
  | 0 => ⟨[],16+8*total⟩
  | n+1 => attachBoth (wordAux total n) RegisterFlagLogic.circuit (rightConnect n) (connect n)

def wordCircuit (w : Nat) : Circuit := wordAux w w

@[simp] theorem wordAux_size (total n : Nat) :
    (wordAux total n).sites.length = 364*n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    simp [wordAux,attachBoth,attach,ih,RegisterFlagLogic.circuit_size]
    omega

@[simp] theorem wordAux_exits (total n : Nat) : (wordAux total n).exitCount = 16+8*total := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

def load : Nat → Operand → Operand → List Nat
  | 0,_,_ => []
  | n+1,a,b => load n (shift a) (shift b) ++ RegisterFlagLogic.pairReady (a 0) (b 0)

@[simp] theorem load_count (n : Nat) (a b : Operand) : (load n a b).length = 364*n := by
  induction n generalizing a b with
  | zero => rfl
  | succ n ih =>
    simp [load,ih,RegisterFlagLogic.pairReady_size]
    omega

def finalFlag : Nat → Mode → Operand → Operand → Bool → Bool
  | 0,_,_,_,c => c
  | n+1,m,a,b,c => finalFlag n m (shift a) (shift b) (flag m (a 0) (b 0) c)

def resultOperand : Nat → Mode → Operand → Operand → Bool → Operand
  | 0,_,_,_,_ => fun _ => false
  | n+1,m,a,b,c => fun i => match i with
    | 0 => bit m (a 0) (b 0) c
    | j+1 => resultOperand n m (shift a) (shift b) (flag m (a 0) (b 0) c) j

def wordCost : Nat → Mode → Operand → Operand → Bool → Nat
  | 0,_,_,_,_ => 0
  | n+1,m,a,b,c => RegisterFlagLogic.visits (a 0) (b 0) (arithOp m c) +
      wordCost n m (shift a) (shift b) (flag m (a 0) (b 0) c)

def wordHalf : Nat → Mode → Operand → Operand → Bool → Nat
  | 0,_,_,_,_ => 0
  | n+1,m,a,b,c => RegisterFlagLogic.perKind (a 0) (b 0) (arithOp m c) +
      wordHalf n m (shift a) (shift b) (flag m (a 0) (b 0) c)

theorem local_finish (m : Mode) (a b c : Bool) :
    RegisterFlagLogic.finishState a b (arithOp m c) =
      ⟨.exit (localPort m (flag m a b c)), RegisterFlagLogic.pairReady a (bit m a b c)⟩ := by
  cases m <;> cases c <;> cases a <;> cases b <;> rfl

theorem carry_connect (n : Nat) (m : Mode) (c : Bool) :
    connect n (localPort m c) = entryWord n m c := by
  cases n <;> cases m <;> cases c <;> rfl

theorem local_meter (a b : Bool) (op : Cell) :
    meter RegisterFlagLogic.circuit (RegisterFlagLogic.visits a b op) (RegisterFlagLogic.beginState a b op) =
      some ⟨RegisterFlagLogic.finishState a b op,
        RegisterFlagLogic.perKind a b op, RegisterFlagLogic.perKind a b op⟩ := by
  obtain ⟨_,es,rr,len,hs,hl,_⟩ := RegisterFlagLogic.honesty a b op
  rw [RegisterFlagLogic.flatten_exact] at rr
  have k := RegisterALUWord.meter_replay rr
  rwa [len,hs,hl] at k

theorem word_meter (total n : Nat) (m : Mode) (a b : Operand) (c : Bool) :
    meter (wordAux total n) (wordCost n m a b c) ⟨entryWord n m c,load n a b⟩ =
      some ⟨⟨.exit (terminal m (finalFlag n m a b c)),
        load n a (resultOperand n m a b c)⟩,wordHalf n m a b c,wordHalf n m a b c⟩ := by
  induction n generalizing a b c with
  | zero => rfl
  | succ n ih =>
    let hi := wordAux total n
    let lo := RegisterFlagLogic.circuit
    let hstore := load n (shift a) (shift b)
    have len : hstore.length = hi.sites.length := by simp [hi,hstore]
    let start := RegisterFlagLogic.beginState (a 0) (b 0) (arithOp m c)
    let fin := RegisterFlagLogic.finishState (a 0) (b 0) (arithOp m c)
    have low := both_low_meter hi lo (rightConnect n) (connect n) hstore
      (RegisterFlagLogic.visits (a 0) (b 0) (arithOp m c)) start _ len (local_meter (a 0) (b 0) (arithOp m c))
    have startEq : liftLow (remap hi (rightConnect n)) (connect n) hstore start =
        ⟨entryWord (n+1) m c,load (n+1) a b⟩ := by
      cases m <;> cases c <;> simp [liftLow,hi,start,entryWord,load,hstore,shiftPos,
        RegisterFlagLogic.beginState,arithOp,RegisterFlagLogic.entry,RegisterFlagLogic.opCode,
        RegisterFlagLogic.entryMap,RegisterFlagLogic.positionCode]
    have mid : liftLow (remap hi (rightConnect n)) (connect n) hstore fin =
        liftBothHigh hi (rightConnect n) (RegisterFlagLogic.pairReady (a 0) (bit m (a 0) (b 0) c))
          ⟨entryWord n m (flag m (a 0) (b 0) c),hstore⟩ := by
      unfold fin
      rw [local_finish]
      simp only [liftLow,liftBothHigh,liftHigh,liftRemap,shiftPos,carry_connect,List.nil_append]
      generalize flag m (a 0) (b 0) c = f
      cases n <;> cases m <;> cases f <;> simp [entryWord,arithOp,RegisterFlagLogic.entry,
        RegisterFlagLogic.opCode,RegisterFlagLogic.entryMap,RegisterFlagLogic.positionCode,shiftPos,
        rightConnect,terminal] <;> rfl
    rw [startEq] at low
    change meter (attachBoth hi lo (rightConnect n) (connect n)) (RegisterFlagLogic.visits (a 0) (b 0) (arithOp m c))
      ⟨entryWord (n+1) m c,load (n+1) a b⟩ =
        some ⟨liftLow (remap hi (rightConnect n)) (connect n) hstore fin,RegisterFlagLogic.perKind (a 0) (b 0) (arithOp m c),
          RegisterFlagLogic.perKind (a 0) (b 0) (arithOp m c)⟩ at low
    rw [mid] at low
    have high := both_high_meter hi lo (rightConnect n) (connect n)
      (RegisterFlagLogic.pairReady (a 0) (bit m (a 0) (b 0) c))
      (wordCost n m (shift a) (shift b) (flag m (a 0) (b 0) c))
      ⟨entryWord n m (flag m (a 0) (b 0) c),hstore⟩ _ len
      (ih (shift a) (shift b) (flag m (a 0) (b 0) c))
    have unchanged : rightConnect n (terminal m (finalFlag n m (shift a) (shift b) (flag m (a 0) (b 0) c))) =
        .exit (terminal m (finalFlag n m (shift a) (shift b) (flag m (a 0) (b 0) c))) := by
      generalize finalFlag n m (shift a) (shift b) (flag m (a 0) (b 0) c) = f
      cases m <;> cases f <;> rfl
    have heq : liftBothHigh hi (rightConnect n)
        (RegisterFlagLogic.pairReady (a 0) (bit m (a 0) (b 0) c))
        ⟨.exit (terminal m (finalFlag n m (shift a) (shift b) (flag m (a 0) (b 0) c))),
         load n (shift a) (resultOperand n m (shift a) (shift b) (flag m (a 0) (b 0) c))⟩ =
        ⟨.exit (terminal m (finalFlag (n+1) m a b c)),load (n+1) a (resultOperand (n+1) m a b c)⟩ := by
      simp only [liftBothHigh,liftHigh,liftRemap,liftLow,shiftPos,List.nil_append,unchanged]
      rfl
    simp only [liftResult] at high
    rw [heq] at high
    exact meter_append (attachBoth hi lo (rightConnect n) (connect n)) _ _ _ _ _ low high

theorem word_first (n : Nat) (m : Mode) (a b : Operand) (c : Bool) :
    FirstExit (advance (wordCircuit (n+1))) (fun s => ready s = true)
      ⟨entryWord (n+1) m c,load (n+1) a b⟩
      ⟨.exit (terminal m (finalFlag (n+1) m a b c)),load (n+1) a (resultOperand (n+1) m a b c)⟩
      (wordCost (n+1) m a b c) := by
  apply run_first _ (RegisterALUWord.meter_runs (word_meter (n+1) (n+1) m a b c)) rfl
  cases ha : (a 0) <;> cases hb : (b 0) <;> cases m <;> cases c <;>
    simp [ha,hb,wordCost,RegisterFlagLogic.visits,RegisterFlagLogic.perKind,arithOp] <;> omega

def value : Nat → Operand → Nat
  | 0,_ => 0
  | n+1,a => (a 0).toNat + 2*value n (shift a)

theorem addition (n : Nat) (a b : Operand) (c : Bool) :
    value n (resultOperand n .add a b c) + 2^n*(finalFlag n .add a b c).toNat =
      value n a+value n b+c.toNat := by
  induction n generalizing a b c with
  | zero => simp [value,finalFlag]
  | succ n ih =>
    have h := ih (shift a) (shift b) (flag .add (a 0) (b 0) c)
    have loc := RegisterFlagLogic.arithmetic_bit (a 0) (b 0) c
    change (bit .add (a 0) (b 0) c).toNat + 2*value n
      (resultOperand n .add (shift a) (shift b) (flag .add (a 0) (b 0) c)) +
      2^(n+1)*(finalFlag n .add (shift a) (shift b) (flag .add (a 0) (b 0) c)).toNat = _
    rw [Nat.pow_succ,Nat.mul_comm (2^n) 2,Nat.mul_assoc]
    simp only [value,bit,flag] at *
    omega

theorem subtraction (n : Nat) (a b : Operand) (c : Bool) :
    value n b + 2^n*(finalFlag n .sub a b c).toNat =
      value n a+c.toNat+value n (resultOperand n .sub a b c) := by
  induction n generalizing a b c with
  | zero => simp [value,finalFlag]
  | succ n ih =>
    have h := ih (shift a) (shift b) (flag .sub (a 0) (b 0) c)
    have loc := RegisterFlagLogic.subtraction_bit (a 0) (b 0) c
    change (b 0).toNat + 2*value n (shift b) +
      2^(n+1)*(finalFlag n .sub (shift a) (shift b) (flag .sub (a 0) (b 0) c)).toNat =
      (a 0).toNat + 2*value n (shift a)+c.toNat+
      ((bit .sub (a 0) (b 0) c).toNat+2*value n (resultOperand n .sub (shift a) (shift b) (flag .sub (a 0) (b 0) c)))
    rw [Nat.pow_succ,Nat.mul_comm (2^n) 2,Nat.mul_assoc]
    simp only [bit,flag] at *
    omega

theorem half_cost (n : Nat) (m : Mode) (a b : Operand) (c : Bool) :
    2*wordHalf n m a b c = wordCost n m a b c := by
  induction n generalizing a b c with
  | zero => rfl
  | succ n ih =>
    have h := ih (shift a) (shift b) (flag m (a 0) (b 0) c)
    simp only [wordHalf,wordCost,RegisterFlagLogic.visits]
    omega

theorem room_cost (n : Nat) (m : Mode) (a b : Operand) (c : Bool) :
    2*wordHalf n m a b c + 12*wordHalf n m a b c = 7*wordCost n m a b c := by
  have h := half_cost n m a b c
  omega

theorem logic_pointwise (n : Nat) (m : Mode) (a b : Operand) (c : Bool)
    (logic : m = .and ∨ m = .or ∨ m = .xor) (i : Nat) (hi : i < n) :
    resultOperand n m a b c i = bit m (a i) (b i) false := by
  induction n generalizing a b c i with
  | zero => omega
  | succ n ih =>
    cases i with
    | zero =>
      rcases logic with rfl|rfl|rfl <;> rfl
    | succ i =>
      exact ih (shift a) (shift b) (flag m (a 0) (b 0) c) i (by omega)

/-- A right shift begins at the most significant digit and physically
    follows the opposite return rails, with the shifted-out bit as port. -/
def rightFlag : Nat → Operand → Bool → Bool
  | 0,_,c => c
  | _+1,b,_ => b 0

def rightResult : Nat → Operand → Bool → Operand
  | 0,_,_ => fun _ => false
  | n+1,b,c => fun i => match i with
    | 0 => rightFlag n (shift b) c
    | j+1 => rightResult n (shift b) c j

def rightCost : Nat → Operand → Operand → Bool → Nat
  | 0,_,_,_ => 0
  | n+1,a,b,c => rightCost n (shift a) (shift b) c +
      RegisterFlagLogic.visits (a 0) (b 0) (rightOp (rightFlag n (shift b) c))

def rightHalf : Nat → Operand → Operand → Bool → Nat
  | 0,_,_,_ => 0
  | n+1,a,b,c => rightHalf n (shift a) (shift b) c +
      RegisterFlagLogic.perKind (a 0) (b 0) (rightOp (rightFlag n (shift b) c))

theorem right_meter (total n : Nat) (a b : Operand) (c : Bool) :
    meter (wordAux total n) (rightCost n a b c) ⟨entryRight n c,load n a b⟩ =
      some ⟨⟨.exit (13+(rightFlag n b c).toNat),
        load n a (rightResult n b c)⟩,rightHalf n a b c,rightHalf n a b c⟩ := by
  induction n generalizing a b c with
  | zero => rfl
  | succ n ih =>
    let hi := wordAux total n
    let lo := RegisterFlagLogic.circuit
    let f := rightFlag n (shift b) c
    let s := RegisterFlagLogic.pairReady (a 0) (b 0)
    let t := load n (shift a) (rightResult n (shift b) c)
    have len : (load n (shift a) (shift b)).length = hi.sites.length := by simp [hi]
    have tlen : t.length = hi.sites.length := by simp [hi,t]
    have high := both_high_meter hi lo (rightConnect n) (connect n) s
      (rightCost n (shift a) (shift b) c)
      ⟨entryRight n c, load n (shift a) (shift b)⟩ _ len
      (ih (shift a) (shift b) c)
    have startEq : liftBothHigh hi (rightConnect n) s
      ⟨entryRight n c,load n (shift a) (shift b)⟩ =
      ⟨entryRight (n+1) c,load (n+1) a b⟩ := by
      cases n <;> cases c <;> simp [liftBothHigh,liftRemap,liftLow,liftHigh,shiftPos,entryRight,rightConnect,rightOp,s,load,RegisterFlagLogic.entry,RegisterFlagLogic.opCode,RegisterFlagLogic.entryMap,RegisterFlagLogic.positionCode] <;> rfl
    let start := RegisterFlagLogic.beginState (a 0) (b 0) (rightOp f)
    let fin := RegisterFlagLogic.finishState (a 0) (b 0) (rightOp f)
    have mid : liftBothHigh hi (rightConnect n) s
      ⟨.exit (13+f.toNat),t⟩ =
      liftLow (remap hi (rightConnect n)) (connect n) t start := by
      simp only [liftBothHigh,liftHigh,liftRemap,liftLow,shiftPos,remap_size,List.nil_append]
      unfold start
      generalize f = ff
      cases ff <;> simp [s,rightConnect,rightOp,hi,RegisterFlagLogic.beginState,
        RegisterFlagLogic.entry,RegisterFlagLogic.opCode,RegisterFlagLogic.entryMap,
        RegisterFlagLogic.positionCode,shiftPos]
    rw [startEq] at high
    change meter (attachBoth hi lo (rightConnect n) (connect n))
      (rightCost n (shift a) (shift b) c) ⟨entryRight (n+1) c,load (n+1) a b⟩ =
      some ⟨liftBothHigh hi (rightConnect n) s ⟨.exit (13+f.toNat),t⟩,
       rightHalf n (shift a) (shift b) c,rightHalf n (shift a) (shift b) c⟩ at high
    rw [mid] at high
    have low := both_low_meter hi lo (rightConnect n) (connect n) t
      (RegisterFlagLogic.visits (a 0) (b 0) (rightOp f)) start _ tlen
      (local_meter (a 0) (b 0) (rightOp f))
    have finEq : liftLow (remap hi (rightConnect n)) (connect n) t fin =
      ⟨.exit (13+(b 0).toNat),t ++ RegisterFlagLogic.pairReady (a 0) f⟩ := by
      unfold fin
      generalize f = ff
      cases ff <;> cases hb : b 0 <;> simp [RegisterFlagLogic.finishState,RegisterFlagLogic.result,rightOp,connect,liftLow,shiftPos]
    change meter (attachBoth hi lo (rightConnect n) (connect n))
      (RegisterFlagLogic.visits (a 0) (b 0) (rightOp f)) (liftLow (remap hi (rightConnect n)) (connect n) t start) =
      some ⟨liftLow (remap hi (rightConnect n)) (connect n) t fin,
       RegisterFlagLogic.perKind (a 0) (b 0) (rightOp f),
       RegisterFlagLogic.perKind (a 0) (b 0) (rightOp f)⟩ at low
    rw [finEq] at low
    exact meter_append (attachBoth hi lo (rightConnect n) (connect n)) _ _ _ _ _ high low

#print axioms right_meter

#print axioms logic_pointwise
#print axioms word_meter
#print axioms word_first
#print axioms addition
#print axioms subtraction
#print axioms room_cost
end MarbleCore.RegisterFlagWord
