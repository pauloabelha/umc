import Std.Tactic

namespace UMC.CM2Lower

inductive Reg | a | b
  deriving DecidableEq, Repr

structure Word where
  a : Nat
  b : Nat
  deriving DecidableEq, Repr

def Word.read (w : Word) : Reg → Nat
  | .a => w.a
  | .b => w.b

def Word.write (w : Word) : Reg → Nat → Word
  | .a, v => ⟨v,w.b⟩
  | .b, v => ⟨w.a,v⟩

structure State where
  pc : Nat
  word : Word
  deriving DecidableEq, Repr

inductive Edge where
  | inc (r : Reg) (next : Nat)
  | dec (r : Reg) (onZero onPositive : Nat)
  | wire (next : Nat)
  deriving DecidableEq, Repr

/-- This is the exact CM2 instruction set, no extra branch or zero-test. -/
inductive Instr where
  | inc (r : Reg)
  | dec (r : Reg) (onPositive : Nat)
  deriving DecidableEq, Repr

def addr (p : Nat) := 3*p

def encode (s : State) : State := ⟨addr s.pc, s.word⟩

def srcAtomic (e : Edge) (s : State) : State :=
  match e with
  | .inc r j => ⟨j,s.word.write r (s.word.read r+1)⟩
  | .dec r z j => if s.word.read r = 0 then ⟨z,s.word⟩
    else ⟨j,s.word.write r (s.word.read r-1)⟩
  | .wire j => ⟨j,s.word⟩

def tgtAtomic (i : Instr) (s : State) : State :=
  match i with
  | .inc r => ⟨s.pc+1,s.word.write r (s.word.read r+1)⟩
  | .dec r j => if s.word.read r = 0 then ⟨s.pc+1,s.word⟩
    else ⟨j,s.word.write r (s.word.read r-1)⟩

def srcStep (P : List Edge) (s : State) : State :=
  match P[s.pc]? with
  | none => s
  | some e => srcAtomic e s

def tgtStep (Q : List Instr) (s : State) : State :=
  match Q[s.pc]? with
  | none => s
  | some i => tgtAtomic i s

def block : Edge → List Instr
  | .inc r j => [.inc r, .inc r, .dec r (addr j)]
  | .dec r z j => [.dec r (addr j), .inc r, .dec r (addr z)]
  | .wire j => [.inc .a, .dec .a (addr j), .inc .a]

def lower (P : List Edge) : List Instr := P.flatMap block

theorem blockLength (e : Edge) : (block e).length = 3 := by cases e <;> rfl

theorem codeLength (P : List Edge) : (lower P).length = addr P.length := by
  induction P with
  | nil => rfl
  | cons e P ih =>
    simp [lower, List.flatMap_cons, blockLength, show (P.flatMap block).length = _ from ih,
      addr, Nat.mul_add, Nat.add_comm]

theorem fetchSlot (P : List Edge) (i k : Nat) (hk : k < 3) :
    (lower P)[addr i+k]? = P[i]?.bind (fun e => (block e)[k]?) := by
  induction P generalizing i with
  | nil => rfl
  | cons e P ih =>
    cases i with
    | zero =>
      simp only [addr, Nat.mul_zero, Nat.zero_add, lower, List.flatMap_cons]
      rw [List.getElem?_append_left (by simpa [blockLength] using hk)]
      rfl
    | succ i =>
      change (block e ++ lower P)[addr (i+1)+k]? = _
      rw [List.getElem?_append_right (by rw [blockLength]; simp only [addr]; omega),
        blockLength, show addr (i+1)+k-3 = addr i+k by simp only [addr]; omega, ih]
      rfl

def iter (f : State → State) : Nat → State → State
  | 0, s => s
  | n+1, s => iter f n (f s)

theorem append (f : State → State) (m n : Nat) (s : State) :
    iter f (m+n) s = iter f n (iter f m s) := by
  induction m generalizing s with
  | zero => simp [iter]
  | succ m ih =>
    rw [show m+1+n=m+n+1 by omega]
    simp only [iter, ih]

