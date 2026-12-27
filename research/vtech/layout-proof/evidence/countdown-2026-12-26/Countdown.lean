import Std

/-! The exact four-switch guarded DECJZ graph with both Normal outlets
    returned to B.Branch (port 2). The Zero outlet alone stops the token.
    The broken variant changes just that outlet into the same return. -/
namespace Countdown

structure State where
  pose : Nat
  port : Int
deriving DecidableEq, Repr

def entry (n : Nat) : State := ⟨n / 2 + 2 * (n % 2), 2⟩

def wire (broken : Bool) : Nat → Int
  | 0 => 4
  | 1 => 2
  | 2 => if broken then 2 else -3
  | 3 => 5
  | 4 => 6
  | 5 => 2
  | 6 => 7
  | 7 => 0
  | 8 => 6
  | 9 => 1
  | 10 => 4
  | _ => 2

def step (broken : Bool) (s : State) : State :=
  if s.port < 0 then s else
  let p := s.port.toNat
  let i := p / 2
  let t := s.pose ^^^ (2^i)
  let o := if p%2 = 1 then 2 else (t/2^i)%2
  ⟨t, wire broken (3*i+o)⟩

def advance (broken : Bool) : Nat → State → State
  | 0, s => s
  | k+1, s => advance broken k (step broken s)

theorem advance_add (broken : Bool) (a b : Nat) (s : State) :
    advance broken (a+b) s = advance broken b (advance broken a s) := by
  induction a generalizing s with
  | zero => simp [advance]
  | succ a ih =>
    rw [Nat.succ_add]
    simp only [advance]
    exact ih (step broken s)

def cost : Nat → Nat
  | 0 => 8
  | 1 => 13
  | 2 => 19
  | _ => 24

/-- Completing a countdown costs exactly cost(n) primitive visits. -/
def firstExit (broken : Bool) : Nat → State → Option (Nat × State)
  | 0, s => if s.port < 0 then some (0,s) else none
  | k+1, s => if s.port < 0 then some (0,s) else
      (firstExit broken k (step broken s)).map (fun (c,t) => (c+1,t))

theorem exact_countdown (n : Fin 4) :
    firstExit false (cost n.val) (entry n.val) = some (cost n.val, ⟨0,-3⟩) := by
  have h : n.val=0 ∨ n.val=1 ∨ n.val=2 ∨ n.val=3 := by omega
  rcases h with h|h|h|h <;> rw [h] <;> decide

theorem zero_cycle : advance true 8 (entry 0) = entry 0 := by decide

/-- After a finite prefix the broken machine is at the very same zero-entry state. -/
theorem broken_reaches_cycle (n : Fin 4) :
    advance true (cost n.val - 8) (entry n.val) = entry 0 := by
  have h : n.val=0 ∨ n.val=1 ∨ n.val=2 ∨ n.val=3 := by omega
  rcases h with h|h|h|h <;> rw [h] <;> decide

theorem repeat_cycle (k : Nat) : advance true (8*k) (entry 0) = entry 0 := by
  induction k with
  | zero => rfl
  | succ k ih =>
    rw [Nat.mul_succ, advance_add, ih, zero_cycle]

theorem terminal_absorbing (broken : Bool) (k : Nat) (s : State)
    (h : s.port < 0) : advance broken k s = s := by
  induction k with
  | zero => rfl
  | succ k ih => simp only [advance, step, if_pos h, ih]

/-- No terminal can be reached, because it would still be terminal at a
    later full cycle, contrary to the exact recurrent configuration. -/
theorem zero_never_exits (t : Nat) : ¬ (advance true t (entry 0)).port < 0 := by
  intro h
  let m := 8*(t+1)
  have hm : t ≤ m := by dsimp [m]; omega
  have hsum : t + (m-t) = m := Nat.add_sub_of_le hm
  have tail := terminal_absorbing true (m-t) (advance true t (entry 0)) h
  have cyc : advance true m (entry 0) = entry 0 := repeat_cycle (t+1)
  rw [← hsum, advance_add, tail] at cyc
  rw [cyc] at h
  exact (by decide : ¬ (entry 0).port < 0) h

theorem broken_never_exits (n : Fin 4) (t : Nat) :
    ¬ (advance true t (entry n.val)).port < 0 := by
  intro h
  let p := cost n.val - 8
  by_cases hp : p ≤ t
  · have hs : p+(t-p)=t := Nat.add_sub_of_le hp
    rw [← hs, advance_add, broken_reaches_cycle n] at h
    exact zero_never_exits (t-p) h
  · have ht : t ≤ p := by omega
    have hs : t+(p-t)=p := Nat.add_sub_of_le ht
    have tail := terminal_absorbing true (p-t) (advance true t (entry n.val)) h
    have cyc : advance true p (entry n.val) = entry 0 := broken_reaches_cycle n
    rw [← hs, advance_add, tail] at cyc
    rw [cyc] at h
    exact (by decide : ¬ (entry 0).port < 0) h

#print axioms exact_countdown
#print axioms broken_reaches_cycle
#print axioms broken_never_exits
end Countdown
