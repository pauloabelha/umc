import RippleBit
namespace PriorArt.RippleSeries
open Common Certificate

def shiftPos (k : Nat) (out : Nat → Position) : Position → Position
  | .inlet i p => .inlet (k+i) p
  | .exit e => out e

def shifted (k : Nat) (out : Nat → Position) (s : Site) : Site :=
  {s with wires := s.wires.map (shiftPos k out)}

/-- Append low digit at new physical leaf identities; all old wires remain.
    Low digit exits may be attached only according to the fixed mapping. -/
def attach (hi lo : Circuit) (out : Nat → Position) : Circuit :=
  ⟨hi.sites ++ lo.sites.map (shifted hi.sites.length out), hi.exitCount⟩

def liftLow (hi : Circuit) (out : Nat → Position) (s : List Nat) (q : Config) : Config :=
  ⟨shiftPos hi.sites.length out q.pos, s ++ q.state⟩

def liftHigh (s : List Nat) (q : Config) : Config := ⟨q.pos, q.state ++ s⟩

theorem low_step (hi lo : Circuit) (out : Nat → Position) (s : List Nat)
    (len : s.length = hi.sites.length)
    (q t : Config) (h : advance lo q = some t) :
    advance (attach hi lo out) (liftLow hi out s q) =
      some (liftLow hi out s t) := by
  rcases q with ⟨p,st⟩
  cases p with
  | exit e => simp [advance] at h
  | inlet i p =>
    have z : hi.sites.length + i - hi.sites.length = i := by omega
    have sr : ((attach hi lo out).sites)[hi.sites.length+i]? =
        (lo.sites[i]?).map (shifted hi.sites.length out) := by
      simp [attach,List.getElem?_append_right (show hi.sites.length ≤ hi.sites.length+i by omega),z,List.getElem?_map]
    have tr : (s ++ st)[hi.sites.length+i]? = st[i]? := by
      rw [List.getElem?_append_right (by omega),len,z]
    cases hs : lo.sites[i]? with
    | none => simp [advance,hs,bind,Option.bind] at h
    | some site =>
      cases hb : st[i]? with
      | none => simp [advance,hs,hb,bind,Option.bind] at h
      | some old =>
        cases hr : site.component.rows.find? (fun r => r.inlet == p && r.old == old) with
        | none => simp [advance,hs,hb,hr,bind,Option.bind] at h
        | some row =>
          cases hw : site.wires[row.outlet]? with
          | none => simp [advance,hs,hb,hr,hw,bind,Option.bind] at h
          | some dest =>
            have h' : t = ⟨dest, st.set i row.new⟩ := by
              simpa [advance,hs,hb,hr,hw,bind,Option.bind,pure] using h.symm
            subst t
            simp only [liftLow,shiftPos,advance,sr,hs,tr,hb,shifted,Option.map_some,bind,Option.bind,hr,List.getElem?_map,hw,pure]
            rw [List.set_append_right (hi.sites.length+i) row.new (by omega),len,z]

