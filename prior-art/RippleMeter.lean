import RippleSeries

namespace PriorArt.RippleMeter
open Certificate Common RippleSeries
open PriorArt.RippleBit
open PriorArt.RippleWord

structure Result where
  finish : Config
  ss : Nat
  ls : Nat
  deriving DecidableEq, Repr

def liftResult (f : Config → Config) (r : Result) : Result :=
  {r with finish := f r.finish}

/-- Counts exactly the actual entrance labels encountered by advance.
    It does not calculate costs from arithmetic input. -/
def meter (c : Circuit) : Nat → Config → Option Result
  | 0,q => some ⟨q,0,0⟩
  | n+1,q =>
    match q.pos with
    | .exit _ => none
    | .inlet _ p => do
      let t ← advance c q
      let r ← meter c n t
      return ⟨r.finish, r.ss + (if p = 0 then 1 else 0), r.ls + (if p = 1 then 1 else 0)⟩

theorem meter_append (c : Circuit) (n m : Nat) (q : Config) (a b : Result)
    (h : meter c n q = some a) (j : meter c m a.finish = some b) :
    meter c (n+m) q = some ⟨b.finish,a.ss+b.ss,a.ls+b.ls⟩ := by
  induction n generalizing q a with
  | zero =>
    have eq : a = ⟨q,0,0⟩ := by simpa [meter] using h.symm
    subst a
    simpa using j
  | succ n ih =>
    rcases q with ⟨p,s⟩
    cases p with
    | exit e => simp [meter] at h
    | inlet i p =>
      cases k : advance c ⟨.inlet i p,s⟩ with
      | none => simp [meter,k,bind,Option.bind] at h
      | some u =>
        cases t : meter c n u with
        | none => simp [meter,k,t,bind,Option.bind] at h
        | some r =>
          have er : a = ⟨r.finish,r.ss+(if p = 0 then 1 else 0),r.ls+(if p = 1 then 1 else 0)⟩ := by
            simpa [meter,k,t,bind,Option.bind,pure] using h.symm
          subst a
          have tail := ih u r t j
          rw [Nat.succ_add]
          simp [meter,k,tail,bind,Option.bind,pure,Nat.add_right_comm]

theorem low_meter (hi lo : Circuit) (out : Nat → Position) (s : List Nat)
    (len : s.length = hi.sites.length) (n : Nat) (q : Config) (r : Result)
    (h : meter lo n q = some r) :
    meter (attach hi lo out) n (liftLow hi out s q) =
      some (liftResult (liftLow hi out s) r) := by
  induction n generalizing q r with
  | zero =>
    have eq : r = ⟨q,0,0⟩ := by simpa [meter] using h.symm
    subst r
    rfl
  | succ n ih =>
    rcases q with ⟨p,st⟩
    cases p with
    | exit e => simp [meter] at h
    | inlet i p =>
      cases k : advance lo ⟨.inlet i p,st⟩ with
      | none => simp [meter,k,bind,Option.bind] at h
      | some u =>
        cases t : meter lo n u with
        | none => simp [meter,k,t,bind,Option.bind] at h
        | some r' =>
          have er : r = ⟨r'.finish,r'.ss+(if p = 0 then 1 else 0),r'.ls+(if p = 1 then 1 else 0)⟩ := by
            simpa [meter,k,t,bind,Option.bind,pure] using h.symm
          subst r
          have ks := low_step hi lo out s len _ _ k
          have tail := ih u r' t
          have ep : (liftLow hi out s ⟨.inlet i p,st⟩).pos = .inlet (hi.sites.length+i) p := rfl
          simp [meter,ep,ks,tail,bind,Option.bind,pure,liftResult]

theorem high_meter (hi lo : Circuit) (out : Nat → Position) (s : List Nat)
    (n : Nat) (q : Config) (r : Result) (len : q.state.length = hi.sites.length)
    (h : meter hi n q = some r) :
    meter (attach hi lo out) n (liftHigh s q) = some (liftResult (liftHigh s) r) := by
  induction n generalizing q r with
  | zero =>
    have eq : r = ⟨q,0,0⟩ := by simpa [meter] using h.symm
    subst r
    rfl
  | succ n ih =>
    rcases q with ⟨p,st⟩
    cases p with
    | exit e => simp [meter] at h
    | inlet i p =>
      cases k : advance hi ⟨.inlet i p,st⟩ with
      | none => simp [meter,k,bind,Option.bind] at h
      | some u =>
        cases t : meter hi n u with
        | none => simp [meter,k,t,bind,Option.bind] at h
        | some r' =>
          have er : r = ⟨r'.finish,r'.ss+(if p = 0 then 1 else 0),r'.ls+(if p = 1 then 1 else 0)⟩ := by
            simpa [meter,k,t,bind,Option.bind,pure] using h.symm
          subst r
          have ks := high_step hi lo out s _ _ len k
          have tail := ih u r' ((advance_length k).trans len) t
          have ep : (liftHigh s ⟨.inlet i p,st⟩).pos = .inlet i p := rfl
          simp [meter,ep,ks,tail,bind,Option.bind,pure,liftResult]

