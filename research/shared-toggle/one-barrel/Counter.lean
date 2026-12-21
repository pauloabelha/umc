import OneBarrelNetwork
import Balance

/-!
# A counter with a separate exit for overflow

Each binary digit uses two rooms, P and M, storing equal bits. The plus
track enters T of M, whose through exit leads to S of P. The minus track
enters T of P, whose through exit leads to S of M. Both copies have then
turned. The last room visited identifies the operation, so the wire at
its sense outlet can carry to the next digit or end the call.

At run time the site and its outlet uniquely specify the next wire.
The arithmetic below is a property of the resulting path.
Digits are listed from least significant to most significant.
-/

open FixedNeighbor FixedNeighbor.SignedReplay
namespace MarbleRelay.OneBarrel.Counter

inductive Sign where
  | plus | minus
  deriving DecidableEq

def Sign.other : Sign → Sign
  | .plus => .minus
  | .minus => .plus

/-- Propagate a carry at one, a borrow at zero. -/
def Sign.propagate : Sign → Bool
  | .plus => true
  | .minus => false

/-- The row number counts more significant digits. The sign distinguishes
    the two rooms, and each of the four terminal tracks is distinct. -/
abbrev Site := Nat × Sign
abbrev Exit := Sign × Bool
abbrev Memory := Store Site

def entry : Nat → Sign → Pos Site Exit
  | 0, d => .terminal (d, true)
  | i+1, d => .inlet (i, d.other) 1

/-- Each room occupies one site. Ports 0 and 1 are S and T. The through
    outlet is 2, while 0 and 1 are the two sense outlets. -/
def wires : Wire Site Exit := fun (i,d) _ arm =>
  if arm = 2 then .inlet (i,d.other) 0
  else if arm = d.propagate.toNat then entry i d
  else .terminal (d,false)

def writePair (s : Memory) (i : Nat) (b : Bool) : Memory :=
  fun p => if p.1 = i then .leaf b else s p

/-- The unused rows of the ambient store are retained verbatim. -/
def load : List Bool → Memory → Memory
  | [], s => s
  | b :: bs, s => load bs (writePair s bs.length b)

private theorem outside (bs : List Bool) (s : Memory) (p : Site) (h : bs.length ≤ p.1) :
    load bs s p = s p := by
  induction bs generalizing s with
  | nil => rfl
  | cons b bs ih =>
    rw [load, ih _ (by simp at h; omega), writePair, if_neg (by simp at h; omega)]

private theorem agree (bs : List Bool) (s t : Memory) (p : Site) (h : s p = t p) :
    load bs s p = load bs t p := by
  induction bs generalizing s t with
  | nil => exact h
  | cons b bs ih =>
    rw [load, load]
    apply ih
    simp [writePair, h]

private theorem head (b : Bool) (bs : List Bool) (s : Memory) (e : Sign) :
    load (b :: bs) s (bs.length, e) = .leaf b := by
  rw [load, outside _ _ _ (Nat.le_refl _)]
  simp [writePair]

/-- Two consecutive room calls flip both copies. The blind exit of the
    first room is wired directly to the sense inlet of its partner. -/
theorem digit (d : Sign) (b : Bool) (bs : List Bool) (s : Memory) :
    Steps wires 2 (entry (bs.length + 1) d) (load (b :: bs) s)
      (if b = d.propagate then entry bs.length d else .terminal (d,false))
      (load ((!b) :: bs) s) := by
  have flip :
      replace (replace (load (b :: bs) s) (bs.length,d.other) (.leaf (!b)))
        (bs.length,d) (.leaf (!b)) = load ((!b) :: bs) s := by
    funext ⟨i,e⟩
    by_cases hi : i = bs.length
    · subst i
      rw [head (!b) bs s e]
      cases d <;> cases e <;> simp [replace, Sign.other]
    · simp only [replace, Prod.mk.injEq, hi, false_and, if_false, load]
      apply agree
      simp [writePair, hi]
  refine .more (p₁ := .inlet (bs.length,d) 0)
    (s₁ := replace (load (b :: bs) s) (bs.length,d.other) (.leaf (!b))) ?_
    (.more ?_ (.nil _ _))
  · rw [entry, step, head]
    cases d <;> rfl
  · rw [step, replace_other _ _ _ _ (by cases d <;> simp [Sign.other]), head,
        show changed 0 (.leaf b) = .leaf (!b) from rfl, flip]
    cases d <;> cases b <;> rfl

def value : List Bool → Nat
  | [] => 0
  | b :: bs => b.toNat + 2 * value bs

theorem range (bs : List Bool) : value bs < 2 ^ bs.length := by
  induction bs with
  | nil => decide
  | cons b bs ih =>
    cases b <;> simp [value, Nat.pow_succ] <;> omega

/-- The exit supplies the missing high digit. The two equations also
    determine the low digits as addition or subtraction modulo 2^width. -/
def Correct (d : Sign) (xs ys : List Bool) (wrap : Bool) : Prop :=
  let high := if wrap then 2 ^ xs.length else 0
  match d with
  | .plus => value xs + 1 = value ys + high
  | .minus => value ys + 1 = value xs + high

private theorem carry (d : Sign) {xs ys : List Bool} {w : Bool} (h : Correct d xs ys w) :
    Correct d (d.propagate :: xs) ((!d.propagate) :: ys) w := by
  cases d <;> cases w <;>
    simp [Correct, Sign.propagate, value, Nat.pow_succ] at h ⊢ <;> omega

private theorem stop (d : Sign) (b : Bool) (xs : List Bool) (h : b ≠ d.propagate) :
    Correct d (b :: xs) ((!b) :: xs) false := by
  cases d <;> cases b <;> simp [Correct, Sign.propagate, value] at h ⊢ <;> omega

