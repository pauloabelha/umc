import Std.Tactic
namespace UMC.FractionTrial
inductive PC where
  | scan (r : Nat) | carry | done (r : Nat)
  deriving DecidableEq, Repr
inductive Instr where
  | incA (next : PC)
  | decB (onZero onPositive : PC)
  deriving DecidableEq, Repr
structure Config where
  pc : PC
  a : Nat
  b : Nat
  deriving DecidableEq, Repr

/-- q is fixed when emitting the instruction table; every scan address has a fixed pair of continuations. -/
def code (q : Nat) : PC → Option Instr
  | .scan r => some (.decB (.done r) (if r+1 = q then .carry else .scan (r+1)))
  | .carry => some (.incA (.scan 0))
  | .done _ => none

def step (q : Nat) (c : Config) : Config :=
  match code q c.pc with
  | none => c
  | some (.incA next) => ⟨next, c.a+1, c.b⟩
  | some (.decB z k) =>
    if c.b = 0 then ⟨z, c.a, c.b⟩ else ⟨k, c.a, c.b-1⟩

def run (q : Nat) : Nat → Config → Config
  | 0, c => c
  | n+1, c => run q n (step q c)

/-- Prefix of the scan before the modulus boundary; does not touch A. -/
theorem scanPrefix (q : Nat) (n : Nat) (r a tail : Nat) (h : r+n < q) :
    run q n ⟨.scan r, a, n+tail⟩ = ⟨.scan (r+n), a, tail⟩ := by
  induction n generalizing r a tail with
  | zero => simp [run]
  | succ n ih =>
    have hr : r+1 ≠ q := by omega
    have he : n+1+tail-1 = n+tail := by omega
    simp only [run, step, code, if_neg hr, show n+1+tail ≠ 0 by omega, ↓reduceIte, he]
    rw [ih (r+1) a tail (by omega)]
    congr 1
    congr 1
    omega

theorem append (q m n : Nat) (c : Config) :
    run q (m+n) c = run q n (run q m c) := by
  induction m generalizing c with
  | zero => simp [run]
  | succ m ih =>
    rw [show m+1+n=m+n+1 by omega]
    simp only [run, ih]

/-- One whole block of q physical decrements, then one increment. -/
theorem wholeBlock (q a tail : Nat) (hq : 0 < q) :
    run q (q+1) ⟨.scan 0, a, q+tail⟩ = ⟨.scan 0, a+1, tail⟩ := by
  rw [show q+1=(q-1)+2 by omega, append]
  have hp : q-1+(tail+1)=q+tail := by omega
  have hh := scanPrefix q (q-1) 0 a (tail+1) (by omega)
  rw [hp] at hh
  rw [hh]
  simp [run, step, code, show q-1+1=q by omega]


theorem wholeBlocks (q k a tail : Nat) (hq : 0 < q) :
    run q (k*(q+1)) ⟨.scan 0, a, k*q+tail⟩ = ⟨.scan 0, a+k, tail⟩ := by
  induction k generalizing a with
  | zero => simp [run]
  | succ k ih =>
    rw [show (k+1)*(q+1)=(q+1)+k*(q+1) by simp [Nat.add_mul, Nat.add_comm],
        append, show (k+1)*q+tail=q+(k*q+tail) by simp [Nat.add_mul]; omega]
    rw [wholeBlock q a (k*q+tail) hq, ih]
    congr 1
    omega

/-- A is the quotient and the exit address encodes the remainder. -/
theorem divideReady (q k r : Nat) (hr : r < q) :
    run q (k*(q+1) + r) ⟨.scan 0, 0, k*q+r⟩ = ⟨.scan r, k, 0⟩ := by
  have hq : 0 < q := by omega
  rw [append, wholeBlocks q k 0 r hq, Nat.zero_add]
  have pref := scanPrefix q r 0 k 0 (by omega)
  simp only [Nat.add_zero, Nat.zero_add] at pref
  exact pref

