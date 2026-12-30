import Binary
import Drain
import Decode

/-!
# A binary instruction as a finite nonempty trace of a 2-tag system

The alignment argument is that of Cocke and Minsky (1964), §§3–4.
We use the same parity pass in both directions. For a left move the
two blocks rotate once before it and once after it. Neither rotation
changes the number denoted by a block.
-/
namespace Cocke
open Letter (tag)
variable {n : Nat} {M : Machine n} {i : Key n} {a : Action n}

/-- Positive progress is needed even if the Turing machine repeats a configuration. -/
def Advances {α : Type} (P : Tag α) (u v : List α) : Prop :=
  ∃ k, Steps P (k+1) u v

theorem Advances.thenRuns {α : Type} {P : Tag α} {u v w : List α}
    (h : Advances P u v) (g : Runs P v w) : Advances P u w := by
  obtain ⟨k,p⟩ := h
  obtain ⟨m,q⟩ := g
  exact ⟨k+m, by rw [show k+m+1 = k+1+m by omega]; exact p.trans q⟩

/-- Drain the initial pair and the given number of identical unit pairs. -/
theorem start_block (M : Machine n) (i : Key n) (m : Nat) (tail : List (Letter n)) :
    Advances (compiler M) (block (tag i .A) (tag i .a) m ++ tail)
      (tail ++ (compiler M).rule (tag i .A) ++ copies ((compiler M).rule (tag i .a)) m) := by
  obtain ⟨k,h⟩ := drain (tag_live M i .a) .pad m (tail ++ (compiler M).rule (tag i .A))
  refine ⟨k, .more (tag_live M i .A) ?_⟩
  rw [← List.append_assoc (pairs _ _ _) tail] at h
  exact h

def tall (i : Key n) (m : Nat) := block (tag i .C) (tag i .c) m

def short (i : Key n) (m : Nat) := tag i .S :: List.replicate m (tag i .s)

def dBlock (i : Key n) (m : Nat) :=
  tag i (.D true) :: tag i (.D false) :: pairs (tag i (.d true)) (tag i (.d false)) m

def tBlock (i : Key n) (m : Nat) :=
  tag i (.T true) :: tag i (.T false) :: pairs (tag i (.t true)) (tag i (.t false)) m

def first (a : Action n) (b : Bool) (m : Nat) := block (firstOut a b) (firstUnit a b) m
def second (a : Action n) (b : Bool) (m : Nat) := block (secondOut a b) (secondUnit a b) m

theorem prepare_branch (h : M i.q i.bit = some a) (m r : Nat) :
    Runs (compiler M) (tall i m ++ short i r) (short i r ++ dBlock i m) := by
  simpa [tall,block,dBlock,normal_rule h,normal] using
    drain_head (tag_live M i .C) (tag_live M i .c) .pad .pad m (short i r)

/-- When the popped side is odd, S and its units occupy an even number of
    positions. D1 and T1 each occur as the first symbol in a deletion. -/
theorem odd_pass (h : M i.q i.bit = some a) (m r : Nat) :
    Runs (compiler M) (short i (2*r+1) ++ dBlock i m)
      (first a true m ++ second a true r) := by
  have p : Runs (compiler M) (short i (2*r+1) ++ dBlock i m) (dBlock i m ++ tBlock i r) := by
    simpa [short, List.replicate_succ, replicate_even, tBlock, normal_rule h, normal] using
      drain_head (tag_live M i .S) (tag_live M i .s) (tag i .s) (tag i .s) r (dBlock i m)
  have q : Runs (compiler M) (dBlock i m ++ tBlock i r) (tBlock i r ++ first a true m) := by
    simpa [dBlock,first,block,normal_rule h,normal] using
      drain_head (tag_live M i (.D true)) (tag_live M i (.d true))
        (tag i (.D false)) (tag i (.d false)) m (tBlock i r)
  have s : Runs (compiler M) (tBlock i r ++ first a true m) (first a true m ++ second a true r) := by
    simpa [tBlock,second,block,normal_rule h,normal] using
      drain_head (tag_live M i (.T true)) (tag_live M i (.t true))
        (tag i (.T false)) (tag i (.t false)) r (first a true m)
  exact p.trans (q.trans s)

