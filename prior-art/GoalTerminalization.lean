import DirectedQuotient

/-!
# Designated goals are not necessarily terminal exits

A branchless zero-player network may visit its goal and then continue.
To observe first arrival, redirect only the fixed wires entering the
designated position to a distinguished terminal. No local rule changes.
The initial position itself may already be the goal.

The result concerns discrete connection positions, not sensing along
a physical rail, and does not permit an observer to alter the route
during a traversal.
-/
namespace PriorArt.GoalTerminalization
open Common Network

/-- Keep all other exits distinguishable from the new success exit. -/
def observe [DecidableEq (Position Site I E)] (goal : Position Site I E) :
    Position Site I E → Position Site I (Option E)
  | p => if p = goal then .exit none else
      match p with
      | .inlet i j => .inlet i j
      | .exit e => .exit (some e)

def liftConfig [DecidableEq (Position Site I E)] (goal : Position Site I E)
    (q : Config Site I E S) : Config Site I (Option E) S :=
  ⟨observe goal q.position, q.retained⟩

def terminalize [DecidableEq (Position Site I E)] (c : Circuit Site I O E S)
    (goal : Position Site I E) : Circuit Site I O (Option E) S :=
  rewire c fun i o => observe goal (c.wire i o)

theorem terminalize_components [DecidableEq (Position Site I E)]
    (c : Circuit Site I O E S) (goal : Position Site I E) :
    (terminalize c goal).component = c.component := rfl

theorem observe_goal_iff [DecidableEq (Position Site I E)] (goal p : Position Site I E) :
    observe goal p = .exit none ↔ p = goal := by
  by_cases h : p = goal
  · simp [observe,h]
  · cases p <;> simp [observe,h]

/-- Before the goal, every crossing is literally the original crossing,
    including its full retained-state update and undefined transitions. -/
theorem advance_before [DecidableEq Site] [DecidableEq (Position Site I E)]
    (c : Circuit Site I O E S) (goal : Position Site I E)
    (q : Config Site I E S) (h : q.position ≠ goal) :
    advance (terminalize c goal) (liftConfig goal q) =
      (advance c q).map (liftConfig goal) := by
  rcases q with ⟨p,s⟩
  cases p with
  | exit e => simp [liftConfig,observe,h,advance]
  | inlet i p =>
    cases a : (c.component i).cross p (s i) <;>
      simp [liftConfig,observe,h,terminalize,rewire,advance,a]

/-- A finite first-hit witness, including a zero-step arrival. -/
inductive FirstHit (c : Circuit Site I O E S) [DecidableEq Site]
    (goal : Position Site I E) :
    Config Site I E S → Nat → Config Site I E S → Prop where
  | here (q : Config Site I E S) (atGoal : q.position = goal) :
      FirstHit c goal q 0 q
  | next (q r f : Config Site I E S) (n : Nat)
      (away : q.position ≠ goal) (move : advance c q = some r)
      (tail : FirstHit c goal r n f) :
      FirstHit c goal q (n+1) f

theorem FirstHit.trace [DecidableEq Site] {c : Circuit Site I O E S}
    {goal : Position Site I E} {q f : Config Site I E S} {n : Nat}
    (h : FirstHit c goal q n f) :
    run (advance c) n q = some f ∧ f.position = goal := by
  induction h with
  | here q g => exact ⟨rfl,g⟩
  | next q r f n away move tail ih =>
    exact ⟨by simpa [run,move] using ih.1,ih.2⟩

/-- No time or state is lost at first arrival. -/
theorem FirstHit.terminal_trace [DecidableEq Site] [DecidableEq (Position Site I E)]
    {c : Circuit Site I O E S} {goal : Position Site I E}
    {q f : Config Site I E S} {n : Nat}
    (h : FirstHit c goal q n f) :
    run (advance (terminalize c goal)) n (liftConfig goal q) =
      some ⟨.exit none,f.retained⟩ := by
  induction h with
  | here q g => simp [run,liftConfig,observe,g]
  | next q r f n away move tail ih =>
    rw [run,advance_before c goal q away,move]
    exact ih