theorem divideExactTrace (q k r : Nat) (hr : r < q) :
    run q (k*(q+1) + r + 1) ⟨.scan 0, 0, k*q+r⟩ = ⟨.done r, k, 0⟩ := by
  rw [append, divideReady q k r hr]
  rfl

example : run 3 8 ⟨.scan 0, 0, 6⟩ = ⟨.scan 0, 2, 0⟩ := rfl
example : run 3 9 ⟨.scan 0, 0, 6⟩ = ⟨.done 0, 2, 0⟩ := rfl
example : run 3 11 ⟨.scan 0, 0, 8⟩ = ⟨.done 2, 2, 0⟩ := rfl
#print axioms divideExactTrace
end UMC.FractionTrial
namespace UMC.FractionTransfer
inductive PC where
  | eat | bump (n : Nat) | done
  deriving DecidableEq, Repr
inductive Instr where
  | incB (next : PC)
  | decA (zero positive : PC)
structure C where
  pc : PC
  a : Nat
  b : Nat
  deriving DecidableEq, Repr

def bumpPC : Nat → PC
  | 0 => .eat
  | n+1 => .bump n

def code (p : Nat) : PC → Option Instr
  | .eat => some (.decA .done (bumpPC p))
  | .bump n => some (.incB (bumpPC n))
  | .done => none

def step (p : Nat) (c : C) : C :=
  match code p c.pc with
  | none => c
  | some (.incB next) => ⟨next, c.a, c.b+1⟩
  | some (.decA z k) =>
    if c.a = 0 then ⟨z, c.a, c.b⟩ else ⟨k, c.a-1, c.b⟩

def run (p : Nat) : Nat → C → C
  | 0, c => c
  | n+1, c => run p n (step p c)

theorem append (p m n : Nat) (c : C) :
    run p (m+n) c = run p n (run p m c) := by
  induction m generalizing c with
  | zero => simp [run]
  | succ m ih =>
    rw [show m+1+n=m+n+1 by omega]
    simp only [run, ih]

theorem bumps (p n a b : Nat) :
    run p n ⟨bumpPC n, a, b⟩ = ⟨.eat, a, b+n⟩ := by
  induction n generalizing b with
  | zero => rfl
  | succ n ih =>
    simp only [run, bumpPC, step, code]
    change run p n ⟨bumpPC n, a, b+1⟩ = _
    rw [ih]
    congr 1
    omega

theorem one (p a b : Nat) :
    run p (p+1) ⟨.eat, a+1, b⟩ = ⟨.eat, a, b+p⟩ := by
  simp [run, step, code, bumps]

theorem drain (p a b : Nat) :
    run p (a*(p+1)) ⟨.eat, a, b⟩ = ⟨.eat, 0, b+a*p⟩ := by
  induction a generalizing b with
  | zero => simp [run]
  | succ a ih =>
    rw [show (a+1)*(p+1)=(p+1)+a*(p+1) by simp [Nat.add_mul, Nat.add_comm],
        append, one, ih]
    simp [Nat.add_mul, Nat.add_assoc, Nat.add_comm, Nat.add_left_comm]

theorem transfer (p a b : Nat) :
    run p (a*(p+1)+1) ⟨.eat, a, b⟩ = ⟨.done, 0, b+a*p⟩ := by
  rw [append, drain]
  rfl

#print axioms transfer
end UMC.FractionTransfer
namespace UMC.FractionProgram

abbrev D := UMC.FractionTrial.Config
abbrev M := UMC.FractionTransfer.C
inductive C where
  | mul (c : M) | trial (c : D) | restore (c : M) | rollback (c : D)
  | hit (a b : Nat) | miss (a b : Nat) | fault (a b : Nat)
  deriving DecidableEq, Repr

