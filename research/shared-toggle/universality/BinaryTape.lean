import Binary

/-!
# The ordinary two-way binary tape

Here the source head has an integer coordinate. An instruction overwrites
exactly that square and moves the head left or right by one. This module
justifies the representation by two natural numbers used in Binary.lean.
It also fixes our observation convention: the final tape is read relative
to its final head, so changing the origin preserves the output.
-/
namespace Cocke.Ordinary

variable {n : Nat}

structure Config (n : Nat) where
  state : Fin n
  head : Int
  tape : Int → Bool

/-- A finite radius around the initial head covers all nonblank symbols. -/
def Bounded (t : Config n) (r : Nat) : Prop :=
  ∀ j : Int, j < t.head - (r : Int) ∨ t.head + (r : Int) < j → t.tape j = false

def step (t : Config n) (a : Action n) : Config n where
  state := a.next
  head := t.head + (if a.left then -1 else 1)
  tape := fun j => if j = t.head then a.write else t.tape j

inductive Run (M : Machine n) : Nat → Config n → Config n → Prop where
  | nil (t) : Run M 0 t t
  | more {t u : Config n} {a : Action n} {k : Nat}
      (h : M t.state (t.tape t.head) = some a) (rest : Run M k (step t a) u) :
      Run M (k+1) t u

/-- Unpack the bit at a given depth in a stack, taking blank to be zero. -/
def bit (v : Nat) : Nat → Bool
  | 0 => v % 2 == 1
  | i+1 => bit (v/2) i

private theorem push_zero (v : Nat) (b : Bool) : bit (2*v + b.toNat) 0 = b := by
  rw [bit,Nat.mul_add_mod]
  cases b <;> rfl

private theorem push_succ (v i : Nat) (b : Bool) :
    bit (2*v + b.toNat) (i+1) = bit v i := by
  rw [bit, Nat.mul_add_div (by decide : 0 < 2)]
  cases b <;> rfl

/-- Encoding examines exactly r symbols on each side, even for an
    identically blank side. It never consults the transition table. -/
def pack (f : Nat → Bool) : Nat → Nat
  | 0 => 0
  | r+1 => 2 * pack (fun i => f (i+1)) r + (f 0).toNat

private theorem bit_zero (i : Nat) : bit 0 i = false := by
  induction i with
  | zero => rfl
  | succ i ih => exact ih

theorem bit_pack (r : Nat) (f : Nat → Bool) (h : ∀ j, r ≤ j → f j = false) (i : Nat) :
    bit (pack f r) i = f i := by
  induction r generalizing i f with
  | zero => rw [pack, bit_zero, h i (Nat.zero_le i)]
  | succ r ih =>
    rw [pack]
    cases i with
    | zero => exact push_zero _ _
    | succ i =>
      rw [push_succ]
      exact ih _ (fun j hj => h (j+1) (Nat.succ_le_succ hj)) i

private theorem restore (v : Nat) : 2 * (v/2) + (bit v 0).toNat = v := by
  have e := Nat.div_add_mod v 2
  rcases Nat.mod_two_eq_zero_or_one v with h | h <;>
    rw [bit,h] <;> rw [h] at e <;> exact e

/-- Every natural has an all-blank tail. The coarse bound v suffices. -/
theorem bit_blank (v i : Nat) (h : v ≤ i) : bit v i = false := by
  induction i generalizing v with
  | zero => rw [Nat.eq_zero_of_le_zero h]; rfl
  | succ i ih =>
    cases v with
    | zero => exact bit_zero _
    | succ v =>
      rw [bit]
      exact ih _ (Nat.le_of_lt_succ (Nat.lt_of_lt_of_le
        (Nat.div_lt_self (Nat.succ_pos _) (by decide : 1 < 2)) h))