/-- In the even case the last s consumes D1. D0 supplies one extra
    separator, consumed by the last T pass to restore pair alignment.
    This argument includes the empty side (r = 0). -/
theorem even_pass (h : M i.q i.bit = some a) (m r : Nat) :
    Runs (compiler M) (short i (2*r) ++ dBlock i m)
      (first a false m ++ second a false r) := by
  let ds := pairs (tag i (.d true)) (tag i (.d false)) m
  let ts := pairs (tag i (.t true)) (tag i (.t false)) r
  have p : Runs (compiler M) (short i (2*r) ++ dBlock i m)
      (tag i (.D false) :: (ds ++ tBlock i r)) := by
    simpa [short,replicate_even,dBlock,tBlock,ds,normal_rule h,normal] using
      drain_shift (tag_live M i .S) (tag_live M i .s) (tag i .s) (tag i (.D true)) r
        (tag i (.D false) :: ds)
  have q : Runs (compiler M) (tag i (.D false) :: (ds ++ tBlock i r))
      (tag i (.T false) :: (ts ++ .pad :: first a false m)) := by
    simpa [tBlock,ts,first,block,normal_rule h,normal] using
      drain_shift (tag_live M i (.D false)) (tag_live M i (.d false))
        (tag i (.d true)) (tag i (.T true)) m (tag i (.T false) :: ts)
  have s : Runs (compiler M) (tag i (.T false) :: (ts ++ .pad :: first a false m))
      (first a false m ++ second a false r) := by
    simpa [ts,second,block,normal_rule h,normal] using
      drain_shift (tag_live M i (.T false)) (tag_live M i (.t false))
        (tag i (.t true)) .pad r (first a false m)
  exact p.trans (q.trans s)

theorem pop_pass (h : M i.q i.bit = some a) (m r : Nat) :
    Runs (compiler M) (tall i m ++ short i r)
      (first a (r%2 == 1) m ++ second a (r%2 == 1) (r/2)) := by
  refine (prepare_branch h m r).trans ?_
  have eq := Nat.mod_add_div r 2
  rcases Nat.mod_two_eq_zero_or_one r with hp | hp
  · rw [hp, Nat.zero_add] at eq
    have p := even_pass h m (r / 2)
    rw [eq] at p
    rw [hp]; exact p
  · rw [hp, Nat.add_comm] at eq
    have p := odd_pass h m (r / 2)
    rw [eq] at p
    rw [hp]; exact p

/-- Right move. Double the left count, add the written bit, and consume
    one stored pair per right digit to form the parity-sensitive block. -/
theorem right_start (h : M i.q i.bit = some a) (dir : a.left = false) (m r : Nat) :
    Advances (compiler M)
      (block (tag i .A) (tag i .a) m ++ block (tag i .B) (tag i .b) r)
      (tall i (2*m+a.write.toNat) ++ short i r) := by
  have p : Advances (compiler M)
      (block (tag i .A) (tag i .a) m ++ block (tag i .B) (tag i .b) r)
      (block (tag i .B) (tag i .b) r ++ tall i (2*m+a.write.toNat)) := by
    cases wr : a.write <;>
      simpa [normal_rule h,normal,dir,wr,pushHead,pushUnit,tall,block,pairs] using
        start_block M i m (block (tag i .B) (tag i .b) r)
  refine p.thenRuns ?_
  simpa [normal_rule h,normal,dir,block,short] using
    drain_head (tag_live M i .B) (tag_live M i .b) .pad .pad r (tall i (2*m+a.write.toNat))

/-- Left move. Rotate the left count intact, so the same parity procedure
    can now operate with the two roles reversed. -/