/-- Constructors label fixed banks of control locations, not runtime arithmetic decisions. -/
def step (p q : Nat) : C → C
  | .mul c =>
    match c.pc with
    | .done => .trial ⟨.scan 0, c.a, c.b⟩
    | _ => .mul (UMC.FractionTransfer.step p c)
  | .trial c =>
    match c.pc with
    | .done 0 => .hit c.a c.b
    | .done (r+1) => .restore ⟨UMC.FractionTransfer.bumpPC (r+1), c.a, c.b⟩
    | _ => .trial (UMC.FractionTrial.step q c)
  | .restore c =>
    match c.pc with
    | .done => .rollback ⟨.scan 0, c.a, c.b⟩
    | _ => .restore (UMC.FractionTransfer.step q c)
  | .rollback c =>
    match c.pc with
    | .done 0 => .miss c.a c.b
    | .done (_+1) => .fault c.a c.b
    | _ => .rollback (UMC.FractionTrial.step p c)
  | s => s

def iter {α : Type} (f : α → α) : Nat → α → α
  | 0, x => x
  | n+1, x => iter f n (f x)

theorem iter_append {α : Type} (f : α → α) (m n : Nat) (x : α) :
    iter f (m+n) x = iter f n (iter f m x) := by
  induction m generalizing x with
  | zero => simp [iter]
  | succ m ih =>
    rw [show m+1+n=m+n+1 by omega]
    simp only [iter, ih]

theorem stays {α : Type} (f : α → α) (x : α) (h : f x = x) (n : Nat) :
    iter f n x = x := by
  induction n with
  | zero => rfl
  | succ n ih => simp [iter, h, ih]

theorem liftIter {α β : Type} (f : α → α) (g : β → β) (e : α → β)
    (terminal : α → Prop) (fixed : ∀ x, terminal x → f x = x)
    (next : ∀ x, ¬terminal x → g (e x) = e (f x)) (n : Nat) (x : α)
    (h : ¬terminal (iter f n x)) :
    iter g n (e x) = e (iter f n x) := by
  induction n generalizing x with
  | zero => rfl
  | succ n ih =>
    have notX : ¬terminal x := fun ht => h (by rwa [stays f x (fixed x ht)] )
    simp only [iter, next x notX, ih (f x) h]

def mTerm (c : M) : Prop := c.pc = .done
def dTerm (c : D) : Prop := ∃ r, c.pc = .done r

theorem mFixed (n : Nat) (c : M) (h : mTerm c) :
    UMC.FractionTransfer.step n c = c := by
  cases c with
  | mk pc a b => simp [mTerm] at h; subst pc; rfl

theorem dFixed (n : Nat) (c : D) (h : dTerm c) :
    UMC.FractionTrial.step n c = c := by
  cases c with
  | mk pc a b => obtain ⟨r, hr⟩ := h; change pc = _ at hr; subst pc; rfl

theorem mIter (p n : Nat) (x : M) :
    iter (UMC.FractionTransfer.step p) n x = UMC.FractionTransfer.run p n x := by
  induction n generalizing x with
  | zero => rfl
  | succ n ih => simp [iter, UMC.FractionTransfer.run, ih]

theorem dIter (q n : Nat) (x : D) :
    iter (UMC.FractionTrial.step q) n x = UMC.FractionTrial.run q n x := by
  induction n generalizing x with
  | zero => rfl
  | succ n ih => simp [iter, UMC.FractionTrial.run, ih]

theorem mulNext (p q : Nat) (x : M) (h : ¬mTerm x) :
    step p q (.mul x) = .mul (UMC.FractionTransfer.step p x) := by
  cases x with
  | mk pc a b => cases pc <;> simp_all [step, mTerm]

theorem trialNext (p q : Nat) (x : D) (h : ¬dTerm x) :
    step p q (.trial x) = .trial (UMC.FractionTrial.step q x) := by
  cases x with
  | mk pc a b => cases pc <;> simp_all [step, dTerm]