private theorem pack_bits (r v : Nat) (h : v ≤ r) : pack (bit v) r = v := by
  induction r generalizing v with
  | zero => rw [Nat.eq_zero_of_le_zero h]; rfl
  | succ r ih =>
    have hv : v/2 ≤ r := by
      cases v with
      | zero => exact Nat.zero_le _
      | succ _ => exact Nat.le_of_lt_succ (Nat.lt_of_lt_of_le
          (Nat.div_lt_self (Nat.succ_pos _) (by decide : 1 < 2)) h)
    rw [pack]
    change 2 * pack (bit (v/2)) r + (bit v 0).toNat = v
    rw [ih _ hv, restore]

private theorem bit_injective {v w : Nat} (h : ∀ i, bit v i = bit w i) : v = w := by
  have e : bit v = bit w := funext h
  have eq := congrArg (fun f => pack f (max v w)) e
  exact (pack_bits _ _ (Nat.le_max_left v w)).symm.trans
    (eq.trans (pack_bits _ _ (Nat.le_max_right v w)))

def encode (t : Config n) (r : Nat) : Cocke.Config n where
  state := t.state
  read := t.tape t.head
  left := pack (fun i => t.tape (t.head + Int.negSucc i)) r
  right := pack (fun i => t.tape (t.head + Int.ofNat (i+1))) r

def view (c : Cocke.Config n) : Int → Bool
  | .ofNat 0 => c.read
  | .ofNat (i+1) => bit c.right i
  | .negSucc i => bit c.left i

/-- The origin is the current head. Both infinite blank tails are included. -/
def Matches (t : Config n) (c : Cocke.Config n) : Prop :=
  t.state = c.state ∧ ∀ j : Int, t.tape (t.head+j) = view c j

variable {t u : Config n} {c d : Cocke.Config n} {r k : Nat} {M : Machine n}

theorem matches_encode (h : Bounded t r) : Matches t (encode t r) := by
  refine ⟨rfl,?_⟩
  intro j
  cases j with
  | ofNat i =>
    cases i with
    | zero => change t.tape (t.head+0) = t.tape t.head; rw [Int.add_zero]
    | succ i =>
      simp only [view,encode]
      symm; apply bit_pack; intro j hj; apply h; right; simp only [Int.ofNat_eq_natCast]; omega
  | negSucc i =>
    simp only [view,encode]
    symm; apply bit_pack; intro j hj; apply h; left; omega

theorem Matches.read (p : Matches t c) : t.tape t.head = c.read := by
  have h := p.2 0
  rw [Int.add_zero] at h
  exact h

theorem Matches.unique (p : Matches t c) (q : Matches t d) : c = d := by
  have s := p.1.symm.trans q.1
  have b := p.read.symm.trans q.read
  have l : c.left = d.left := bit_injective fun i =>
    (p.2 (.negSucc i)).symm.trans (q.2 (.negSucc i))
  have r : c.right = d.right := bit_injective fun i =>
    (p.2 (.ofNat (i+1))).symm.trans (q.2 (.ofNat (i+1)))
  cases c; cases d
  simp_all only


/-- Moving left shifts the coordinate system by one. The old head square
    is now the nearest square on the right, and holds the written symbol. -/
private theorem view_left (c : Cocke.Config n) (a : Action n) (h : a.left = true)
    (j : Int) : view (move c a) j =
      if j-1 = 0 then a.write else view c (j-1) := by
  simp only [move,h,if_true]
  cases j with
  | ofNat i =>
    cases i with
    | zero => rfl
    | succ i =>
      cases i with
      | zero => exact push_zero _ _
      | succ i =>
        rw [if_neg (by simp only [Int.ofNat_eq_natCast]; omega),
          show Int.ofNat (i+2) - 1 = Int.ofNat (i+1) by simp only [Int.ofNat_eq_natCast]; omega]
        exact push_succ _ _ _
  | negSucc i =>
    rw [if_neg (by omega), Int.negSucc_sub_one]
    rfl

