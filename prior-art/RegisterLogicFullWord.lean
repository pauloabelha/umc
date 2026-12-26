import RegisterLogicDistinct
import RegisterALUWord

/-! Complete single-traversal word arithmetic and bitwise logic. Distinct
    local completion rails preserve operation identity at every digit.
    Each actual cell retains the same defined RegCell A/B stores, and
    no host selects an opcode or carry at intermediate boundaries. -/
namespace MarbleCore.RegisterLogicFullWord
open PriorArt Certificate Common RippleSeries RippleMeter

inductive Mode where
  | add | sub | and | or | xor
  deriving DecidableEq, Repr

abbrev Cell := RegisterLogicDistinct.Op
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

def terminal (m : Mode) (c : Bool) : Nat :=
  match m with
  | .add => c.toNat
  | .sub => 2+c.toNat
  | .and => 4
  | .or => 5
  | .xor => 6

def localPort (m : Mode) (c : Bool) : Nat :=
  match m with
  | .add => 8+c.toNat
  | .sub => 13+c.toNat
  | .and => 10
  | .or => 11
  | .xor => 12

def flag (m : Mode) (a b c : Bool) : Bool :=
  match m with
  | .add => RegisterLogicDistinct.carryBit a b c
  | .sub => RegisterLogicDistinct.borrowBit a b c
  | _ => false

def bit (m : Mode) (a b c : Bool) : Bool :=
  match m with
  | .add => RegisterLogicDistinct.resultBit a b c
  | .sub => RegisterLogicDistinct.differenceBit a b c
  | .and => a && b
  | .or => a || b
  | .xor => a != b

def entryWord : Nat → Mode → Bool → Position
  | 0,m,c => .exit (terminal m c)
  | n+1,m,c => shiftPos (216*n) (fun e => .exit e) (RegisterLogicDistinct.entry (arithOp m c))

/-- Final outputs: add0/1, sub0/1, AND, OR, XOR, fault=7.
    External per-digit R/W results begin at 8. -/
def externalExit (k p : Nat) : Position := .exit (8+8*k+p)

def connect (n : Nat) (e : Nat) : Position :=
  if e < 8 then externalExit n e
  else if e < 10 then entryWord n .add (e == 9)
  else if e == 10 then entryWord n .and false
  else if e == 11 then entryWord n .or false
  else if e == 12 then entryWord n .xor false
  else if e < 15 then entryWord n .sub (e == 14)
  else .exit 7

def wordAux (total : Nat) : Nat → Circuit
  | 0 => ⟨[],8+8*total⟩
  | n+1 => attach (wordAux total n) RegisterLogicDistinct.circuit (connect n)

def wordCircuit (w : Nat) : Circuit := wordAux w w

@[simp] theorem wordAux_size (total n : Nat) :
    (wordAux total n).sites.length = 216*n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    simp [wordAux,attach,ih,RegisterLogicDistinct.circuit_size]
    omega

@[simp] theorem wordAux_exits (total n : Nat) : (wordAux total n).exitCount = 8+8*total := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

def load : Nat → Operand → Operand → List Nat
  | 0,_,_ => []
  | n+1,a,b => load n (shift a) (shift b) ++ RegisterLogicDistinct.pairReady (a 0) (b 0)

@[simp] theorem load_count (n : Nat) (a b : Operand) : (load n a b).length = 216*n := by
  induction n generalizing a b with
  | zero => rfl
  | succ n ih =>
    simp [load,ih,RegisterLogicDistinct.pairReady_size]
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
  | n+1,m,a,b,c => RegisterLogicDistinct.visits (a 0) (b 0) (arithOp m c) +
      wordCost n m (shift a) (shift b) (flag m (a 0) (b 0) c)

def wordHalf : Nat → Mode → Operand → Operand → Bool → Nat
  | 0,_,_,_,_ => 0
  | n+1,m,a,b,c => RegisterLogicDistinct.perKind (a 0) (b 0) (arithOp m c) +
      wordHalf n m (shift a) (shift b) (flag m (a 0) (b 0) c)

theorem local_finish (m : Mode) (a b c : Bool) :
    RegisterLogicDistinct.finishState a b (arithOp m c) =
      ⟨.exit (localPort m (flag m a b c)), RegisterLogicDistinct.pairReady a (bit m a b c)⟩ := by
  cases m <;> cases c <;> rfl

