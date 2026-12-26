import RegisterLogic
import RegisterALUWord

/-! Shared two-register arithmetic word, using the same 208-site cell for
    each digit. ADD and SUB have distinct completion rails, so their next
    digit entries are fixed wires. The single-digit logic exit remains an
    exposed result, never used to choose another operation at runtime. -/
namespace MarbleCore.RegisterLogicWord
open PriorArt Certificate Common RippleSeries RippleMeter

inductive Mode where
  | add | sub
  deriving DecidableEq, Repr

abbrev Cell := RegisterLogic.Op
abbrev Operand := Nat → Bool
def shift (a : Operand) : Operand := fun i => a (i+1)

def arithOp (m : Mode) (c : Bool) : Cell :=
  match m,c with
  | .add,false => .add0
  | .add,true => .add1
  | .sub,false => .sub0
  | .sub,true => .sub1

def terminal (m : Mode) (c : Bool) : Nat :=
  (if m == .add then 0 else 2) + c.toNat

def localPort (m : Mode) (c : Bool) : Nat :=
  (if m == .add then 8 else 11) + c.toNat

def flag (m : Mode) (a b c : Bool) : Bool :=
  match m with
  | .add => RegisterLogic.carryBit a b c
  | .sub => RegisterLogic.borrowBit a b c

def bit (m : Mode) (a b c : Bool) : Bool :=
  match m with
  | .add => RegisterLogic.resultBit a b c
  | .sub => RegisterLogic.differenceBit a b c

def entryArith : Nat → Mode → Bool → Position
  | 0,m,c => .exit (terminal m c)
  | n+1,m,c => shiftPos (208*n) (fun e => .exit e) (RegisterLogic.entry (arithOp m c))

/-- Final results: add0/1, sub0/1, fault 4, external digit calls from 5.
    Each logic exit is explicitly exposed per digit. Routing that one
    shared completion into a chosen next operation would lose its origin. -/
def externalExit (k p : Nat) : Position := .exit (5+9*k+p)

def connect (n : Nat) (e : Nat) : Position :=
  if e < 8 then externalExit n e
  else if e < 10 then entryArith n .add (e == 9)
  else if e == 10 then externalExit n 8
  else if e < 13 then entryArith n .sub (e == 12)
  else .exit 4

def wordAux (total : Nat) : Nat → Circuit
  | 0 => ⟨[],5+9*total⟩
  | n+1 => attach (wordAux total n) RegisterLogic.circuit (connect n)

def wordCircuit (w : Nat) : Circuit := wordAux w w

@[simp] theorem wordAux_size (total n : Nat) :
    (wordAux total n).sites.length = 208*n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    simp [wordAux,attach,ih,RegisterLogic.circuit_size]
    omega

@[simp] theorem wordAux_exits (total n : Nat) : (wordAux total n).exitCount = 5+9*total := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

def load : Nat → Operand → Operand → List Nat
  | 0,_,_ => []
  | n+1,a,b => load n (shift a) (shift b) ++ RegisterLogic.pairReady (a 0) (b 0)

@[simp] theorem load_count (n : Nat) (a b : Operand) : (load n a b).length = 208*n := by
  induction n generalizing a b with
  | zero => rfl
  | succ n ih =>
    simp [load,ih,RegisterLogic.pairReady_size]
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
  | n+1,m,a,b,c => RegisterLogic.visits (a 0) (b 0) (arithOp m c) +
      wordCost n m (shift a) (shift b) (flag m (a 0) (b 0) c)

def wordHalf : Nat → Mode → Operand → Operand → Bool → Nat
  | 0,_,_,_,_ => 0
  | n+1,m,a,b,c => RegisterLogic.perKind (a 0) (b 0) (arithOp m c) +
      wordHalf n m (shift a) (shift b) (flag m (a 0) (b 0) c)

theorem local_finish (m : Mode) (a b c : Bool) :
    RegisterLogic.finishState a b (arithOp m c) =
      ⟨.exit (localPort m (flag m a b c)), RegisterLogic.pairReady a (bit m a b c)⟩ := by
  cases m <;> cases c <;> rfl

theorem carry_connect (n : Nat) (m : Mode) (c : Bool) :
    connect n (localPort m c) = entryArith n m c := by
  cases m <;> cases c <;> rfl