private theorem view_right (c : Cocke.Config n) (a : Action n) (h : a.left = false)
    (j : Int) : view (move c a) j =
      if j+1 = 0 then a.write else view c (j+1) := by
  simp only [move,h,Bool.false_eq_true,if_false]
  cases j with
  | ofNat i =>
    cases i with
    | zero => rfl
    | succ i =>
      rw [if_neg (by simp only [Int.ofNat_eq_natCast]; omega),
          show Int.ofNat (i+1) + 1 = Int.ofNat (i+2) by simp only [Int.ofNat_eq_natCast]; omega]
      rfl
  | negSucc i =>
    cases i with
    | zero => exact push_zero _ _
    | succ i =>
      rw [if_neg (by omega),show Int.negSucc (i+1) + 1 = Int.negSucc i by omega]
      exact push_succ _ _ _

theorem Matches.step (p : Matches t c) (a : Action n) :
    Matches (Ordinary.step t a) (move c a) := by
  constructor
  · cases h : a.left <;> simp [Ordinary.step,move,h]
  · intro j
    cases h : a.left with
    | true =>
      rw [view_left c a h]
      simp only [Ordinary.step,h,if_true]
      rw [show t.head + -1 + j = t.head + (j-1) by omega, p.2]
      split <;> split <;> first | rfl | omega
    | false =>
      rw [view_right c a h]
      simp only [Ordinary.step,h,Bool.false_eq_true,if_false]
      rw [show t.head + 1 + j = t.head + (j+1) by omega, p.2]
      split <;> split <;> first | rfl | omega

/-- Any conventional run induces a run of exactly the same number of
    operations on the two naturals. -/
theorem Run.to_trace (run : Run M k t u) (p : Matches t c) :
    ∃ d, Trace M k c d ∧ Matches u d := by
  induction run generalizing c with
  | nil => exact ⟨_,.nil _,p⟩
  | @more t u a k inst _ ih =>
    obtain ⟨d,h,q⟩ := ih (p.step a)
    rw [p.1,p.read] at inst
    exact ⟨d,.more inst h,q⟩

/-- Conversely, no operation in the numerical implementation can take
    a branch absent from the given machine's table. -/
theorem trace_to_run (run : Trace M k c d) (p : Matches t c) :
    ∃ u, Run M k t u ∧ Matches u d := by
  induction run generalizing t with
  | nil => exact ⟨_,.nil _,p⟩
  | @more c f a k inst _ ih =>
    obtain ⟨u,h,q⟩ := ih (p.step a)
    rw [← p.1,← p.read] at inst
    exact ⟨u,.more inst h,q⟩

theorem trace_iff (h : Bounded t r) (M : Machine n) (k : Nat) (out : Cocke.Config n) :
    (∃ u, Run M k t u ∧ Matches u out) ↔ Trace M k (encode t r) out := by
  constructor
  · rintro ⟨u,run,q⟩
    obtain ⟨d,p,hp⟩ := run.to_trace (matches_encode h)
    rw [← hp.unique q]
    exact p
  · intro p
    exact trace_to_run p (matches_encode h)

/-- Exact halting and output correspondence for every input whose support
    lies in the supplied finite window. No later window bound is used. -/
theorem halt_iff (h : Bounded t r) (M : Machine n) (out : Cocke.Config n) :
    (∃ k u, Run M k t u ∧ M u.state (u.tape u.head) = none ∧ Matches u out) ↔
    (∃ k, Trace M k (encode t r) out ∧ M out.state out.read = none) := by
  constructor
  · rintro ⟨k,u,hk,stop,q⟩
    rw [q.1,q.read] at stop
    exact ⟨k,(trace_iff h M k out).mp ⟨u,hk,q⟩,stop⟩
  · rintro ⟨k,hk,stop⟩
    obtain ⟨u,p,q⟩ := (trace_iff h M k out).mpr hk
    rw [← q.1,← q.read] at stop
    exact ⟨k,u,p,stop,q⟩

/-- An oversized input window gives exactly the same numerical inscription. -/
theorem encode_unique {s : Nat} (h : Bounded t r) (g : Bounded t s) :
    encode t r = encode t s :=
  (matches_encode h).unique (matches_encode g)

#print axioms matches_encode
#print axioms Matches.step
#print axioms trace_iff
#print axioms halt_iff
#print axioms encode_unique
end Cocke.Ordinary
