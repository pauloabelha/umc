import Std

/-!
Two watched forks, projected onto their contacts only.
A successful ordinary call reads U0,V0,U1,V1.  A successful checkpoint
enters directly at U1 and finishes with V1.  Moves at other sites are
erased.  A witness that takes a one-arm is counted out at commitment.
A failed red read has no projected successor.

The theorem below concerns this projected transition system.  No claim
is made here about the compilation of guards or about projection of
physical executions to fair projected paths.
-/
namespace WatchedForks

inductive Place where
  | U | V | out
  deriving DecidableEq, Repr

inductive Phase where
  | start | readV0 | readU1 | readV1
  deriving DecidableEq, Repr

structure Snap where
  u : Bool
  v : Bool
  witness : Place
  red : Phase
  deriving DecidableEq, Repr

inductive Move where
  | witness | red | checkpoint
  deriving DecidableEq, Repr

def init : Snap := ⟨false, false, .U, .start⟩

def step (s : Snap) : Move → Option Snap
  | .witness =>
    match s.witness with
    | .out => none
    | .U => some {s with u := !s.u, witness := if s.u then .out else .V}
    | .V => some {s with v := !s.v, witness := if s.v then .out else .U}
  | .checkpoint =>
    if s.red = .start ∧ s.u then some {s with u := false, red := .readV1}
    else none
  | .red =>
    match s.red with
    | .start  => if s.u then none else some {s with u := true, red := .readV0}
    | .readV0 => if s.v then none else some {s with v := true, red := .readU1}
    | .readU1 => if s.u then some {s with u := false, red := .readV1} else none
    | .readV1 => if s.v then some {s with v := false, red := .start} else none

/-- A finite certificate. Each listed state is paired with an upper
bound on the number of strict descents before another checkpoint.
Unlisted states must be unreachable. -/
def cert : Snap → Option Nat
  | ⟨false, false, .U, .start⟩  => some 4
  | ⟨true, false, .U, .readV0⟩ => some 4
  | ⟨true, true, .U, .readU1⟩  => some 4
  | ⟨false, true, .U, .readV1⟩ => some 4
  | ⟨true, false, .V, .start⟩  => some 3
  | ⟨true, true, .V, .readV1⟩  => some 3
  | ⟨true, true, .U, .start⟩   => some 2
  | ⟨false, false, .V, .readV1⟩ => some 5
  | ⟨false, true, .out, .start⟩ => some 1
  | ⟨false, false, .out, .readV0⟩ => some 1
  | ⟨true, true, .out, .readV0⟩ => some 0
  | ⟨false, true, .out, .readU1⟩ => some 0
  | ⟨true, false, .out, .readV1⟩ => some 0
  | _ => none

def ok (s : Snap) : Bool := (cert s).isSome
def rank (s : Snap) : Nat := (cert s).getD 0

/-- Once the witness has exited, the surviving red steps must also
decrease rank. Otherwise red alone could constitute a fair suffix. -/
def descent (s : Snap) (a : Move) (t : Snap) : Prop :=
  a ≠ .checkpoint →
  rank t ≤ rank s ∧ ((a = .witness ∨ s.witness = .out) → rank t < rank s)

instance (s : Snap) (a : Move) (t : Snap) : Decidable (descent s a t) := by
  unfold descent
  infer_instance

private def test (s : Snap) (a : Move) : Bool :=
  if ok s then
    match step s a with
    | none => true
    | some t => ok t && decide (descent s a t)
  else true

private theorem allEdges (s : Snap) (a : Move) : test s a = true := by
  rcases s with ⟨u,v,p,r⟩
  cases u <;> cases v <;> cases p <;> cases r <;> cases a <;> decide

theorem closure {s t : Snap} {a : Move} (hs : ok s = true)
    (h : step s a = some t) : ok t = true ∧ descent s a t := by
  have check := allEdges s a
  simpa [test, hs, h] using check

def Path (x : Nat → Snap) (a : Nat → Move) : Prop :=
  x 0 = init ∧ ∀ i, step (x i) (a i) = some (x (i+1))

def FairWitness (x : Nat → Snap) (a : Nat → Move) : Prop :=
  ∀ i, ∃ j, i ≤ j ∧ (a j = .witness ∨ (x j).witness = .out)

theorem invariant {x : Nat → Snap} {a : Nat → Move} (h : Path x a) (i : Nat) :
    ok (x i) = true := by
  induction i with
  | zero => rw [h.1]; decide
  | succ i ih => exact (closure ih (h.2 i)).1