theorem fetch (P : List Edge) (i k : Nat) (hk : k < 3) (e : Edge)
    (h : P[i]? = some e) :
    (lower P)[addr i+k]? = (block e)[k]? := by rw [fetchSlot P i k hk, h]; rfl

@[simp] theorem wordReadWrite (w : Word) (r : Reg) (v : Nat) :
    (w.write r v).read r = v := by cases r <;> rfl
@[simp] theorem wordWriteRead (w : Word) (r : Reg) : w.write r (w.read r) = w := by
  cases w <;> cases r <;> rfl
@[simp] theorem wordWriteWrite (w : Word) (r : Reg) (a b : Nat) :
    (w.write r a).write r b = w.write r b := by
  cases r <;> rfl

theorem trampoline (s : State) (r : Reg) (next : Nat) :
    tgtAtomic (.dec r next) (tgtAtomic (.inc r) s) = ⟨next,s.word⟩ := by
  simp [tgtAtomic]

theorem slotStep (P : List Edge) (i k : Nat) (hk : k < 3) (w : Word) (e : Edge)
    (h : P[i]? = some e) (inst : Instr) (he : (block e)[k]? = some inst) :
    tgtStep (lower P) ⟨addr i+k,w⟩ = tgtAtomic inst ⟨addr i+k,w⟩ := by
  simp [tgtStep, fetch P i k hk e h, he]

theorem slotInc (P : List Edge) (i k : Nat) (hk : k < 3) (w : Word) (e : Edge)
    (h : P[i]? = some e) (r : Reg) (he : (block e)[k]? = some (.inc r)) :
    tgtStep (lower P) ⟨addr i+k,w⟩ = ⟨addr i+k+1,w.write r (w.read r+1)⟩ := by
  rw [slotStep P i k hk w e h (.inc r) he]
  rfl

theorem slotDec (P : List Edge) (i k : Nat) (hk : k < 3) (w : Word) (e : Edge)
    (h : P[i]? = some e) (r : Reg) (j : Nat) (he : (block e)[k]? = some (.dec r j)) :
    tgtStep (lower P) ⟨addr i+k,w⟩ =
      if w.read r = 0 then ⟨addr i+k+1,w⟩ else ⟨j,w.write r (w.read r-1)⟩ := by
  rw [slotStep P i k hk w e h (.dec r j) he]
  rfl

def macroTicks (e : Edge) (w : Word) : Nat :=
  match e with
  | .inc _ _ => 3
  | .dec r _ _ => if w.read r = 0 then 3 else 1
  | .wire _ => 2

theorem edgeRefines (P : List Edge) (i : Nat) (w : Word) (e : Edge)
    (h : P[i]? = some e) :
    iter (tgtStep (lower P)) (macroTicks e w) (encode ⟨i,w⟩) = encode (srcAtomic e ⟨i,w⟩) := by
  cases e with
  | inc r j =>
    change tgtStep (lower P) (tgtStep (lower P) (tgtStep (lower P) ⟨addr i+0,w⟩)) = _
    rw [slotInc P i 0 (by decide) w _ h r rfl]
    change tgtStep (lower P) (tgtStep (lower P) ⟨addr i+1,_⟩) = _
    rw [slotInc P i 1 (by decide) _ _ h r rfl]
    change tgtStep (lower P) ⟨addr i+2,_⟩ = _
    rw [slotDec P i 2 (by decide) _ _ h r (addr j) rfl]
    simp [encode, srcAtomic]
  | dec r z j =>
    by_cases hz : w.read r = 0
    · rw [show macroTicks (.dec r z j) w = 3 by simp [macroTicks, hz]]
      change tgtStep (lower P) (tgtStep (lower P) (tgtStep (lower P) ⟨addr i+0,w⟩)) = _
      rw [slotDec P i 0 (by decide) w _ h r (addr j) rfl, if_pos hz]
      change tgtStep (lower P) (tgtStep (lower P) ⟨addr i+1,_⟩) = _
      rw [slotInc P i 1 (by decide) _ _ h r rfl]
      change tgtStep (lower P) ⟨addr i+2,_⟩ = _
      rw [slotDec P i 2 (by decide) _ _ h r (addr z) rfl]
      simp [encode,srcAtomic,hz]
      rw [← hz, wordWriteRead]
    · rw [show macroTicks (.dec r z j) w = 1 by simp [macroTicks, hz]]
      change tgtStep (lower P) ⟨addr i+0,w⟩ = _
      rw [slotDec P i 0 (by decide) w _ h r (addr j) rfl]
      simp [encode,srcAtomic,hz]
  | wire j =>
    change tgtStep (lower P) (tgtStep (lower P) ⟨addr i+0,w⟩) = _
    rw [slotInc P i 0 (by decide) w _ h .a rfl]
    change tgtStep (lower P) ⟨addr i+1,_⟩ = _
    rw [slotDec P i 1 (by decide) _ _ h .a (addr j) rfl]
    simp [encode,srcAtomic]


