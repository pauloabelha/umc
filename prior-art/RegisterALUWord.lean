import RegisterALU
import RippleMeter

/-! Width composition of the exact Reg-backed ADD cell. Each carry rail
is physically connected to the corresponding ADD inlet of the next
significance cell; there is one traversal from the least significant
entry to final carry. Other local R/W exits are preserved as distinct
external ports. This module does not use the specialized 34-site ripple
representation; it reuses only the general circuit-composition lemmas. -/
namespace MarbleCore.RegisterALUWord
open PriorArt Certificate Common HierarchicalReceipt RippleSeries RippleMeter

abbrev Cell := MarbleCore.RegisterALU.Op
abbrev Operand := Nat → Bool
def shift (a : Operand) : Operand := fun i => a (i+1)
def addOp (carry : Bool) : Cell := if carry then .add1 else .add0

/-- Interpret a local step's event at the input actually visited. -/
theorem event_pos {c : Circuit} {s t : Config} {e : Event}
    (h : eventStep c s = some (e,t)) : s.pos = .inlet e.site e.inlet := by
  rcases s with ⟨p,st⟩
  cases p with
  | exit p => simp [eventStep] at h
  | inlet i p =>
    simp only [eventStep] at h
    cases hs : c.sites[i]? with
    | none => simp [hs] at h
    | some site =>
      cases hb : st[i]? with
      | none => simp [hs,hb] at h
      | some old =>
        cases hr : site.component.rows.find? (fun r => r.inlet == p && r.old == old) with
        | none => simp [hs,hb,hr] at h
        | some row =>
          cases hw : site.wires[row.outlet]? with
          | none => simp [hs,hb,hr,hw] at h
          | some dest =>
            simp [hs,hb,hr,hw] at h
            obtain ⟨rfl,rfl⟩ := h
            rfl

/-- Metering by advancing primitive wires equals counts in an explicitly
replayed receipt, not an arithmetic oracle. -/
theorem meter_replay {c : Circuit} {s f : Config} {es : List Event}
    (h : replay c es s = some f) :
    meter c es.length s = some ⟨f,RegisterCell.senseCount es,RegisterCell.lineCount es⟩ := by
  induction es generalizing s with
  | nil =>
    simp [replay] at h
    subst f
    rfl
  | cons e es ih =>
    simp only [replay] at h
    cases z : checkEvent c e s with
    | none => simp [z] at h
    | some t =>
      have k := checkEvent_sound z
      have pos := event_pos k.1
      have tail := ih (by simpa [z] using h)
      simp only [List.length_cons,meter,pos,k.2,bind,Option.bind]
      rw [tail]
      simp only [RegisterCell.senseCount,RegisterCell.lineCount,List.filter_cons]
      by_cases h0 : e.inlet = 0 <;> by_cases h1 : e.inlet = 1 <;>
        simp [h0,h1,Nat.add_comm]

theorem local_meter (a b : Bool) (op : Cell) :
    meter RegisterALU.circuit (RegisterALU.visits a b op) (RegisterALU.beginState a b op) =
      some ⟨RegisterALU.finishState a b op,
        RegisterALU.perKind a b op, RegisterALU.perKind a b op⟩ := by
  obtain ⟨_,es,rr,len,hs,hl,_⟩ := RegisterALU.honesty a b op
  rw [RegisterALU.flatten_exact] at rr
  have k := meter_replay rr
  rwa [len,hs,hl] at k

def entryAdd : Nat → Bool → Position
  | 0,c => .exit c.toNat
  | n+1,c => shiftPos (108*n) (fun e => .exit e) (RegisterALU.entry (addOp c))

def externalEntry (k : Nat) (op : Cell) : Position :=
  shiftPos (108*k) (fun e => .exit e) (RegisterALU.entry op)

/-- Final overflow 0/1, fault 2, external register results 3+8*k+port. -/
def externalExit (k p : Nat) : Position := .exit (3+8*k+p)

def connect (n : Nat) (e : Nat) : Position :=
  if e < 8 then externalExit n e
  else if e < 10 then entryAdd n (e == 9)
  else .exit 2

/-- High-order cells occupy the low physical indices; append the next
low-order cell and connect its carry exits to the existing high section.
The final external exit namespace is fixed for the chosen word width. -/
def wordAux (total : Nat) : Nat → Circuit
  | 0 => ⟨[],3+8*total⟩
  | n+1 => attach (wordAux total n) RegisterALU.circuit (connect n)

def wordCircuit (w : Nat) : Circuit := wordAux w w