theorem restoreNext (p q : Nat) (x : M) (h : ¬mTerm x) :
    step p q (.restore x) = .restore (UMC.FractionTransfer.step q x) := by
  cases x with
  | mk pc a b => cases pc <;> simp_all [step, mTerm]

theorem rollbackNext (p q : Nat) (x : D) (h : ¬dTerm x) :
    step p q (.rollback x) = .rollback (UMC.FractionTrial.step p x) := by
  cases x with
  | mk pc a b => cases pc <;> simp_all [step, dTerm]

theorem mulSegment (p q x : Nat) :
    iter (step p q) (x*(p+1)+2) (.mul ⟨.eat,x,0⟩) = .trial ⟨.scan 0,0,x*p⟩ := by
  have eq := UMC.FractionTransfer.drain p x 0
  have h : ¬mTerm (iter (UMC.FractionTransfer.step p) (x*(p+1)) ⟨.eat,x,0⟩) := by
    rw [mIter, eq]
    simp [mTerm]
  have lift := liftIter _ _ _ _ (mFixed p) (mulNext p q) _ _ h
  rw [mIter, eq] at lift
  rw [iter_append, lift, Nat.zero_add]
  rfl

theorem trialSegment (p q k r : Nat) (hr : r < q) :
    iter (step p q) (k*(q+1)+r+1) (.trial ⟨.scan 0,0,k*q+r⟩) = .trial ⟨.done r,k,0⟩ := by
  have eq := UMC.FractionTrial.divideReady q k r hr
  have h : ¬dTerm (iter (UMC.FractionTrial.step q) (k*(q+1)+r) ⟨.scan 0,0,k*q+r⟩) := by
    rw [dIter, eq]
    simp [dTerm]
  have lift := liftIter _ _ _ _ (dFixed q) (trialNext p q) _ _ h
  rw [dIter, eq] at lift
  rw [iter_append, lift]
  rfl

theorem restoreFill (p q r k : Nat) :
    iter (step p q) r (.restore ⟨UMC.FractionTransfer.bumpPC r,k,0⟩) = .restore ⟨.eat,k,r⟩ := by
  have eq := UMC.FractionTransfer.bumps q r k 0
  have h : ¬mTerm (iter (UMC.FractionTransfer.step q) r ⟨UMC.FractionTransfer.bumpPC r,k,0⟩) := by
    rw [mIter, eq]; simp [mTerm]
  have lift := liftIter _ _ _ _ (mFixed q) (restoreNext p q) _ _ h
  rw [mIter, eq] at lift
  simpa using lift

theorem restoreDrain (p q k r : Nat) :
    iter (step p q) (k*(q+1)+2) (.restore ⟨.eat,k,r⟩) = .rollback ⟨.scan 0,0,r+k*q⟩ := by
  have eq := UMC.FractionTransfer.drain q k r
  have h : ¬mTerm (iter (UMC.FractionTransfer.step q) (k*(q+1)) ⟨.eat,k,r⟩) := by
    rw [mIter, eq]; simp [mTerm]
  have lift := liftIter _ _ _ _ (mFixed q) (restoreNext p q) _ _ h
  rw [mIter, eq] at lift
  rw [iter_append, lift]
  rfl

theorem rollbackDone (p q x : Nat) (hp : 0 < p) :
    iter (step p q) (x*(p+1)+1) (.rollback ⟨.scan 0,0,x*p⟩) = .rollback ⟨.done 0,x,0⟩ := by
  have eq := UMC.FractionTrial.divideReady p x 0 hp
  simp only [Nat.add_zero] at eq
  have h : ¬dTerm (iter (UMC.FractionTrial.step p) (x*(p+1)) ⟨.scan 0,0,x*p⟩) := by
    rw [dIter, eq]; simp [dTerm]
  have lift := liftIter _ _ _ _ (dFixed p) (rollbackNext p q) _ _ h
  rw [dIter, eq] at lift
  rw [iter_append, lift]
  rfl