theorem macroPos (e : Edge) (w : Word) : 0 < macroTicks e w := by
  cases e <;> simp [macroTicks]
  split <;> decide

theorem macroMax (e : Edge) (w : Word) : macroTicks e w ≤ 3 := by
  cases e <;> simp [macroTicks]
  split <;> decide

theorem beforePc (P : List Edge) (i : Nat) (w : Word) (e : Edge)
    (h : P[i]? = some e) (n : Nat) (hn : 0 < n) (ht : n < macroTicks e w) :
    (iter (tgtStep (lower P)) n (encode ⟨i,w⟩)).pc = addr i+n := by
  have hm := macroMax e w
  have hcases : n=1 ∨ n=2 := by omega
  cases e with
  | inc r j =>
    rcases hcases with h1 | h2 <;> subst n
    · change (tgtStep (lower P) ⟨addr i+0,w⟩).pc = _
      rw [slotInc P i 0 (by decide) w _ h r rfl]
    · change (tgtStep (lower P) (tgtStep (lower P) ⟨addr i+0,w⟩)).pc = _
      rw [slotInc P i 0 (by decide) w _ h r rfl]
      change (tgtStep (lower P) ⟨addr i+1,_⟩).pc = _
      rw [slotInc P i 1 (by decide) _ _ h r rfl]
  | dec r z j =>
    have hz : w.read r = 0 := by
      by_cases he : w.read r = 0
      · exact he
      · simp [macroTicks, he] at ht; omega
    rcases hcases with h1 | h2 <;> subst n
    · change (tgtStep (lower P) ⟨addr i+0,w⟩).pc = _
      rw [slotDec P i 0 (by decide) w _ h r (addr j) rfl, if_pos hz]
    · change (tgtStep (lower P) (tgtStep (lower P) ⟨addr i+0,w⟩)).pc = _
      rw [slotDec P i 0 (by decide) w _ h r (addr j) rfl, if_pos hz]
      change (tgtStep (lower P) ⟨addr i+1,_⟩).pc = _
      rw [slotInc P i 1 (by decide) _ _ h r rfl]
  | wire j =>
    have h1 : n = 1 := by simp [macroTicks] at ht; omega
    subst n
    change (tgtStep (lower P) ⟨addr i+0,w⟩).pc = _
    rw [slotInc P i 0 (by decide) w _ h .a rfl]

theorem beforeCheckpoint (P : List Edge) (i : Nat) (w : Word) (e : Edge)
    (h : P[i]? = some e) (n : Nat) (hn : 0 < n) (ht : n < macroTicks e w) :
    let pc := (iter (tgtStep (lower P)) n (encode ⟨i,w⟩)).pc
    pc < (lower P).length ∧ pc % 3 ≠ 0 := by
  rw [beforePc P i w e h n hn ht, codeLength]
  have hi : i < P.length := ((List.getElem?_eq_some_iff.mp h)).choose
  have hm := macroMax e w
  simp only [addr]
  omega