/-- Follow the actual wires. Width zero is the wrap track. Otherwise
    the path visits k digits, with exactly two calls at each digit. -/
theorem ripple (d : Sign) (xs : List Bool) (s : Memory) :
    ∃ k ys w, (xs ≠ [] → 0 < k) ∧ k ≤ xs.length ∧ ys.length = xs.length ∧
      Steps wires (2 * k) (entry xs.length d) (load xs s) (.terminal (d,w)) (load ys s) ∧
      Correct d xs ys w := by
  induction xs generalizing s with
  | nil =>
    exact ⟨0, [], true, fun h => (h rfl).elim, Nat.le_refl _, rfl, .nil _ _, by cases d <;> rfl⟩
  | cons b xs ih =>
    have first := digit d b xs s
    by_cases h : b = d.propagate
    · subst b
      rw [if_pos rfl] at first
      obtain ⟨k, ys, w, _, bound, len, tail, result⟩ := ih (writePair s xs.length (!d.propagate))
      refine ⟨k+1, (!d.propagate) :: ys, w, fun _ => Nat.succ_pos _, Nat.succ_le_succ bound,
        by simp [len], ?_, carry d result⟩
      have expand : load ((!d.propagate) :: ys) s =
          load ys (writePair s ys.length (!d.propagate)) := rfl
      rw [expand, len, show 2 * (k+1) = 2 + 2*k by omega]
      exact first.append tail
    · rw [if_neg h] at first
      exact ⟨1, (!b) :: xs, false, fun _ => by decide, Nat.succ_pos _, rfl, first, stop d b xs h⟩

/-- Taking `ok := pair_works` runs the one-barrel counter. The number of
    calls, final digits and exit are fixed before the schedule is chosen.
    Both copies in each row agree again. Since the initial return stages
    are arbitrary, the next call need not wait for the helpers. -/
theorem count {D : Type} {v : Device D} (ok : Works v)
    (d : Sign) (xs : List Bool) (ne : xs ≠ []) (s : Memory) :
    ∃ k ys w, 0 < k ∧ k ≤ xs.length ∧ ys.length = xs.length ∧ Correct d xs ys w ∧
      ∀ (order : Nat → Delay Site D) (stages : Site → Nat → ReturnStage), ∃ z,
        run v wires order (2 * k) ⟨entry xs.length d, load xs s, stages⟩ = some z ∧
        z.pos = .terminal (d,w) ∧ z.bits = load ys s := by
  obtain ⟨k, ys, w, pos, bound, len, path, result⟩ := ripple d xs s
  refine ⟨k, ys, w, pos ne, bound, len, result, ?_⟩
  intro order stages
  exact lift ok order ⟨entry xs.length d, load xs s, stages⟩ path

/-! ## Why one-spout parts cannot report overflow

A weaker interface already suffices for the obstruction. Observe just the
number of positive wraps from a counter starting at zero. Neither the final
digits nor the other exit counts need be visible. -/

/-- The reference count of positive wraps on the interval [0,top]. -/
def wraps (top : Nat) : Nat → List Sign → Nat
  | _, [] => 0
  | x, .plus :: ds =>
    if x = top then 1 + wraps top 0 ds else wraps top (x+1) ds
  | x, .minus :: ds => wraps top (if x = 0 then top else x-1) ds

private def pairs (d : Sign) : Nat → List Sign
  | 0 => []
  | n+1 => d :: d.other :: pairs d n

private theorem equal_inputs (d e : Sign) (n : Nat) : (pairs d n).count e = n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    cases d <;> cases e <;> simp [pairs, Sign.other, ih]

private theorem unequal_outputs {top : Nat} (h : 0 < top) (n : Nat) :
    wraps top 0 (pairs .minus n) = n ∧ wraps top 0 (pairs .plus n) = 0 := by
  induction n with
  | zero => exact ⟨rfl,rfl⟩
  | succ n ih =>
    simp [pairs, Sign.other, wraps, Nat.ne_of_lt h,
      ih.1, ih.2, Nat.add_comm]

open SingleSpout
variable {V E : Type} [DecidableEq V] [DecidableEq E]

/-- A necessary condition. Every input word must admit a conserved trial
    with the indicated overflow count and a common finite inventory bound. -/
def Reports (r : SingleSpout.Room V E) (seed : V → Nat) (p m : V) (out : E)
    (top bound : Nat) : Prop :=
  ∀ ds : List Sign,
    let supply := fun v => seed v + (if v = p then ds.count .plus else 0) +
      (if v = m then ds.count .minus else 0)
    ∃ t, Balanced r supply t ∧ arrived r t (.inr out) = wraps top 0 ds ∧
      total r.sites t.held ≤ bound

/-- For any nontrivial range, reversing every pair of operations can
    change the overflow count by more than the entire retained stock. -/
theorem no_counter (r : SingleSpout.Room V E) (seed : V → Nat) (p m : V) (out : E)
    (top bound : Nat) (h : 0 < top) : ¬ Reports r seed p m out top bound := by
  intro report
  apply no_shared r seed p m out bound
  intro n
  obtain ⟨a,ha,ca,_⟩ := report (pairs .minus n)
  obtain ⟨b,hb,cb,held⟩ := report (pairs .plus n)
  simp only [equal_inputs] at ha hb
  obtain ⟨minus,plus⟩ := unequal_outputs h n
  exact ⟨a,b,ha,hb,ca.trans minus,cb.trans plus,held⟩

#print axioms digit
#print axioms ripple
#print axioms count
#print axioms range
#print axioms no_counter
end MarbleRelay.OneBarrel.Counter