/-- Every infinite projected path that gives a surviving witness
infinitely many turns has infinitely many checkpoint entries. -/
theorem fair_forces_checkpoints {x : Nat → Snap} {a : Nat → Move}
    (h : Path x a) (f : FairWitness x a) :
    ∀ i, ∃ j, i ≤ j ∧ a j = .checkpoint := by
  intro i
  by_cases hex : ∃ j, i ≤ j ∧ a j = .checkpoint
  · exact hex
  exfalso
  have drop (j : Nat) (ij : i ≤ j) :=
    (closure (invariant h j) (h.2 j)).2 (fun e => hex ⟨j,ij,e⟩)
  have decreasing (n m : Nat) (h0 : i ≤ n) (h1 : n ≤ m) : rank (x m) ≤ rank (x n) := by
    induction h1 with
    | refl => exact Nat.le_refl _
    | @step j hj ih => exact Nat.le_trans (drop j (Nat.le_trans h0 hj)).1 ih
  have impossible (k : Nat) : ∀ n, i ≤ n → rank (x n) < k → False := by
    induction k with
    | zero => intro n _ hk; exact Nat.not_lt_zero _ hk
    | succ k ih =>
      intro n hn hk
      obtain ⟨j, nj, event⟩ := f n
      have ij := Nat.le_trans hn nj
      have lt := (drop j ij).2 event
      have le := decreasing n j hn nj
      exact ih (j+1) (Nat.le_succ_of_le ij) (by omega)
  exact impossible (rank (x i)+1) i (Nat.le_refl _) (Nat.lt_succ_self _)

def run (s : Snap) : List Move → Option Snap
  | [] => some s
  | a :: l => (step s a).bind (fun t => run t l)

def routine : Bool → List Move
  | false => [.red,.red,.red,.red]
  | true  => [.witness,.witness,.checkpoint,.red]

theorem canonical_reset (b : Bool) (l : List Move) :
    run init (routine b ++ l) = run init l := by
  cases b <;> rfl

theorem arbitrary_calls_reset (bs : List Bool) :
    run init (bs.flatMap routine) = some init := by
  induction bs with
  | nil => rfl
  | cons b bs ih => rw [List.flatMap_cons, canonical_reset, ih]

/-- A successful ordinary call can finish with U=1. The outstanding
half lap can then be used to pass a checkpoint. -/
theorem simultaneous_reset_false :
    run init [.red,.red,.red,.witness,.red] =
      some ⟨true,false,.V,.start⟩ ∧
    run ⟨true,false,.V,.start⟩ [.witness,.checkpoint,.red] = some init := by
  decide

/-- A concrete infinite fair trace checks that the premises are satisfiable.
The periodic word is witness, witness, checkpoint entry, red V1. -/
private def lapState : Nat → Snap
  | 0 => init
  | 1 => ⟨true,false,.V,.start⟩
  | 2 => ⟨true,true,.U,.start⟩
  | _ => ⟨false,true,.U,.readV1⟩

private def lapMove : Nat → Move
  | 0 | 1 => .witness
  | 2 => .checkpoint
  | _ => .red

theorem fair_path_exists :
    ∃ x a, Path x a ∧ FairWitness x a := by
  refine ⟨fun i => lapState (i%4), fun i => lapMove (i%4), ⟨rfl, ?_⟩, ?_⟩
  · intro i
    change step (lapState (i%4)) (lapMove (i%4)) = some (lapState ((i+1)%4))
    have cases4 : i%4 = 0 ∨ i%4 = 1 ∨ i%4 = 2 ∨ i%4 = 3 := by omega
    rcases cases4 with h | h | h | h
    · rw [h, show (i+1)%4 = 1 by omega]; rfl
    · rw [h, show (i+1)%4 = 2 by omega]; rfl
    · rw [h, show (i+1)%4 = 3 by omega]; rfl
    · rw [h, show (i+1)%4 = 0 by omega]; rfl
  · intro i
    refine ⟨4*i, by omega, Or.inl ?_⟩
    change lapMove ((4*i)%4) = .witness
    rw [show (4*i)%4 = 0 by omega]
    rfl

end WatchedForks

#print axioms WatchedForks.closure
#print axioms WatchedForks.invariant
#print axioms WatchedForks.fair_forces_checkpoints
#print axioms WatchedForks.canonical_reset
#print axioms WatchedForks.arbitrary_calls_reset
#print axioms WatchedForks.simultaneous_reset_false
#print axioms WatchedForks.fair_path_exists