@[simp] theorem wordAux_size (total n : Nat) :
    (wordAux total n).sites.length = 108*n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    simp [wordAux,attach,ih,RegisterALU.circuit_size]
    omega

@[simp] theorem wordAux_exits (total n : Nat) : (wordAux total n).exitCount = 3+8*total := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

def load : Nat → Operand → Operand → List Nat
  | 0,_,_ => []
  | n+1,a,b => load n (shift a) (shift b) ++ RegisterALU.pairReady (a 0) (b 0)

@[simp] theorem load_count (n : Nat) (a b : Operand) : (load n a b).length = 108*n := by
  induction n generalizing a b with
  | zero => rfl
  | succ n ih =>
    simp [load,ih,RegisterALU.pairReady_size]
    omega

def finalCarry : Nat → Operand → Operand → Bool → Bool
  | 0,_,_,c => c
  | n+1,a,b,c => finalCarry n (shift a) (shift b) (RegisterALU.carryBit (a 0) (b 0) c)

def sumOperand : Nat → Operand → Operand → Bool → Operand
  | 0,_,_,_ => fun _ => false
  | n+1,a,b,c => fun i => match i with
    | 0 => RegisterALU.resultBit (a 0) (b 0) c
    | j+1 => sumOperand n (shift a) (shift b) (RegisterALU.carryBit (a 0) (b 0) c) j

def wordCost : Nat → Operand → Operand → Bool → Nat
  | 0,_,_,_ => 0
  | n+1,a,b,c => RegisterALU.visits (a 0) (b 0) (addOp c) +
      wordCost n (shift a) (shift b) (RegisterALU.carryBit (a 0) (b 0) c)

def wordHalf : Nat → Operand → Operand → Bool → Nat
  | 0,_,_,_ => 0
  | n+1,a,b,c => RegisterALU.perKind (a 0) (b 0) (addOp c) +
      wordHalf n (shift a) (shift b) (RegisterALU.carryBit (a 0) (b 0) c)

theorem local_finish (a b c : Bool) :
    RegisterALU.finishState a b (addOp c) =
      ⟨.exit (8+(RegisterALU.carryBit a b c).toNat),
       RegisterALU.pairReady a (RegisterALU.resultBit a b c)⟩ := by
  cases c <;> rfl

theorem carry_connect (n : Nat) (c : Bool) :
    connect n (8+c.toNat) = entryAdd n c := by cases c <;> rfl

theorem word_meter (total n : Nat) (a b : Operand) (c : Bool) :
    meter (wordAux total n) (wordCost n a b c) ⟨entryAdd n c,load n a b⟩ =
      some ⟨⟨.exit (finalCarry n a b c).toNat,
        load n a (sumOperand n a b c)⟩,wordHalf n a b c,wordHalf n a b c⟩ := by
  induction n generalizing a b c with
  | zero => rfl
  | succ n ih =>
    let hi := wordAux total n
    let lo := RegisterALU.circuit
    let hstore := load n (shift a) (shift b)
    have len : hstore.length = hi.sites.length := by simp [hi,hstore]
    let start := RegisterALU.beginState (a 0) (b 0) (addOp c)
    let fin := RegisterALU.finishState (a 0) (b 0) (addOp c)
    have low := low_meter hi lo (connect n) hstore len
      (RegisterALU.visits (a 0) (b 0) (addOp c)) start _ (local_meter (a 0) (b 0) (addOp c))
    have startEq : liftLow hi (connect n) hstore start =
        ⟨entryAdd (n+1) c,load (n+1) a b⟩ := by
      cases c <;> simp [liftLow,hi,start,entryAdd,load,hstore,shiftPos,
        RegisterALU.beginState,addOp,RegisterALU.entry,RegisterALU.opCode,
        RegisterALU.entryMap,RegisterALU.positionCode]
    have mid : liftLow hi (connect n) hstore fin =
        liftHigh (RegisterALU.pairReady (a 0) (RegisterALU.resultBit (a 0) (b 0) c))
          ⟨entryAdd n (RegisterALU.carryBit (a 0) (b 0) c),hstore⟩ := by
      simp [fin,local_finish,liftLow,liftHigh,shiftPos,carry_connect]
    rw [startEq] at low
    change meter (attach hi lo (connect n)) (RegisterALU.visits (a 0) (b 0) (addOp c))
      ⟨entryAdd (n+1) c,load (n+1) a b⟩ =
        some ⟨liftLow hi (connect n) hstore fin,RegisterALU.perKind (a 0) (b 0) (addOp c),
          RegisterALU.perKind (a 0) (b 0) (addOp c)⟩ at low
    rw [mid] at low
    have high := high_meter hi lo (connect n)
      (RegisterALU.pairReady (a 0) (RegisterALU.resultBit (a 0) (b 0) c))
      (wordCost n (shift a) (shift b) (RegisterALU.carryBit (a 0) (b 0) c))
      ⟨entryAdd n (RegisterALU.carryBit (a 0) (b 0) c),hstore⟩ _ len
      (ih (shift a) (shift b) (RegisterALU.carryBit (a 0) (b 0) c))
    exact meter_append (attach hi lo (connect n)) _ _ _ _ _ low high

