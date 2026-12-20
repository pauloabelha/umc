import Check

/-!
# A single dirty auxiliary can defeat progress

The walker uses the serialized graph and the original advance operation.
A boundary is absorbing. Equality at an internal port therefore excludes
an earlier exit. All sites and ports here are zero-based.
-/
namespace UMCFault

set_option maxRecDepth 100000
set_option maxHeartbeats 0

abbrev State := Nat × Tree Bool

def dirty (b : Tree Bool) : Tree Bool := b.put 1024 1658 false

/-- A literal checkpoint used only to compare the entire bank. -/
def loopState : State :=
  (3317, ((dirty s0).put 1024 1570 true).put 1024 1571 true)

def entered : State := (inlets[0]!, dirty s1)

def tick (x : State) : State :=
  if x.1 ≥ 3332 then x else advance wires x.1 x.2

def walk : Nat → State → State
  | 0, x => x
  | n+1, x => walk n (tick x)

def equalState (a b : State) : Bool := a.1 == b.1 && a.2.bitEq b.2

theorem equalState_sound {a b : State} (h : equalState a b = true) : a = b := by
  simp only [equalState, Bool.and_eq_true, beq_iff_eq] at h
  exact Prod.ext h.1 (bitEq_sound h.2)

private theorem enter_check : equalState (walk 1170 entered) loopState = true := by
  decide +kernel

private theorem loop_check : equalState (walk 52 loopState) loopState = true := by
  decide +kernel

#print axioms enter_check
#print axioms loop_check

theorem walk_add (n m : Nat) (x : State) :
    walk (n + m) x = walk m (walk n x) := by
  induction n generalizing x with
  | zero => simp [walk]
  | succ n ih => rw [Nat.succ_add, walk, walk, ih]

theorem stay (x : State) (h : x.1 ≥ 3332) (n : Nat) : walk n x = x := by
  induction n with
  | zero => rfl
  | succ n ih => rw [walk, tick, if_pos h, ih]

/-- The original evaluator returns exactly the first boundary, if reached. -/
theorem execute_walk (n : Nat) (x : State) :
    execute wires n x.1 x.2 =
      if (walk n x).1 ≥ 3332 then some (walk n x) else none := by
  induction n generalizing x with
  | zero => simp [execute, walk]
  | succ n ih =>
    by_cases h : x.1 ≥ 3332
    · rw [stay x h, execute, if_pos h, if_pos h]
    · rw [walk, tick, if_neg h, execute, if_neg h]
      exact ih (advance wires x.1 x.2)

/-- An internal checkpoint excludes every earlier exit, including at time zero. -/
theorem earlier_inside {n m : Nat} {x : State} (h : (walk n x).1 < 3332)
    (hm : m ≤ n) : (walk m x).1 < 3332 := by
  by_cases out : (walk m x).1 ≥ 3332
  · rw [show n = m + (n - m) by omega, walk_add, stay _ out] at h
    exact h
  · exact Nat.lt_of_not_ge out

/-- The faulty bank returns to the same internal port and entire bank infinitely often. -/
theorem recurrent (n : Nat) : walk (1170 + 52 * n) entered = loopState := by
  induction n with
  | zero => exact equalState_sound enter_check
  | succ n ih =>
    rw [Nat.mul_succ, ← Nat.add_assoc, walk_add, ih]
    exact equalState_sound loop_check

/-- No execution budget can produce an exit for the damaged q1,y transaction. -/
theorem never_exits (fuel : Nat) : execute wires fuel inlets[0]! (dirty s1) = none := by
  have h : (walk (1170 + 52 * fuel) entered).1 < 3332 := by
    rw [recurrent]
    decide +kernel
  have lower : (walk fuel entered).1 < 3332 := earlier_inside h (by omega)
  change execute wires fuel entered.1 entered.2 = none
  rw [execute_walk, if_neg (Nat.not_le.mpr lower)]

/-- Port 3319 is the source of the hypothetical one-time redirection. -/
private theorem origin_check :
    equalState (walk 1250 (inlets[1]!, s1))
      (3319, (dirty s0).put 1024 1659 false) = true := by
  decide +kernel

/-- The next transaction at the damaged address is q2 on 0. -/
private theorem fifth_check :
    equalState (walk 1251 (inlets[1]!, dirty s0))
      (3326, (dirty s1).put 1024 1663 false) = true := by
  decide +kernel

/-- The undamaged q1,y trajectory provides the control. -/
private theorem intact_check :
    equalState (walk 1195 (inlets[0]!, s1)) (3316, dirty s0) = true := by
  decide +kernel

/-- After 1251 visits, the next port is the last cleanup step. Bypassing it
    leaves exactly the damaged bank. Taking it restores the canonical zero. -/
theorem cleanup :
    (walk 1250 (inlets[1]!, s1)).1 = 3319 ∧
    walk 1251 (inlets[1]!, s1) = (3316, dirty s0) ∧
    tick (3316, dirty s0) = (3332, s0) := by
  have h := equalState_sound origin_check
  refine ⟨congrArg Prod.fst h, ?_, ?_⟩
  · rw [show 1251 = 1250 + 1 by rfl, walk_add, h]
    apply equalState_sound
    decide +kernel
  · apply equalState_sound
    decide +kernel

/-- With no further intervention, q2 on the damaged zero exits at R2 and
    leaves exactly the damaged y bank. -/
theorem fifth :
    (walk 1251 (inlets[1]!, dirty s0)).1 = 3326 ∧
    walk 1252 (inlets[1]!, dirty s0) = (3337, dirty s1) := by
  have h := equalState_sound fifth_check
  refine ⟨congrArg Prod.fst h, ?_⟩
  rw [show 1252 = 1251 + 1 by rfl, walk_add, h]
  apply equalState_sound
  decide +kernel

/-- An undamaged y bank under q1 exits at L1 on exactly the 1196th visit. -/
theorem seventh_intact :
    (walk 1195 (inlets[0]!, s1)).1 = 3316 ∧
    walk 1196 (inlets[0]!, s1) = (3332, s0) := by
  have h := equalState_sound intact_check
  refine ⟨congrArg Prod.fst h, ?_⟩
  rw [show 1196 = 1195 + 1 by rfl, walk_add, h]
  exact cleanup.2.2

#print axioms recurrent
#print axioms never_exits
#print axioms cleanup
#print axioms fifth
#print axioms seventh_intact

end UMCFault