theorem carry_connect (n : Nat) (m : Mode) (c : Bool) :
    connect n (localPort m c) = entryWord n m c := by
  cases n <;> cases m <;> cases c <;> rfl

theorem local_meter (a b : Bool) (op : Cell) :
    meter RegisterLogicDistinct.circuit (RegisterLogicDistinct.visits a b op) (RegisterLogicDistinct.beginState a b op) =
      some ⟨RegisterLogicDistinct.finishState a b op,
        RegisterLogicDistinct.perKind a b op, RegisterLogicDistinct.perKind a b op⟩ := by
  obtain ⟨_,es,rr,len,hs,hl,_⟩ := RegisterLogicDistinct.honesty a b op
  rw [RegisterLogicDistinct.flatten_exact] at rr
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
    let lo := RegisterLogicDistinct.circuit
    let hstore := load n (shift a) (shift b)
    have len : hstore.length = hi.sites.length := by simp [hi,hstore]
    let start := RegisterLogicDistinct.beginState (a 0) (b 0) (arithOp m c)
    let fin := RegisterLogicDistinct.finishState (a 0) (b 0) (arithOp m c)
    have low := low_meter hi lo (connect n) hstore len
      (RegisterLogicDistinct.visits (a 0) (b 0) (arithOp m c)) start _ (local_meter (a 0) (b 0) (arithOp m c))
    have startEq : liftLow hi (connect n) hstore start =
        ⟨entryWord (n+1) m c,load (n+1) a b⟩ := by
      cases m <;> cases c <;> simp [liftLow,hi,start,entryWord,load,hstore,shiftPos,
        RegisterLogicDistinct.beginState,arithOp,RegisterLogicDistinct.entry,RegisterLogicDistinct.opCode,
        RegisterLogicDistinct.entryMap,RegisterLogicDistinct.positionCode]
    have mid : liftLow hi (connect n) hstore fin =
        liftHigh (RegisterLogicDistinct.pairReady (a 0) (bit m (a 0) (b 0) c))
          ⟨entryWord n m (flag m (a 0) (b 0) c),hstore⟩ := by
      simp [fin,local_finish,liftLow,liftHigh,shiftPos,carry_connect]
    rw [startEq] at low
    change meter (attach hi lo (connect n)) (RegisterLogicDistinct.visits (a 0) (b 0) (arithOp m c))
      ⟨entryWord (n+1) m c,load (n+1) a b⟩ =
        some ⟨liftLow hi (connect n) hstore fin,RegisterLogicDistinct.perKind (a 0) (b 0) (arithOp m c),
          RegisterLogicDistinct.perKind (a 0) (b 0) (arithOp m c)⟩ at low
    rw [mid] at low
    have high := high_meter hi lo (connect n)
      (RegisterLogicDistinct.pairReady (a 0) (bit m (a 0) (b 0) c))
      (wordCost n m (shift a) (shift b) (flag m (a 0) (b 0) c))
      ⟨entryWord n m (flag m (a 0) (b 0) c),hstore⟩ _ len
      (ih (shift a) (shift b) (flag m (a 0) (b 0) c))
    exact meter_append (attach hi lo (connect n)) _ _ _ _ _ low high

theorem word_first (n : Nat) (m : Mode) (a b : Operand) (c : Bool) :
    FirstExit (advance (wordCircuit (n+1))) (fun s => ready s = true)
      ⟨entryWord (n+1) m c,load (n+1) a b⟩
      ⟨.exit (terminal m (finalFlag (n+1) m a b c)),load (n+1) a (resultOperand (n+1) m a b c)⟩
      (wordCost (n+1) m a b c) := by
  apply run_first _ (RegisterALUWord.meter_runs (word_meter (n+1) (n+1) m a b c)) rfl
  cases ha : (a 0) <;> cases hb : (b 0) <;> cases m <;> cases c <;>
    simp [ha,hb,wordCost,RegisterLogicDistinct.visits,RegisterLogicDistinct.perKind,arithOp] <;> omega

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
    have loc := RegisterLogicDistinct.arithmetic_bit (a 0) (b 0) c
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
    have loc := RegisterLogicDistinct.subtraction_bit (a 0) (b 0) c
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
    simp only [wordHalf,wordCost,RegisterLogicDistinct.visits]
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

#print axioms logic_pointwise
#print axioms word_meter
#print axioms word_first
#print axioms addition
#print axioms subtraction
#print axioms room_cost
end MarbleCore.RegisterLogicFullWord