def sourceHalted (P : List Edge) (s : State) : Prop := P.length ≤ s.pc
def targetHalted (Q : List Instr) (s : State) : Prop := Q.length ≤ s.pc

theorem haltAtEncoding (P : List Edge) (s : State) :
    targetHalted (lower P) (encode s) ↔ sourceHalted P s := by
  simp only [sourceHalted, targetHalted, codeLength, encode, addr]
  omega

theorem tgtStepGrowth (Q : List Instr) (s : State) (r : Reg) :
    (tgtStep Q s).word.read r ≤ s.word.read r+1 := by
  cases h : Q[s.pc]? with
  | none => simp [tgtStep, h]
  | some i =>
    cases i with
    | inc u => cases r <;> cases u <;> simp [tgtStep,h,tgtAtomic,Word.read,Word.write]
    | dec u k =>
      simp only [tgtStep,h,tgtAtomic]
      split
      · simp
      · cases r <;> cases u <;> simp [Word.read,Word.write] <;> omega

theorem traceGrowth (Q : List Instr) (s : State) (r : Reg) (n : Nat) :
    (iter (tgtStep Q) n s).word.read r ≤ s.word.read r+n := by
  induction n generalizing s with
  | zero => simp [iter]
  | succ n ih =>
    have hg := tgtStepGrowth Q s r
    have H := ih (tgtStep Q s)
    simp only [iter]
    omega

theorem srcGrowth (e : Edge) (s : State) (r : Reg) :
    (srcAtomic e s).word.read r ≤ s.word.read r+1 := by
  cases e with
  | inc u j => cases r <;> cases u <;> simp [srcAtomic,Word.read,Word.write]
  | dec u z k =>
    simp only [srcAtomic]
    split
    · simp
    · cases r <;> cases u <;> simp [Word.read,Word.write] <;> omega
  | wire j => simp [srcAtomic]

theorem macroHeadroom (P : List Edge) (i : Nat) (w : Word) (e : Edge)
    (h : P[i]? = some e) (r : Reg) (n : Nat) (hn : n ≤ macroTicks e w) :
    (iter (tgtStep (lower P)) n (encode ⟨i,w⟩)).word.read r ≤ w.read r+2 := by
  by_cases he : n = macroTicks e w
  · rw [he, edgeRefines P i w e h]
    have hg := srcGrowth e ⟨i,w⟩ r
    simpa [encode] using Nat.le_trans hg (show w.read r+1 ≤ w.read r+2 by omega)
  · have hm := macroMax e w
    have hg := traceGrowth (lower P) (encode ⟨i,w⟩) r n
    change _ ≤ w.read r+n at hg
    omega

theorem finiteRun (P : List Edge) (m : Nat) (s : State) :
    ∃ n, iter (tgtStep (lower P)) n (encode s) = encode (iter (srcStep P) m s) := by
  induction m generalizing s with
  | zero => exact ⟨0,rfl⟩
  | succ m ih =>
    cases h : P[s.pc]? with
    | none =>
      simpa [iter, srcStep, h] using ih s
    | some e =>
      obtain ⟨n,hn⟩ := ih (srcAtomic e s)
      have first := edgeRefines P s.pc s.word e h
      cases s with
      | mk i w =>
        refine ⟨macroTicks e w+n, ?_⟩
        rw [append,first]
        simpa [iter,srcStep,h] using hn


theorem stable (f : State → State) (s : State) (h : f s = s) (n : Nat) :
    iter f n s = s := by
  induction n with
  | zero => rfl
  | succ n ih => simp [iter,h,ih]