theorem high_step (hi lo : Circuit) (out : Nat → Position) (s : List Nat)
    (q t : Config) (len : q.state.length = hi.sites.length)
    (h : advance hi q = some t) :
    advance (attach hi lo out) (liftHigh s q) =
      some (liftHigh s t) := by
  rcases q with ⟨p,st⟩
  cases p with
  | exit e => simp [advance] at h
  | inlet i p =>
    cases hs : hi.sites[i]? with
    | none => simp [advance,hs,bind,Option.bind] at h
    | some site =>
      have bound : i < hi.sites.length := by
        by_cases z : i < hi.sites.length
        · exact z
        · have hn : hi.sites[i]? = none := List.getElem?_eq_none_iff.mpr (by omega)
          rw [hs] at hn
          contradiction
      have sr : ((attach hi lo out).sites)[i]? = some site := by
        change (hi.sites ++ lo.sites.map (shifted hi.sites.length out))[i]? = some site
        rw [List.getElem?_append_left bound,hs]
      have tr : (st ++ s)[i]? = st[i]? := List.getElem?_append_left (by change st.length = hi.sites.length at len; omega)
      cases hb : st[i]? with
      | none => simp [advance,hs,hb,bind,Option.bind] at h
      | some old =>
        cases hr : site.component.rows.find? (fun r => r.inlet == p && r.old == old) with
        | none => simp [advance,hs,hb,hr,bind,Option.bind] at h
        | some row =>
          cases hw : site.wires[row.outlet]? with
          | none => simp [advance,hs,hb,hr,hw,bind,Option.bind] at h
          | some dest =>
            have h' : t = ⟨dest, st.set i row.new⟩ := by
              simpa [advance,hs,hb,hr,hw,bind,Option.bind,pure] using h.symm
            subst t
            simp only [liftHigh,advance,sr,tr,hb,bind,Option.bind,hr,hw,pure]
            rw [List.set_append_left i row.new (by change st.length = hi.sites.length at len; omega)]

theorem advance_length {c : Circuit} {q t : Config} (h : advance c q = some t) :
    t.state.length = q.state.length := by
  rcases q with ⟨p,st⟩
  cases p with
  | exit e => simp [advance] at h
  | inlet i p =>
    cases hs : c.sites[i]? with
    | none => simp [advance,hs,bind,Option.bind] at h
    | some site =>
      cases hb : st[i]? with
      | none => simp [advance,hs,hb,bind,Option.bind] at h
      | some old =>
        cases hr : site.component.rows.find? (fun r => r.inlet == p && r.old == old) with
        | none => simp [advance,hs,hb,hr,bind,Option.bind] at h
        | some row =>
          cases hw : site.wires[row.outlet]? with
          | none => simp [advance,hs,hb,hr,hw,bind,Option.bind] at h
          | some dest =>
            have h' : t = ⟨dest, st.set i row.new⟩ := by
              simpa [advance,hs,hb,hr,hw,bind,Option.bind,pure] using h.symm
            subst t
            simp

theorem low_run (hi lo : Circuit) (out : Nat → Position) (s : List Nat)
    (len : s.length = hi.sites.length) (n : Nat) (q t : Config)
    (h : run (advance lo) n q = some t) :
    run (advance (attach hi lo out)) n (liftLow hi out s q) =
      some (liftLow hi out s t) := by
  induction n generalizing q with
  | zero =>
    simp [run] at h
    subst t
    rfl
  | succ n ih =>
    cases hq : advance lo q with
    | none => simp [run,hq] at h
    | some u =>
      have next : run (advance lo) n u = some t := by simpa [run,hq] using h
      simp only [run,low_step hi lo out s len q u hq,Option.bind_some]
      exact ih u next

theorem high_run (hi lo : Circuit) (out : Nat → Position) (s : List Nat)
    (n : Nat) (q t : Config) (len : q.state.length = hi.sites.length)
    (h : run (advance hi) n q = some t) :
    run (advance (attach hi lo out)) n (liftHigh s q) =
      some (liftHigh s t) := by
  induction n generalizing q with
  | zero =>
    simp [run] at h
    subst t
    rfl
  | succ n ih =>
    cases hq : advance hi q with
    | none => simp [run,hq] at h
    | some u =>
      have next : run (advance hi) n u = some t := by simpa [run,hq] using h
      simp only [run,high_step hi lo out s q u len hq,Option.bind_some]
      exact ih u ((advance_length hq).trans len) next

/-- Terminal states in the circuit cannot be traversed. Thus a successful
    positive run reaching a terminal is a first-exit without extra hypotheses. -/
