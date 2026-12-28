import Std

/-! Direct FUN boundaries. The JS audit checks these literal tables and
all initial configurations against the booklet. This proves the ideal
finite wiring, with no assumption about contact mechanics or stock fit. -/
namespace Booklet

abbrev Wires := List Int
abbrev Store := List Nat
abbrev State := Int × Store
abbrev Word := Fin 4

-- Each cell has three outputs. q is the next arm, the complement of pose.
def cross (w : Wires) (s : State) : Option State := do
  guard (s.1 ≥ 0)
  let p := s.1.toNat
  let i := p / 2
  let q ← s.2[i]?
  let out := if p % 2 = 1 then 2 else q
  let next ← w[3*i + out]?
  return (next, s.2.set i (1 - q))

/-- Stop only on the first boundary after a positive number of visits.
    Missing wires, early terminal exits and fuel exhaustion cannot pass. -/
def first (w : Wires) (stop : Int → Bool) : Nat → State → Option State
  | 0, _ => none
  | n+1, s => do
    let t ← cross w s
    if stop t.1 then some t else first w stop n t

def terminal (p : Int) := decide (p < 0)
def bit (v : Bool) : Store := [1-v.toNat]
def digits (v : Word) : Store := [1-v.val%2, 1-v.val/2]
def pair (v : Word) : Store := (digits v).flatMap fun q => [q,q]
def six (v : Word) : Store := pair v ++ [1,1]

def bitW : Wires := [-2,-2,-4]
def loopW : Wires := [0,0,-4]
def counterW : Wires := [2,0,-4,0,0,-4]
def incW : Wires := [2,-2,-4,-3,-2,-4]
def decW : Wires := [-2,2,-4,-2,-3,-4]
def guardW : Wires := [-2,2,3,-2,1,-3]
def sharedW : Wires := [1,1,0]
def pairW : Wires := [7,-2,2,-5,5,0,-3,-2,6,-5,-4,4]
def sixW : Wires := [7,-2,2,-5,5,0,9,-2,6,-5,11,4,-3,3,10,-4,11,8]

theorem bit_pass : ∀ v : Bool,
    first bitW terminal 1 (0,bit v) = some (-2,bit (!v)) := by decide
theorem loop_lap : ∀ v : Bool,
    first loopW (· == 0) 1 (0,bit v) = some (0,bit (!v)) := by decide
theorem counter_lap : ∀ v : Word,
    first counterW (· == 0) 2 (0,digits v) = some (0,digits (v+1)) := by decide
theorem increment : ∀ v : Word,
    first incW terminal 2 (0,digits v) =
      some (if v = 3 then -3 else -2, digits (v+1)) := by decide
theorem decrement : ∀ v : Word,
    first decW terminal 2 (0,digits v) =
      some (if v = 0 then -3 else -2, digits (v-1)) := by decide
theorem guarded : ∀ v : Word,
    first guardW terminal 4 (0,digits v) =
      some (if v = 0 then -3 else -2, digits (if v = 0 then 0 else v-1)) := by decide
theorem shared : ∀ v line : Bool,
    cross sharedW (line.toNat,bit v) =
      some (Int.ofNat (!line).toNat,bit (!v)) := by decide

def laps : Nat → State → Option State
  | 0, s => some s
  | n+1, s => do
    let t ← laps n s
    first loopW (· == 0) 1 t

def alternating (v : Bool) : Nat → Bool
  | 0 => v
  | n+1 => !(alternating v n)

/-- Reuse the actual state and return wire at every lap, with no admission. -/
theorem loop_reuse (v : Bool) (n : Nat) :
    laps n (0,bit v) = some (0,bit (alternating v n)) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    simp only [laps, ih, Option.bind_eq_bind, Option.bind_some, alternating]
    exact loop_lap _

/-- Redirect either return arm to a fault sink. A legal initial state
    reaches that arm on its first trip and can no longer complete a lap. -/
theorem loop_cut : ∀ side : Bool, ∃ v : Bool,
    first (loopW.set side.toNat (-4)) (· == 0) 1 (0,bit v) = none := by decide

-- true selects INC. The two boards have different zero behavior.
def entry (up : Bool) : Int := if up then 3 else 1
def spec (guardedZero up : Bool) (v : Word) : Int × Word :=
  if up then (if v = 3 then -3 else -2,v+1)
  else (if v = 0 then -4 else -5, if guardedZero && v == 0 then 0 else v-1)

theorem paired : ∀ v : Word, ∀ up : Bool,
    first pairW terminal 4 (entry up,pair v) =
      some ((spec false up v).1,pair (spec false up v).2) := by decide

theorem fixed : ∀ v : Word, ∀ up : Bool,
    first sixW terminal 12 (entry up,six v) =
      some ((spec true up v).1,six (spec true up v).2) := by decide

/-- At each request only the admission port changes. The next request gets
    exactly the store that came out of its predecessor, including R. -/
def run : List Bool → Store → Option (List Int × Store)
  | [], s => some ([],s)
  | up::ops, s => do
    let t ← first sixW terminal 12 (entry up,s)
    let tail ← run ops t.2
    return (t.1::tail.1,tail.2)

def expected : List Bool → Word → List Int × Store
  | [], v => ([],six v)
  | up::ops, v =>
    let t := spec true up v
    let tail := expected ops t.2
    (t.1::tail.1,tail.2)

theorem arbitrary_calls (ops : List Bool) (v : Word) :
    run ops (six v) = some (expected ops v) := by
  induction ops generalizing v with
  | nil => rfl
  | cons up ops ih =>
    simp only [run, fixed, Option.bind_eq_bind, Option.bind_some, ih, expected]
    rfl

#print axioms bit_pass
#print axioms loop_lap
#print axioms loop_reuse
#print axioms loop_cut
#print axioms counter_lap
#print axioms increment
#print axioms decrement
#print axioms guarded
#print axioms shared
#print axioms paired
#print axioms fixed
#print axioms arbitrary_calls
end Booklet