/-- Conversely, a successful terminalized trace can only come from
    actual original crossings, with precisely the same first-hit length. -/
theorem terminal_trace_firstHit [DecidableEq Site] [DecidableEq (Position Site I E)]
    (c : Circuit Site I O E S) (goal : Position Site I E)
    (q : Config Site I E S) (n : Nat) (s : Site → S)
    (h : run (advance (terminalize c goal)) n (liftConfig goal q) =
      some ⟨.exit none,s⟩) :
    ∃ f, FirstHit c goal q n f ∧ f.retained = s := by
  induction n generalizing q with
  | zero =>
    have e := Option.some.inj h
    have p := congrArg Config.position e
    have atGoal := (observe_goal_iff goal q.position).mp p
    exact ⟨q,.here q atGoal,congrArg Config.retained e⟩
  | succ n ih =>
    by_cases g : q.position = goal
    · simp [run,liftConfig,observe,g,advance] at h
    · rw [run,advance_before c goal q g] at h
      cases t : advance c q with
      | none => simp [t] at h
      | some r =>
        obtain ⟨f,hit,store⟩ := ih r (by simpa [t] using h)
        exact ⟨f,.next q r f n g t hit,store⟩

/-- Every finite reach of the goal contains a first hit at or before it. -/
theorem reach_extract [DecidableEq Site] (c : Circuit Site I O E S)
    (goal : Position Site I E) (q f : Config Site I E S) (n : Nat)
    (h : run (advance c) n q = some f) (g : f.position = goal) :
    ∃ k u, k ≤ n ∧ FirstHit c goal q k u := by
  induction n generalizing q with
  | zero =>
    have e := Option.some.inj h
    subst f
    exact ⟨0,q,Nat.le_refl _,.here q g⟩
  | succ n ih =>
    by_cases atGoal : q.position = goal
    · exact ⟨0,q,Nat.zero_le _,.here q atGoal⟩
    · rw [run] at h
      cases t : advance c q with
      | none => simp [t] at h
      | some r =>
        obtain ⟨k,u,le,hit⟩ := ih r (by simpa [t] using h)
        exact ⟨k+1,u,Nat.succ_le_succ le,.next q r u k atGoal t hit⟩

/-- Bounded zero-player reachability is exactly success in the
    terminalized circuit, with no increase in the number of visits. -/
theorem bounded_reach_iff [DecidableEq Site] [DecidableEq (Position Site I E)]
    (c : Circuit Site I O E S) (goal : Position Site I E)
    (q : Config Site I E S) (bound : Nat) :
    (∃ n f, n ≤ bound ∧ run (advance c) n q = some f ∧ f.position = goal) ↔
    (∃ n s, n ≤ bound ∧ run (advance (terminalize c goal)) n
      (liftConfig goal q) = some ⟨.exit none,s⟩) := by
  constructor
  · rintro ⟨n,f,le,t,g⟩
    obtain ⟨k,u,le',hit⟩ := reach_extract c goal q f n t g
    exact ⟨k,u.retained,Nat.le_trans le' le,hit.terminal_trace⟩
  · rintro ⟨n,s,le,t⟩
    obtain ⟨f,hit,_⟩ := terminal_trace_firstHit c goal q n s t
    exact ⟨n,f,le,hit.trace.1,hit.trace.2⟩

/-- For the canonical routing of connection classes, a location is
    represented faithfully: inlet destinations are unique by branchlessness
    and inlet-free destinations retain the original class label. -/