theorem run_first {c : Circuit} {q t : Config} {n : Nat}
    (pos : n > 0) (h : run (advance c) n q = some t) (fin : ready t = true) :
    FirstExit (advance c) (fun q => ready q = true) q t n := by
  refine ⟨pos,h,fin,?_⟩
  intro i _ lt
  obtain ⟨u,ur⟩ := run_prefix h (by omega : i ≤ n)
  refine ⟨u,ur,?_⟩
  intro uf
  have stop : advance c u = none := by
    rcases u with ⟨p,s⟩
    cases p <;> simp [ready,advance] at *
  have split : n = i + ((n-i-1)+1) := by omega
  rw [split,run_append,ur] at h
  simp [Option.bind_some,run,stop] at h

end PriorArt.RippleSeries

namespace PriorArt.RippleWord
open Common Certificate RippleSeries
open PriorArt.RippleBit

abbrev Operand := Nat → Bool
def shift (a : Operand) : Operand := fun i => a (i+1)

def entry : Nat → Bool → Position
  | 0,c => .exit c.toNat
  | n+1,c => shiftPos (34*n) (fun e => .exit e) (RippleBitBlueprint.entry c)

def connect (n : Nat) (e : Nat) : Position :=
  if e < 2 then entry n (e == 1) else .exit 2

/-- The generator allocates low cells after the existing high cells,
    exactly as the JS right-to-left loop. There is no dynamic wiring. -/
def blueprint : Nat → Circuit
  | 0 => ⟨[],3⟩
  | n+1 => attach (blueprint n) RippleBitBlueprint.circuit (connect n)

@[simp] theorem blueprint_count (n : Nat) :
    (blueprint n).sites.length = 34*n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    simp [blueprint,attach,ih,RippleBitBlueprint.circuit]
    omega

def load : Nat → Operand → Operand → List Nat
  | 0,_,_ => []
  | n+1,a,b => load n (shift a) (shift b) ++ encode (a 0) (b 0)

@[simp] theorem load_count (n : Nat) (a b : Operand) : (load n a b).length = 34*n := by
  induction n generalizing a b with
  | zero => rfl
  | succ n ih =>
    simp [load,ih,encode,RippleBitBlueprint.template]
    omega

def nextCarry (a b c : Bool) : Bool := carryBit a b c == 1

def finalCarry : Nat → Operand → Operand → Bool → Bool
  | 0,_,_,c => c
  | n+1,a,b,c => finalCarry n (shift a) (shift b) (nextCarry (a 0) (b 0) c)

def sumOperand : Nat → Operand → Operand → Bool → Operand
  | 0,_,_,_ => fun _ => false
  | n+1,a,b,c =>
    fun i => match i with
      | 0 => sumBit (a 0) (b 0) c
      | j+1 => sumOperand n (shift a) (shift b) (nextCarry (a 0) (b 0) c) j

def wordCost : Nat → Operand → Operand → Bool → Nat
  | 0,_,_,_ => 0
  | n+1,a,b,c => cost (a 0) c + wordCost n (shift a) (shift b) (nextCarry (a 0) (b 0) c)

theorem carry_range (a b c : Bool) : carryBit a b c = (nextCarry a b c).toNat := by
  cases a <;> cases b <;> cases c <;> rfl

