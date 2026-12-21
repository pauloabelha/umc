/-!
# One helper in every group

A carry chain visits each binary alternator through its ordinary mouth.
The right arm carries, and the final carry selects a helper. A fixed
wire on each left arm leads either to the barrel or back to the first
lever. These choices spell the binary digits of the desired number
of barrel returns. No marble can leave through the final carry before
all the other helpers have taken the barrel exit in the serial model.
-/

namespace MarbleRelay.Selector

structure Gate where
  barrel : Bool
  right : Bool
  deriving Repr, DecidableEq

inductive Exit where
  | left (barrel : Bool)
  | selected
  deriving Repr, DecidableEq

/-- The next arm is the opposite of the preceding tilt. A visit
    complements that direction and takes precisely the indicated arm. -/
def walk : List Gate → Exit × List Gate
  | [] => (.selected, [])
  | ⟨a,false⟩ :: tail => (.left a, ⟨a,true⟩ :: tail)
  | ⟨a,true⟩ :: tail =>
    let z := walk tail
    (z.1, ⟨a,false⟩ :: z.2)

/-- Each Boolean records one left exit, true for the barrel and false
    for the return wire. Only the last passage uses the final carry. -/
inductive Lap : List Gate → List Bool → List Gate → Prop
  | last {s t} : walk s = (.selected,t) → Lap s [] t
  | more {s t u a xs} : walk s = (.left a,t) → Lap t xs u → Lap s (a::xs) u

def interleave (a : Bool) : List Bool → List Bool
  | [] => [a]
  | x::xs => a :: x :: interleave a xs

def before : List Gate → List Bool
  | [] => []
  | g::gs => interleave g.barrel (before gs)

/-- Adding one alternator interposes its left exit before every old
    passage. The second visit to it always continues along the chain. -/
theorem Lap.grow {s t xs} (p : Lap s xs t) (a : Bool) :
    Lap (⟨a,false⟩ :: s) (interleave a xs) (⟨a,false⟩ :: t) := by
  induction p with
  | last h =>
    refine .more rfl (.last ?_)
    simp only [walk,h]
  | more h _ ih =>
    refine .more rfl (.more ?_ ih)
    simp only [walk,h]

private theorem weave (a b : Bool) (xs ys : List Bool) :
    interleave a (xs ++ b :: ys) = interleave a xs ++ b :: interleave a ys := by
  induction xs with
  | nil => rfl
  | cons x xs ih => simp only [List.cons_append,interleave,ih]

/-- A new final gate replaces the old overflow by a single left exit
    between two copies of the old sequence. -/
theorem append (s : List Gate) (b : Bool) :
    before (s ++ [⟨b,false⟩]) = before s ++ b :: before s := by
  induction s with
  | nil => rfl
  | cons g gs ih => simp only [List.cons_append,before,ih,weave]

/-- Binary expansion, most significant digit first. -/
def digits : Nat → List Gate
  | 0 => []
  | n+1 => digits ((n+1)/2) ++ [⟨(n+1)%2 == 1,false⟩]
termination_by n => n
decreasing_by omega

def make (m : Nat) : List Gate := digits (m-1)

private theorem ready (n : Nat) : ∀ g ∈ digits n, g.right = false := by
  induction n using Nat.strongRecOn with
  | ind n ih =>
    cases n with
    | zero => simp [digits]
    | succ n =>
      intro g h
      rw [digits] at h
      rcases List.mem_append.mp h with earlier | last
      · exact ih ((n+1)/2) (by omega) g earlier
      · have eq := List.mem_singleton.mp last
        subst g
        rfl

theorem cycle (m : Nat) : Lap (make m) (before (make m)) (make m) := by
  have reset (s : List Gate) (h : ∀ g ∈ s, g.right = false) : Lap s (before s) s := by
    induction s with
    | nil => exact .last rfl
    | cons g gs ih =>
      have off := h g (.head _)
      obtain ⟨a,b⟩ := g
      change b = false at off
      subst b
      exact (ih fun z hz => h z (.tail _ hz)).grow a
  exact reset _ (ready _)

theorem count (m : Nat) : (before (make m)).count true = m - 1 := by
  have exactCount (n : Nat) : (before (digits n)).count true = n := by
    induction n using Nat.strongRecOn with
    | ind n ih =>
      cases n with
      | zero => simp [digits,before]
      | succ n =>
        rw [digits,append,List.count_append,List.count_cons,ih ((n+1)/2) (by omega)]
        simp only [beq_iff_eq]
        split <;> omega
  exact exactCount _

private theorem size (a : Bool) (xs : List Bool) :
    (interleave a xs).length + 1 = 2*(xs.length+1) := by
  induction xs with
  | nil => rfl
  | cons x xs ih => simp only [interleave,List.length_cons]; omega

theorem period (s : List Gate) : (before s).length + 1 = 2^s.length := by
  induction s with
  | nil => rfl
  | cons g gs ih =>
    rw [before,size,ih,List.length_cons,Nat.pow_succ,Nat.mul_comm]

/-- Follow a queue of helpers through the chain. A return to the first
    lever leaves the number of active helpers unchanged. The bound is
    only an evaluator limit. All branching takes place inside walk. -/
def drain : Nat → Nat → List Gate → Option (Nat × Nat × List Gate)
  | _, 0, s => some (0,0,s)
  | 0, _+1, _ => none
  | k+1, n+1, s =>
    match walk s with
    | (.left false,t) => drain k (n+1) t
    | (.left true,t) => (drain k n t).map fun z => (z.1,z.2.1+1,z.2.2)
    | (.selected,t) => (drain k n t).map fun z => (z.1+1,z.2.1,z.2.2)

def process (m : Nat) (s : List Gate) := drain (2^s.length) m s

theorem Lap.drain_all {s t xs} (p : Lap s xs t) :
    drain (xs.length+1) (xs.count true+1) s = some (1,xs.count true,t) := by
  induction p with
  | last h => simp [drain,h]
  | @more s v t a xs h _ ih =>
    cases a <;> simp [drain,h,ih]

theorem select_one (m : Nat) (h : 0 < m) :
    process m (make m) = some (1,m-1,make m) := by
  have p := (cycle m).drain_all
  rw [period, count, Nat.sub_add_cancel h] at p
  exact p

#print axioms cycle
#print axioms count
#print axioms period
#print axioms select_one
end MarbleRelay.Selector
