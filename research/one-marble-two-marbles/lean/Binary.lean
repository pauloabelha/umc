import Std

/-!
A single cyclic dispatcher made of binary alternating forks. A path is a
list of decisions from the root. The least significant bit of a counter
selects the root arm. Thus the sequence of paths is the bit reversal of
the usual left-to-right leaf numbering.

The serial expansion theorem processes one pending token at a time.
Leaves p through 2^k-1 route back to the root without producing any
output. All other leaves emit the specified batch. The theorem proves
existence of a finite complete local execution, not a general network
substitution law. A batch may be any value, in particular a list of
destination labels. Realisation of a fixed batch by copiers is separate.
-/
namespace Dispatch

inductive Tree where
  | leaf
  | fork (next : Bool) (left right : Tree)

/-- Full tree of height k after t complete root-to-leaf walks. -/
def tree : Nat → Nat → Tree
  | 0, _ => .leaf
  | k+1, t => .fork (t % 2 == 1) (tree k ((t+1)/2)) (tree k (t/2))

def walk : Tree → List Bool × Tree
  | .leaf => ([],.leaf)
  | .fork false l r => (false :: (walk l).1,.fork true (walk l).2 r)
  | .fork true l r => (true :: (walk r).1,.fork false l (walk r).2)

def digits : Nat → Nat → List Bool
  | 0, _ => []
  | k+1,t => (t % 2 == 1) :: digits k (t/2)

def index : List Bool → Nat
  | [] => 0
  | b::xs => b.toNat + 2*index xs