theorem meter_runs {c : Circuit} {n : Nat} {s : Config} {r : Result}
    (h : meter c n s = some r) : run (advance c) n s = some r.finish := by
  induction n generalizing s r with
  | zero =>
    simp [meter] at h
    subst r
    rfl
  | succ n ih =>
    rcases s with ⟨pos,st⟩
    cases pos with
    | exit p => simp [meter] at h
    | inlet i p =>
      cases z : advance c ⟨.inlet i p,st⟩ with
      | none => simp [meter,z] at h
      | some t =>
        cases a : meter c n t with
        | none => simp [meter,z,a] at h
        | some u =>
          simp [meter,z,a] at h
          subst r
          simp [run,z,ih a]

/-- Exactly one carry traversal, no host restart between digits. -/
theorem word_first (n : Nat) (a b : Operand) (c : Bool) :
    FirstExit (advance (wordCircuit (n+1))) (fun s => ready s = true)
      ⟨entryAdd (n+1) c,load (n+1) a b⟩
      ⟨.exit (finalCarry (n+1) a b c).toNat,load (n+1) a (sumOperand (n+1) a b c)⟩
      (wordCost (n+1) a b c) := by
  apply run_first _ (meter_runs (word_meter (n+1) (n+1) a b c)) rfl
  cases ha : (a 0) <;> cases c <;>
    simp [ha,wordCost,RegisterALU.visits,RegisterALU.perKind,addOp] <;> omega

def value : Nat → Operand → Nat
  | 0,_ => 0
  | n+1,a => (a 0).toNat + 2*value n (shift a)

theorem arithmetic (n : Nat) (a b : Operand) (c : Bool) :
    value n (sumOperand n a b c) + 2^n*(finalCarry n a b c).toNat =
      value n a+value n b+c.toNat := by
  induction n generalizing a b c with
  | zero => simp [value,finalCarry]
  | succ n ih =>
    have h := ih (shift a) (shift b) (RegisterALU.carryBit (a 0) (b 0) c)
    have loc := RegisterALU.arithmetic_bit (a 0) (b 0) c
    change (RegisterALU.resultBit (a 0) (b 0) c).toNat + 2*value n
      (sumOperand n (shift a) (shift b) (RegisterALU.carryBit (a 0) (b 0) c)) +
      2^(n+1)*(finalCarry n (shift a) (shift b) (RegisterALU.carryBit (a 0) (b 0) c)).toNat = _
    rw [Nat.pow_succ,Nat.mul_comm (2^n) 2,Nat.mul_assoc]
    simp only [value]
    omega

theorem half_cost (n : Nat) (a b : Operand) (c : Bool) :
    2*wordHalf n a b c = wordCost n a b c := by
  induction n generalizing a b c with
  | zero => rfl
  | succ n ih =>
    have h := ih (shift a) (shift b) (RegisterALU.carryBit (a 0) (b 0) c)
    simp only [wordHalf,wordCost,RegisterALU.visits]
    omega

theorem cost_bounds (n : Nat) (a b : Operand) (c : Bool) :
    48*n ≤ wordCost n a b c ∧ wordCost n a b c ≤ 142*n := by
  induction n generalizing a b c with
  | zero => simp [wordCost]
  | succ n ih =>
    have h := ih (shift a) (shift b) (RegisterALU.carryBit (a 0) (b 0) c)
    have hc : 48 ≤ RegisterALU.visits (a 0) (b 0) (addOp c) ∧
        RegisterALU.visits (a 0) (b 0) (addOp c) ≤ 142 := by
      cases (a 0) <;> cases (b 0) <;> cases c <;> decide
    simp only [wordCost]
    omega

#print axioms meter_replay
#print axioms local_meter
#print axioms word_meter
#print axioms word_first
#print axioms arithmetic
#print axioms half_cost
#print axioms cost_bounds
end MarbleCore.RegisterALUWord