theorem left_start (h : M i.q i.bit = some a) (dir : a.left = true) (m r : Nat) :
    Advances (compiler M)
      (block (tag i .A) (tag i .a) m ++ block (tag i .B) (tag i .b) r)
      (tall i (2*r+a.write.toNat) ++ short i m) := by
  have p : Advances (compiler M)
      (block (tag i .A) (tag i .a) m ++ block (tag i .B) (tag i .b) r)
      (block (tag i .B) (tag i .b) r ++ block (tag i .X) (tag i .x) m) := by
    simpa [normal_rule h,normal,dir,block] using
      start_block M i m (block (tag i .B) (tag i .b) r)
  have q : Runs (compiler M)
      (block (tag i .B) (tag i .b) r ++ block (tag i .X) (tag i .x) m)
      (block (tag i .X) (tag i .x) m ++ tall i (2*r+a.write.toNat)) := by
    cases wr : a.write <;>
      simpa [normal_rule h,normal,dir,wr,pushHead,pushUnit,tall,block,pairs] using
        drain_head (tag_live M i .B) (tag_live M i .b) .pad .pad r
          (block (tag i .X) (tag i .x) m)
  refine (p.thenRuns q).thenRuns ?_
  simpa [normal_rule h,normal,block,short] using
    drain_head (tag_live M i .X) (tag_live M i .x) .pad .pad m (tall i (2*r+a.write.toNat))

/-- The rotation markers are independent of the new instruction. Even
    if the new control is halting, the rearrangement finishes first. -/
theorem left_finish (M : Machine n) (i : Key n) (m r : Nat) :
    Runs (compiler M)
      (block (tag i .Y) (tag i .y) r ++ block (tag i .A) (tag i .a) m)
      (block (tag i .A) (tag i .a) m ++ block (tag i .B) (tag i .b) r) := by
  have y : (compiler M).rule (tag i .y) = [tag i .b,.pad] := by
    cases h : M i.q i.bit <;> simp [compiler,production,h,normal,finish]
  have Y : (compiler M).rule (tag i .Y) = [tag i .B,.pad] := by
    cases h : M i.q i.bit <;> simp [compiler,production,h,normal,finish]
  simpa [Y,y,block] using
    drain_head (tag_live M i .Y) (tag_live M i .y) .pad .pad r (block (tag i .A) (tag i .a) m)

/-- A single ordinary binary Turing instruction has a positive, finite
    simulation by literal tag deletions. This includes both directions,
    both written bits, both read outcomes and both empty tape sides. -/
theorem macro_step {c : Config n} (h : M c.state c.read = some a) :
    ∃ k, Steps (compiler M) (k+1) (word c) (word (move c a)) := by
  have inst : M c.key.q c.key.bit = some a := h
  cases dir : a.left with
  | false =>
    have p := (right_start inst dir c.left c.right).thenRuns
      (pop_pass inst (2*c.left+a.write.toNat) c.right)
    change Advances (compiler M) (word c) (word (move c a))
    simpa [word,move,dir,first,firstOut,firstUnit,second,secondOut,secondUnit,
      Action.out,Config.key] using p
  | true =>
    have p := (left_start inst dir c.left c.right).thenRuns
      (pop_pass inst (2*c.right+a.write.toNat) c.left)
    have q := left_finish M ⟨a.next,c.left%2 == 1⟩ (c.left/2) (2*c.right+a.write.toNat)
    change Advances (compiler M) (word c) (word (move c a))
    rw [show word (move c a) =
        block (tag ⟨a.next,c.left%2 == 1⟩ .A) (tag ⟨a.next,c.left%2 == 1⟩ .a) (c.left/2) ++
        block (tag ⟨a.next,c.left%2 == 1⟩ .B) (tag ⟨a.next,c.left%2 == 1⟩ .b) (2*c.right+a.write.toNat)
        by simp [word,move,dir,Config.key]]
    refine Advances.thenRuns ?_ q
    simpa [word,dir,first,firstOut,firstUnit,second,secondOut,secondUnit,Action.out] using p

/-- An arbitrarily long source trace can be replayed. Its tag length
    dominates the number of source instructions, even for repeated words. -/
theorem macro_trace {c f : Config n} {k : Nat} (h : Trace M k c f) :
    ∃ m, k ≤ m ∧ Steps (compiler M) m (word c) (word f) := by
  induction h with
  | nil => exact ⟨0,Nat.le_refl _,.nil _⟩
  | more inst _ ih =>
    obtain ⟨m,le,p⟩ := ih
    obtain ⟨r,q⟩ := macro_step inst
    exact ⟨r+1+m, by omega,q.trans p⟩

#print axioms macro_step
#print axioms macro_trace
end Cocke