theorem bit_reverse (k t : Nat) :
    walk (tree k t) = (digits k t,tree k (t+1)) := by
  induction k generalizing t with
  | zero => rfl
  | succ k ih =>
    rw [tree,tree,digits]
    by_cases odd : t%2=1
    · have even : (t+1)%2 = 0 := by omega
      have eq : (t+1+1)/2=(t+1)/2 := by omega
      have eq2 : (t+1)/2=t/2+1 := by omega
      simp only [odd,even,eq,eq2,beq_self_eq_true,walk,ih]
      rfl
    · have even : t%2 = 0 := by omega
      have odd' : (t+1)%2=1 := by omega
      have eq : (t+1+1)/2=t/2+1 := by omega
      have eq2 : (t+1)/2=t/2 := by omega
      simp [even,odd',eq,eq2,walk,ih]

theorem digits_count (k t : Nat) : (digits k t).length = k := by
  induction k generalizing t with
  | zero => rfl
  | succ k ih => simp [digits,ih]

theorem numbers (k t : Nat) : index (digits k t) = t % 2^k := by
  induction k generalizing t with
  | zero => simp [digits,index,Nat.mod_one]
  | succ k ih =>
    have eq : (t%2 == 1).toNat = t%2 := by
      have h : t%2 = 0 ∨ t%2 = 1 := by omega
      rcases h with e|e <;> rw [e] <;> rfl
    rw [digits,index,eq,ih,Nat.pow_succ]
    have pos : 0 < 2^k := Nat.pow_pos (by decide)
    have low := Nat.mod_lt (t/2) pos
    have parts := Nat.mod_add_div (t/2) (2^k)
    have split : t = t%2 + 2*(t/2 % 2^k) + 2^k*2*(t/2 / 2^k) := by
      rw [Nat.mul_comm (2^k) 2,Nat.mul_assoc]
      omega
    conv => rhs; lhs; rw [split]
    rw [Nat.add_mul_mod_self_left,Nat.mod_eq_of_lt (show t%2 + 2*(t/2 % 2^k) < 2^k*2 from by omega)]

theorem reset (k : Nat) : tree k (2^k) = tree k 0 := by
  induction k with
  | zero => rfl
  | succ k ih =>
    rw [tree,tree,Nat.pow_succ,show (2^k*2+1)/2=2^k by omega,
      show 2^k*2/2=2^k by omega, show 2^k*2%2=0 by omega,ih]

variable {A : Type}

/-- A finite serial execution. One transition is one complete tree walk.
    An emitted batch leaves this component immediately. A feedback walk
    keeps the token pending. -/
inductive Runs (p : Nat) (out : Nat → A) : Nat → Tree → List A → Nat → Tree → Prop
  | stop (z) : Runs p out 0 z [] 0 z
  | emit {z z' final path n ys v}
      (h : walk z = (path,z')) (hit : index path < p)
      (tail : Runs p out n z' ys v final) :
      Runs p out (n+1) z (out (index path)::ys) (v+1) final
  | feedback {z z' final path n ys v}
      (h : walk z = (path,z')) (skip : p ≤ index path)
      (tail : Runs p out (n+1) z' ys v final) :
      Runs p out (n+1) z ys (v+1) final

def outputs (p : Nat) (out : Nat → A) (j : Nat) : Nat → List A
  | 0 => []
  | n+1 => out (j%p) :: outputs p out (j+1) n

theorem output_length (p : Nat) (out : Nat → A) (j n : Nat) :
    (outputs p out j n).length = n := by
  induction n generalizing j with
  | zero => rfl
  | succ n ih => simp [outputs,ih]

theorem output_index (p : Nat) (out : Nat → A) (j n r : Nat) (h : r < n) :
    (outputs p out j n)[r]'(by rw [output_length]; exact h) = out ((j+r)%p) := by
  induction n generalizing j r with
  | zero => omega
  | succ n ih =>
    cases r with
    | zero => rfl
    | succ r =>
      simp only [outputs,List.getElem_cons_succ]
      rw [ih (j+1) r (by omega),show j+1+r=j+(r+1) by omega]

theorem outputs_shift (p : Nat) (out : Nat → A) (j n : Nat) :
    outputs p out (p+j) n = outputs p out j n := by
  induction n generalizing j with
  | zero => rfl
  | succ n ih =>
    rw [outputs,outputs, Nat.add_assoc,ih,Nat.add_mod_left]

variable {k p : Nat} {out : Nat → A}

theorem skip_chain (pk : p ≤ 2^k) {n v : Nat} {ys : List A} {z : Tree}
    (run : Runs p out (n+1) (tree k 0) ys v z) :
    Runs p out (n+1) (tree k p) ys (v+(2^k-p)) z := by
  have aux (r : Nat) (h : p ≤ 2^k-r) (bound : r ≤ 2^k) :
      Runs p out (n+1) (tree k (2^k-r)) ys (v+r) z := by
    induction r with
    | zero => simpa [reset] using run
    | succ r ih =>
      have less : 2^k-(r+1) < 2^k := by omega
      refine Runs.feedback (bit_reverse _ _) ?_ ?_
      · rw [numbers,Nat.mod_eq_of_lt less]; exact h
      · rw [show 2^k-(r+1)+1=2^k-r by omega]
        exact ih (by omega) (by omega)
  have done := aux (2^k-p) (by omega) (by omega)
  rwa [Nat.sub_sub_self pk] at done

/-- Cost includes the p output-producing walks per period and the
    2^k-p feedback walks only when another request needs them. -/
def cost (k p j : Nat) : Nat → Nat
  | 0 => 0
  | n+1 => n+1 + ((j+n)/p)*(2^k-p)

theorem from_index (hp : 0 < p) (pk : p ≤ 2^k) (out : Nat → A)
    (j n : Nat) (hj : j ≤ p) :
    ∃ z, Runs p out n (tree k j) (outputs p out j n) (cost k p j n) z := by
  induction n generalizing j with
  | zero => exact ⟨_,Runs.stop _⟩
  | succ n ih =>
    have one (r : Nat) (hr : r < p) :
        ∃ z, Runs p out (n+1) (tree k r) (outputs p out r (n+1)) (cost k p r (n+1)) z := by
      obtain ⟨z,tail⟩ := ih (r+1) hr
      have eq : cost k p r (n+1) = cost k p (r+1) n + 1 := by
        cases n with
        | zero => simp [cost,Nat.div_eq_of_lt hr]
        | succ n =>
          simp only [cost,show r+1+n=r+(n+1) by omega]
          omega
      have idx : index (digits k r) = r := by
        rw [numbers,Nat.mod_eq_of_lt (Nat.lt_of_lt_of_le hr pk)]
      have work := Runs.emit (bit_reverse k r) (by rw [idx]; exact hr) tail
      rw [idx] at work
      rw [outputs,Nat.mod_eq_of_lt hr,eq]
      exact ⟨z,work⟩
    by_cases lt : j < p
    · exact one j lt
    · obtain ⟨z,h⟩ := one 0 hp
      have back := skip_chain pk h
      have eq : cost k p p (n+1) = cost k p 0 (n+1)+(2^k-p) := by
        simp only [cost,Nat.zero_add,Nat.add_comm p n,Nat.add_div_right _ hp,
          Nat.add_mul,Nat.one_mul,Nat.add_assoc]
      have lists := outputs_shift p out 0 (n+1)
      rw [Nat.add_zero] at lists
      rw [show j=p by omega,lists,eq]
      exact ⟨z,back⟩

theorem expansion (hp : 0 < p) (pk : p ≤ 2^k) (out : Nat → A) (n : Nat) :
    ∃ z, Runs p out n (tree k 0) (outputs p out 0 n)
      (n+((n-1)/p)*(2^k-p)) z := by
  have done := from_index hp pk out 0 n (Nat.zero_le _)
  cases n <;> simpa [cost] using done

#print axioms bit_reverse
#print axioms numbers
#print axioms output_index
#print axioms expansion
end Dispatch