theorem haltReflect (P : List Edge) (fuel : Nat) (s : State)
    (h : targetHalted (lower P) (iter (tgtStep (lower P)) fuel (encode s))) :
    ∃ k, sourceHalted P (iter (srcStep P) k s) ∧
      iter (tgtStep (lower P)) fuel (encode s) = encode (iter (srcStep P) k s) := by
  induction fuel using Nat.strongRecOn generalizing s with
  | ind fuel ih =>
    cases hfetch : P[s.pc]? with
    | none =>
      have hs : sourceHalted P s := List.getElem?_eq_none_iff.mp hfetch
      have ht := (haltAtEncoding P s).2 hs
      have hstop : (lower P)[(encode s).pc]? = none := List.getElem?_eq_none ht
      have hfixed : tgtStep (lower P) (encode s) = encode s := by simp [tgtStep,hstop]
      exact ⟨0,hs,stable _ _ hfixed fuel⟩
    | some e =>
      have hin : s.pc < P.length := (List.getElem?_eq_some_iff.mp hfetch).choose
      have hp : 0 < fuel := by
        cases fuel with
        | zero =>
          have bad := (haltAtEncoding P s).1 h
          unfold sourceHalted at bad
          omega
        | succ f => omega
      have hl : macroTicks e s.word ≤ fuel := by
        by_cases hlt : fuel < macroTicks e s.word
        · have ht := beforeCheckpoint P s.pc s.word e hfetch fuel hp hlt
          cases s with
          | mk i w => exact False.elim (Nat.not_lt_of_ge h ht.1)
        · omega
      have hshift : iter (tgtStep (lower P)) fuel (encode s) =
          iter (tgtStep (lower P)) (fuel-macroTicks e s.word) (encode (srcAtomic e s)) := by
        calc
          _ = iter (tgtStep (lower P)) (macroTicks e s.word + (fuel-macroTicks e s.word)) (encode s) :=
            congrArg (fun n => iter (tgtStep (lower P)) n (encode s)) (by omega)
          _ = _ := by
            rw [append]
            cases s with
            | mk i w => rw [edgeRefines P i w e hfetch]
      rw [hshift] at h
      have hh := macroPos e s.word
      obtain ⟨k,hk,heq⟩ := ih (fuel-macroTicks e s.word) (by omega) (srcAtomic e s) h
      refine ⟨k+1,?_,?_⟩
      · simpa [iter,srcStep,hfetch] using hk
      · rw [hshift]
        simpa [iter,srcStep,hfetch] using heq

theorem resultIff (P : List Edge) (s : State) (w : Word) :
    (∃ n, let t := iter (tgtStep (lower P)) n (encode s)
      targetHalted (lower P) t ∧ t.word=w) ↔
    (∃ k, let a := iter (srcStep P) k s
      sourceHalted P a ∧ a.word=w) := by
  constructor
  · rintro ⟨n,hn,hw⟩
    obtain ⟨k,hk,he⟩ := haltReflect P n s hn
    change (iter (tgtStep (lower P)) n (encode s)).word=w at hw
    rw [he] at hw
    exact ⟨k,hk,hw⟩
  · rintro ⟨k,hk,hw⟩
    obtain ⟨n,he⟩ := finiteRun P k s
    have ht := (haltAtEncoding P (iter (srcStep P) k s)).2 hk
    refine ⟨n,?_,?_⟩
    · change targetHalted (lower P) (iter (tgtStep (lower P)) n (encode s))
      rwa [he]
    · change (iter (tgtStep (lower P)) n (encode s)).word=w
      rwa [he]

def transfer : List Edge := [.dec .a 3 1, .inc .b 2, .wire 0]

example : iter (srcStep transfer) 7 ⟨0,⟨2,3⟩⟩ = ⟨3,⟨0,5⟩⟩ := rfl
example : iter (tgtStep (lower transfer)) 15 ⟨0,⟨2,3⟩⟩ = ⟨9,⟨0,5⟩⟩ := rfl
example : (lower transfer).length = 9 := rfl

#print axioms resultIff
#print axioms edgeRefines
#print axioms beforeCheckpoint
#print axioms macroHeadroom
#print axioms finiteRun
end UMC.CM2Lower