theorem rollbackExact (p q x : Nat) (hp : 0 < p) :
    iter (step p q) (x*(p+1)+2) (.rollback ⟨.scan 0,0,x*p⟩) = .miss x 0 := by
  rw [show x*(p+1)+2 = (x*(p+1)+1)+1 by omega, iter_append, rollbackDone p q x hp]
  rfl

def start (x : Nat) : C := .mul ⟨.eat,x,0⟩

/-- Verified first eligible fraction trial: quotient figures only in theorem, not in step. -/
theorem beforeHit (p q x k : Nat) (hq : 0 < q) (hex : x*p=k*q) :
    iter (step p q) ((x*(p+1)+2)+(k*(q+1)+0+1)) (start x) = .trial ⟨.done 0,k,0⟩ := by
  rw [start, iter_append, mulSegment, hex]
  have h := trialSegment p q k 0 hq
  simp only [Nat.add_zero] at h
  simp only [Nat.add_zero]
  exact h

theorem hit (p q x k : Nat) (hq : 0 < q) (hex : x*p=k*q) :
    iter (step p q) ((x*(p+1)+2)+(k*(q+1)+0+1)+1) (start x) = .hit k 0 := by
  rw [iter_append, beforeHit p q x k hq hex]
  rfl

/-- On a miss, the fixed branch restores the numerator and divides exactly by p. -/
theorem beforeMiss (p q x k r : Nat) (hp : 0 < p) (hr : 0 < r) (hrq : r < q) (hex : x*p=k*q+r) :
    iter (step p q) ((x*(p+1)+2)+(k*(q+1)+r+1)+1+r+(k*(q+1)+2)+(x*(p+1)+1))
      (start x) = .rollback ⟨.done 0,x,0⟩ := by
  let a := x*(p+1)+2
  let b := k*(q+1)+r+1
  let c := k*(q+1)+2
  let d := x*(p+1)+1
  change iter (step p q) (a+b+1+r+c+d) (start x) = _
  rw [iter_append (step p q) (a+b+1+r+c) d,
      iter_append (step p q) (a+b+1+r) c,
      iter_append (step p q) (a+b+1) r,
      iter_append (step p q) (a+b) 1,
      iter_append (step p q) a b]
  unfold a b c d
  rw [start, mulSegment, hex, trialSegment p q k r hrq]
  have atRestore : iter (step p q) 1 (.trial ⟨.done r,k,0⟩) =
      .restore ⟨UMC.FractionTransfer.bumpPC r,k,0⟩ := by
    cases r with
    | zero => omega
    | succ j => rfl
  rw [atRestore, restoreFill, restoreDrain, Nat.add_comm r (k*q), ← hex, rollbackDone p q x hp]

theorem miss (p q x k r : Nat) (hp : 0 < p) (hr : 0 < r) (hrq : r < q) (hex : x*p=k*q+r) :
    iter (step p q) ((x*(p+1)+2)+(k*(q+1)+r+1)+1+r+(k*(q+1)+2)+(x*(p+1)+2))
      (start x) = .miss x 0 := by
  rw [show (x*(p+1)+2)+(k*(q+1)+r+1)+1+r+(k*(q+1)+2)+(x*(p+1)+2) =
      ((x*(p+1)+2)+(k*(q+1)+r+1)+1+r+(k*(q+1)+2)+(x*(p+1)+1))+1 by omega,
      iter_append, beforeMiss p q x k r hp hr hrq hex]
  rfl

/-- An observer never treats an internal subprogram port as a public exit. -/
def terminal : C → Prop
  | .hit _ _ | .miss _ _ | .fault _ _ => True
  | _ => False

theorem stableTerminal (p q : Nat) (c : C) (h : terminal c) : step p q c = c := by
  cases c <;> simp_all [terminal, step]

theorem noEarlyExit (p q N n : Nat) (c : C) (hn : n ≤ N)
    (h : ¬terminal (iter (step p q) N c)) :
    ¬terminal (iter (step p q) n c) := by
  intro early
  apply h
  rw [show N=n+(N-n) by omega, iter_append, stays _ _ (stableTerminal p q _ early)]
  exact early