theorem class_destination_injective (m : DirectedQuotient.ClassMap Site I O C)
    (h : DirectedQuotient.branchless m) {a b : C}
    (e : (DirectedQuotient.fromClasses m h).destination a =
      (DirectedQuotient.fromClasses m h).destination b) : a = b := by
  classical
  change (if ex : ∃ pair : Site × I, m.inlet pair.1 pair.2 = a then
      Position.inlet (Exit := C) (Classical.choose ex).1 (Classical.choose ex).2 else .exit a) =
    (if ex : ∃ pair : Site × I, m.inlet pair.1 pair.2 = b then
      .inlet (Classical.choose ex).1 (Classical.choose ex).2 else .exit b) at e
  split at e <;> split at e
  · rename_i ha hb
    have x := Classical.choose_spec ha
    have y := Classical.choose_spec hb
    injection e with e1 e2
    rw [e1,e2] at x
    exact x.symm.trans y
  · contradiction
  · contradiction
  · injection e

/-- In the class model used for branchless zero-player systems every
    designated location is a possible goal, not just inlet-free classes. -/
theorem class_bounded_reach_iff [DecidableEq Site]
    [DecidableEq (Position Site I C)]
    (m : DirectedQuotient.ClassMap Site I O C)
    (h : DirectedQuotient.branchless m)
    (components : Site → Component S I O) (start goal : C)
    (store : Site → S) (bound : Nat) :
    let routing := DirectedQuotient.fromClasses m h
    let c : Circuit Site I O C S := ⟨components,routing.wire⟩
    let q : Config Site I C S := ⟨routing.destination start,store⟩
    (∃ n f, n ≤ bound ∧ run (advance c) n q = some f ∧
      f.position = routing.destination goal) ↔
    (∃ n s, n ≤ bound ∧ run
      (advance (terminalize c (routing.destination goal))) n
      (liftConfig (routing.destination goal) q) = some ⟨.exit none,s⟩) :=
  bounded_reach_iff _ _ _ _

/-! A small regression: the goal is the second inlet, NOT the
ordinary exit. The original circuit would leave it and toggle again. -/
namespace Regression

local instance : DecidableEq (Position Unit Bool Bool) :=
  fun a b => match a,b with
  | .inlet i p,.inlet j q =>
    if h : (i,p) = (j,q) then isTrue (by cases h; rfl)
    else isFalse (by intro e; cases e; exact h rfl)
  | .exit p,.exit q =>
    if h : p = q then isTrue (by cases h; rfl)
    else isFalse (by intro e; cases e; exact h rfl)
  | .inlet _ _,.exit _ => isFalse (by intro h; cases h)
  | .exit _,.inlet _ _ => isFalse (by intro h; cases h)

def board : Circuit Unit Bool Unit Bool Bool :=
  ⟨fun _ => ⟨fun _ s => some ((),!s)⟩,fun _ _ => .inlet () true⟩

def start : Config Unit Bool Bool Bool := ⟨.inlet () false,fun _ => false⟩
def goal : Position Unit Bool Bool := .inlet () true
def reached : Config Unit Bool Bool Bool := ⟨goal,fun _ => true⟩

theorem original_continues :
    run (advance board) 1 start = some reached ∧
    run (advance board) 2 start = some ⟨goal,fun _ => false⟩ := by
  constructor <;> rfl

theorem exact_first_arrival :
    run (advance (terminalize board goal)) 1 (liftConfig goal start) =
      some ⟨.exit none,fun _ => true⟩ ∧
    run (advance (terminalize board goal)) 2 (liftConfig goal start) = none := by
  constructor <;> rfl

theorem initial_goal :
    run (advance (terminalize board goal)) 0 (liftConfig goal reached) =
      some ⟨.exit none,fun _ => true⟩ := rfl

theorem distinct_failure :
    observe goal (.exit false) = .exit (some false) := rfl

end Regression

#print axioms bounded_reach_iff
#print axioms terminal_trace_firstHit
#print axioms class_destination_injective
#print axioms class_bounded_reach_iff
end PriorArt.GoalTerminalization