def half (a c : Bool) : Nat := 18 + 6*c.toNat + (a != c).toNat

def wordHalf : Nat → Operand → Operand → Bool → Nat
  | 0,_,_,_ => 0
  | n+1,a,b,c => half (a 0) c + wordHalf n (shift a) (shift b) (nextCarry (a 0) (b 0) c)

theorem bit_meter (a b c : Bool) :
    meter RippleBitBlueprint.circuit (cost a c) (claim a b c).initial =
      some ⟨(claim a b c).expected,half a c,half a c⟩ := by
  cases a <;> cases b <;> cases c <;> decide

theorem word_meter (n : Nat) (a b : Operand) (c : Bool) :
    meter (blueprint n) (wordCost n a b c) ⟨entry n c, load n a b⟩ =
      some ⟨⟨.exit (finalCarry n a b c).toNat, load n a (sumOperand n a b c)⟩,
        wordHalf n a b c, wordHalf n a b c⟩ := by
  induction n generalizing a b c with
  | zero => rfl
  | succ n ih =>
    let hi := blueprint n
    let lo := RippleBitBlueprint.circuit
    let hstore := load n (shift a) (shift b)
    have len : hstore.length = hi.sites.length := by simp [hi,hstore]
    let lc := claim (a 0) (b 0) c
    have low := low_meter hi lo (connect n) hstore len (cost (a 0) c) lc.initial _ (bit_meter (a 0) (b 0) c)
    have startEq : liftLow hi (connect n) hstore lc.initial = ⟨entry (n+1) c, load (n+1) a b⟩ := by
      cases c <;> simp [liftLow,hi,lc,claim,entry,load,hstore,shiftPos,RippleBitBlueprint.entry]
    have intermediate : liftLow hi (connect n) hstore lc.expected =
      liftHigh (encode (a 0) (sumBit (a 0) (b 0) c))
        ⟨entry n (nextCarry (a 0) (b 0) c), hstore⟩ := by
      simp [liftLow,liftHigh,lc,claim,shiftPos,connect,carry_range]
      cases (nextCarry (a 0) (b 0) c) <;> rfl
    rw [startEq] at low
    change meter (attach hi lo (connect n)) (cost (a 0) c)
      ⟨entry (n+1) c,load (n+1) a b⟩ =
      some ⟨liftLow hi (connect n) hstore lc.expected,half (a 0) c,half (a 0) c⟩ at low
    rw [intermediate] at low
    have high := high_meter hi lo (connect n) (encode (a 0) (sumBit (a 0) (b 0) c))
      (wordCost n (shift a) (shift b) (nextCarry (a 0) (b 0) c))
      ⟨entry n (nextCarry (a 0) (b 0) c),hstore⟩ _ len
      (ih (shift a) (shift b) (nextCarry (a 0) (b 0) c))
    have full := meter_append (attach hi lo (connect n)) (cost (a 0) c)
      (wordCost n (shift a) (shift b) (nextCarry (a 0) (b 0) c)) _ _ _ low high
    exact full

theorem half_cost (n : Nat) (a b : Operand) (c : Bool) :
    2*wordHalf n a b c = wordCost n a b c := by
  induction n generalizing a b c with
  | zero => rfl
  | succ n ih =>
    have h := ih (shift a) (shift b) (nextCarry (a 0) (b 0) c)
    simp only [wordHalf,wordCost,half,cost]
    omega

theorem room_cost (n : Nat) (a b : Operand) (c : Bool) :
    2*wordHalf n a b c + 12*wordHalf n a b c = 7*wordCost n a b c := by
  have h := half_cost n a b c
  omega

#print axioms low_meter
#print axioms high_meter
#print axioms word_meter
#print axioms room_cost
end PriorArt.RippleMeter