theorem hitFirst (p q x k : Nat) (hq : 0 < q) (hex : x*p=k*q) :
    let N := (x*(p+1)+2)+(k*(q+1)+0+1)
    (∀ n ≤ N, ¬terminal (iter (step p q) n (start x))) ∧
    iter (step p q) (N+1) (start x) = .hit k 0 := by
  dsimp only
  refine ⟨fun n hn => noEarlyExit p q _ n _ hn ?_, hit p q x k hq hex⟩
  rw [beforeHit p q x k hq hex]
  simp [terminal]

theorem missFirst (p q x k r : Nat) (hp : 0 < p) (hr : 0 < r) (hrq : r < q) (hex : x*p=k*q+r) :
    let N := (x*(p+1)+2)+(k*(q+1)+r+1)+1+r+(k*(q+1)+2)+(x*(p+1)+1)
    (∀ n ≤ N, ¬terminal (iter (step p q) n (start x))) ∧
    iter (step p q) (N+1) (start x) = .miss x 0 := by
  dsimp only
  constructor
  · intro n hn
    apply noEarlyExit p q _ n _ hn
    rw [beforeMiss p q x k r hp hr hrq hex]
    simp [terminal]
  · simpa [Nat.add_assoc] using miss p q x k r hp hr hrq hex

example : iter (step 2 3) 18 (start 6) ≠ .hit 4 0 := by decide
example : iter (step 2 3) 38 (start 6) = .hit 4 0 := rfl
example : ∃ n, iter (step 2 3) n (start 4) = .miss 4 0 :=
  ⟨_, (missFirst 2 3 4 2 2 (by decide) (by decide) (by decide) (by decide)).2⟩


/-- Observer-level arithmetic classifies the outcome, with no influence on step. -/
theorem allInputs (p q x : Nat) (hp : 0 < p) (hq : 0 < q) :
    ∃ ticks, 0 < ticks ∧
      (∀ n < ticks, ¬terminal (iter (step p q) n (start x))) ∧
      iter (step p q) ticks (start x) =
        if (x*p) % q = 0 then .hit ((x*p)/q) 0 else .miss x 0 := by
  let k := (x*p)/q
  let r := (x*p)%q
  have hex : x*p=k*q+r := by
    dsimp [k, r]
    simpa [Nat.add_comm, Nat.mul_comm] using (Nat.mod_add_div (x*p) q).symm
  have hrq : r < q := Nat.mod_lt _ hq
  by_cases h : r = 0
  · have h1 := hitFirst p q x k hq (by simpa [h] using hex)
    refine ⟨(x*(p+1)+2)+(k*(q+1)+0+1)+1, by omega, fun n hn => h1.1 n (by omega), ?_⟩
    change iter (step p q) _ (start x) = if r=0 then .hit k 0 else .miss x 0
    simpa [h] using h1.2
  · have h1 := missFirst p q x k r hp (by omega) hrq hex
    refine ⟨(x*(p+1)+2)+(k*(q+1)+r+1)+1+r+(k*(q+1)+2)+(x*(p+1)+1)+1, by omega, fun n hn => h1.1 n (by omega), ?_⟩
    change iter (step p q) _ (start x) = if r=0 then .hit k 0 else .miss x 0
    simpa [h] using h1.2

#print axioms allInputs
#print axioms hitFirst
#print axioms missFirst

#print axioms hit
#print axioms miss
end UMC.FractionProgram

namespace UMC.FractionProgram

def mValid (p : Nat) : UMC.FractionTransfer.PC → Prop
  | .bump n => n < p
  | _ => True

def dValid (q : Nat) : UMC.FractionTrial.PC → Prop
  | .scan r | .done r => r < q
  | .carry => True