theorem word_run (n : Nat) (a b : Operand) (c : Bool) :
    run (advance (blueprint n)) (wordCost n a b c)
      ⟨entry n c, load n a b⟩ =
    some ⟨.exit (finalCarry n a b c).toNat, load n a (sumOperand n a b c)⟩ := by
  induction n generalizing a b c with
  | zero => rfl
  | succ n ih =>
    let hi := blueprint n
    let lo := RippleBitBlueprint.circuit
    let hstore := load n (shift a) (shift b)
    have len : hstore.length = hi.sites.length := by simp [hi,hstore]
    let lc := claim (a 0) (b 0) c
    have lowPath := (full_adder (a 0) (b 0) c).result
    have low := low_run hi lo (connect n) hstore len (cost (a 0) c) lc.initial lc.expected lowPath
    have startEq : liftLow hi (connect n) hstore lc.initial = ⟨entry (n+1) c, load (n+1) a b⟩ := by
      cases c <;> simp [liftLow,hi,lc,claim,entry,load,hstore,shiftPos,RippleBitBlueprint.entry]
    have intermediate : liftLow hi (connect n) hstore lc.expected =
      liftHigh (encode (a 0) (sumBit (a 0) (b 0) c))
        ⟨entry n (nextCarry (a 0) (b 0) c), hstore⟩ := by
      simp [liftLow,liftHigh,lc,claim,shiftPos,connect,carry_range]
      cases (nextCarry (a 0) (b 0) c) <;> rfl
    rw [startEq,intermediate] at low
    have high := high_run hi lo (connect n) (encode (a 0) (sumBit (a 0) (b 0) c))
      (wordCost n (shift a) (shift b) (nextCarry (a 0) (b 0) c))
      ⟨entry n (nextCarry (a 0) (b 0) c),hstore⟩
      ⟨.exit (finalCarry n (shift a) (shift b) (nextCarry (a 0) (b 0) c)).toNat,
        load n (shift a) (sumOperand n (shift a) (shift b) (nextCarry (a 0) (b 0) c))⟩
      len (ih (shift a) (shift b) (nextCarry (a 0) (b 0) c))
    change run (advance (attach hi lo (connect n))) (_ + _)
      ⟨entry (n+1) c, load (n+1) a b⟩ = _
    rw [run_append, low, Option.bind_some,high]
    rfl

theorem word_first (n : Nat) (a b : Operand) (c : Bool) :
    FirstExit (advance (blueprint (n+1))) (fun q => ready q = true)
      ⟨entry (n+1) c, load (n+1) a b⟩
      ⟨.exit (finalCarry (n+1) a b c).toNat, load (n+1) a (sumOperand (n+1) a b c)⟩
      (wordCost (n+1) a b c) := by
  apply run_first _ (word_run (n+1) a b c) rfl
  simp [wordCost,cost]
  omega

/-- Numeric interpretation, low digit first. No integer interpretation
    participates in the literal wire semantics used by word_run. -/
def value : Nat → Operand → Nat
  | 0,_ => 0
  | n+1,a => (a 0).toNat + 2*value n (shift a)

theorem arithmetic (n : Nat) (a b : Operand) (c : Bool) :
    value n (sumOperand n a b c) + 2^n * (finalCarry n a b c).toNat =
      value n a + value n b + c.toNat := by
  induction n generalizing a b c with
  | zero => simp [value,finalCarry]
  | succ n ih =>
    have h := ih (shift a) (shift b) (nextCarry (a 0) (b 0) c)
    have loc : (sumBit (a 0) (b 0) c).toNat + 2*(nextCarry (a 0) (b 0) c).toNat =
        (a 0).toNat + (b 0).toNat + c.toNat := by
      cases (a 0) <;> cases (b 0) <;> cases c <;> rfl
    change (sumBit (a 0) (b 0) c).toNat + 2*value n
      (sumOperand n (shift a) (shift b) (nextCarry (a 0) (b 0) c)) +
      2^(n+1) * (finalCarry n (shift a) (shift b) (nextCarry (a 0) (b 0) c)).toNat = _
    rw [Nat.pow_succ,Nat.mul_comm (2^n) 2,Nat.mul_assoc]
    simp only [value]
    omega

theorem wordCost_bounds (n : Nat) (a b : Operand) (c : Bool) :
    36*n ≤ wordCost n a b c ∧ wordCost n a b c ≤ 50*n := by
  induction n generalizing a b c with
  | zero => simp [wordCost]
  | succ n ih =>
    have h := ih (shift a) (shift b) (nextCarry (a 0) (b 0) c)
    have hc : 36 ≤ cost (a 0) c ∧ cost (a 0) c ≤ 50 := by
      cases (a 0) <;> cases c <;> decide
    simp only [wordCost]
    omega

#print axioms RippleSeries.low_run
#print axioms RippleSeries.high_run
#print axioms word_first
#print axioms arithmetic
#print axioms wordCost_bounds
end PriorArt.RippleWord