theorem local_meter (a b : Bool) (op : Cell) :
    meter RegisterLogic.circuit (RegisterLogic.visits a b op) (RegisterLogic.beginState a b op) =
      some ⟨RegisterLogic.finishState a b op,
        RegisterLogic.perKind a b op, RegisterLogic.perKind a b op⟩ := by
  obtain ⟨_,es,rr,len,hs,hl,_⟩ := RegisterLogic.honesty a b op
  rw [RegisterLogic.flatten_exact] at rr
  have k := RegisterALUWord.meter_replay rr
  rwa [len,hs,hl] at k

theorem word_meter (total n : Nat) (m : Mode) (a b : Operand) (c : Bool) :
    meter (wordAux total n) (wordCost n m a b c) ⟨entryArith n m c,load n a b⟩ =
      some ⟨⟨.exit (terminal m (finalFlag n m a b c)),
        load n a (resultOperand n m a b c)⟩,wordHalf n m a b c,wordHalf n m a b c⟩ := by
  induction n generalizing a b c with
  | zero => rfl
  | succ n ih =>
    let hi := wordAux total n
    let lo := RegisterLogic.circuit
    let hstore := load n (shift a) (shift b)
    have len : hstore.length = hi.sites.length := by simp [hi,hstore]
    let start := RegisterLogic.beginState (a 0) (b 0) (arithOp m c)
    let fin := RegisterLogic.finishState (a 0) (b 0) (arithOp m c)
    have low := low_meter hi lo (connect n) hstore len
      (RegisterLogic.visits (a 0) (b 0) (arithOp m c)) start _ (local_meter (a 0) (b 0) (arithOp m c))
    have startEq : liftLow hi (connect n) hstore start =
        ⟨entryArith (n+1) m c,load (n+1) a b⟩ := by
      cases m <;> cases c <;> simp [liftLow,hi,start,entryArith,load,hstore,shiftPos,
        RegisterLogic.beginState,arithOp,RegisterLogic.entry,RegisterLogic.opCode,
        RegisterLogic.entryMap,RegisterLogic.positionCode]
    have mid : liftLow hi (connect n) hstore fin =
        liftHigh (RegisterLogic.pairReady (a 0) (bit m (a 0) (b 0) c))
          ⟨entryArith n m (flag m (a 0) (b 0) c),hstore⟩ := by
      simp [fin,local_finish,liftLow,liftHigh,shiftPos,carry_connect]
    rw [startEq] at low
    change meter (attach hi lo (connect n)) (RegisterLogic.visits (a 0) (b 0) (arithOp m c))
      ⟨entryArith (n+1) m c,load (n+1) a b⟩ =
        some ⟨liftLow hi (connect n) hstore fin,RegisterLogic.perKind (a 0) (b 0) (arithOp m c),
          RegisterLogic.perKind (a 0) (b 0) (arithOp m c)⟩ at low
    rw [mid] at low
    have high := high_meter hi lo (connect n)
      (RegisterLogic.pairReady (a 0) (bit m (a 0) (b 0) c))
      (wordCost n m (shift a) (shift b) (flag m (a 0) (b 0) c))
      ⟨entryArith n m (flag m (a 0) (b 0) c),hstore⟩ _ len
      (ih (shift a) (shift b) (flag m (a 0) (b 0) c))
    exact meter_append (attach hi lo (connect n)) _ _ _ _ _ low high

theorem word_first (n : Nat) (m : Mode) (a b : Operand) (c : Bool) :
    FirstExit (advance (wordCircuit (n+1))) (fun s => ready s = true)
      ⟨entryArith (n+1) m c,load (n+1) a b⟩
      ⟨.exit (terminal m (finalFlag (n+1) m a b c)),load (n+1) a (resultOperand (n+1) m a b c)⟩
      (wordCost (n+1) m a b c) := by
  apply run_first _ (RegisterALUWord.meter_runs (word_meter (n+1) (n+1) m a b c)) rfl
  cases ha : (a 0) <;> cases m <;> cases c <;>
    simp [ha,wordCost,RegisterLogic.visits,RegisterLogic.perKind,arithOp] <;> omega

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
    have loc := RegisterLogic.arithmetic_bit (a 0) (b 0) c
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
    have loc := RegisterLogic.subtraction_bit (a 0) (b 0) c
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
    simp only [wordHalf,wordCost,RegisterLogic.visits]
    omega

theorem room_cost (n : Nat) (m : Mode) (a b : Operand) (c : Bool) :
    2*wordHalf n m a b c + 12*wordHalf n m a b c = 7*wordCost n m a b c := by
  have h := half_cost n m a b c
  omega

#print axioms word_meter
#print axioms word_first
#print axioms addition
#print axioms subtraction
#print axioms room_cost
end MarbleCore.RegisterLogicWord