def valid (p q : Nat) : C → Prop
  | .mul c => mValid p c.pc
  | .trial c => dValid q c.pc
  | .restore c => mValid q c.pc
  | .rollback c => dValid p c.pc
  | _ => True

theorem bumpWellFormed (p n : Nat) (h : n ≤ p) :
    mValid p (UMC.FractionTransfer.bumpPC n) := by
  cases n <;> simp_all [UMC.FractionTransfer.bumpPC, mValid]
  omega

theorem mValidStep (p : Nat) (c : M) (h : mValid p c.pc) :
    mValid p (UMC.FractionTransfer.step p c).pc := by
  cases c with
  | mk pc a b =>
    cases pc with
    | eat =>
      by_cases hz : a = 0
      · simp [UMC.FractionTransfer.step, UMC.FractionTransfer.code, hz, mValid]
      · simpa [UMC.FractionTransfer.step, UMC.FractionTransfer.code, hz] using bumpWellFormed p p (by omega)
    | bump n =>
      simpa [UMC.FractionTransfer.step, UMC.FractionTransfer.code] using
        bumpWellFormed p n (Nat.le_of_lt h)
    | done => trivial

theorem dValidStep (q : Nat) (hq : 0 < q) (c : D) (h : dValid q c.pc) :
    dValid q (UMC.FractionTrial.step q c).pc := by
  cases c with
  | mk pc a b =>
    cases pc with
    | scan r =>
      by_cases hz : b = 0
      · simpa [UMC.FractionTrial.step, UMC.FractionTrial.code, hz, dValid] using h
      · by_cases ht : r+1 = q
        · simp [UMC.FractionTrial.step, UMC.FractionTrial.code, hz, ht, dValid]
        · have hr : r+1 < q := by change r < q at h; omega
          simpa [UMC.FractionTrial.step, UMC.FractionTrial.code, hz, ht, dValid] using hr
    | carry => simpa [UMC.FractionTrial.step, UMC.FractionTrial.code, dValid] using hq
    | done => exact h

/-- Unbounded natural address types are a notation for a finite set of reachable PC labels;
    the bounds specialize to p,q before the two-counter program runs. -/
theorem validStep (p q : Nat) (hp : 0 < p) (hq : 0 < q) (c : C) (h : valid p q c) :
    valid p q (step p q c) := by
  cases c with
  | mul c =>
    cases c with
    | mk pc a b =>
      cases pc with
      | eat => exact mValidStep p _ h
      | bump n => exact mValidStep p _ h
      | done => exact hq
  | trial c =>
    cases c with
    | mk pc a b =>
      cases pc with
      | scan r => exact dValidStep q hq _ h
      | carry => exact dValidStep q hq ⟨.carry,a,b⟩ trivial
      | done r =>
        cases r with
        | zero => trivial
        | succ j => exact bumpWellFormed q (j+1) (Nat.le_of_lt h)
  | restore c =>
    cases c with
    | mk pc a b =>
      cases pc with
      | eat => exact mValidStep q _ h
      | bump n => exact mValidStep q _ h
      | done => exact hp
  | rollback c =>
    cases c with
    | mk pc a b =>
      cases pc with
      | scan r => exact dValidStep p hp _ h
      | carry => exact dValidStep p hp ⟨.carry,a,b⟩ trivial
      | done r => cases r <;> trivial
  | hit | miss | fault => trivial

theorem validIter (p q : Nat) (hp : 0 < p) (hq : 0 < q) (n : Nat) (c : C) (h : valid p q c) :
    valid p q (iter (step p q) n c) := by
  induction n generalizing c with
  | zero => exact h
  | succ n ih => exact ih (step p q c) (validStep p q hp hq c h)

theorem finiteControl (p q x : Nat) (hp : 0 < p) (hq : 0 < q) (n : Nat) :
    valid p q (iter (step p q) n (start x)) :=
  validIter p q hp hq n (start x) trivial

#print axioms finiteControl
end UMC.FractionProgram