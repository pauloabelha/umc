import Std

/-! The literal six-switch table on page 54 of the Fixed-Wiring edition.
    Physical pose uses index order AU, AV, BU, BV, RU, RV (least significant
    bit first). Inputs use 2*site+0 for Branch, 2*site+1 for Blind. -/
namespace MergeMarker

structure State where
  pose : Nat
  port : Int
deriving DecidableEq, Repr

def wire : Array Int :=
  #[7,-2,2, -5,5,0, 9,-2,6, -5,11,4, -3,3,10, -4,11,8]

def step (s : State) : State :=
  if s.port < 0 then s else
    let p := s.port.toNat
    let i := p / 2
    let t := s.pose ^^^ (2^i)
    let o := if p%2 = 1 then 2 else (t/2^i)%2
    ⟨t, wire[3*i+o]!⟩

def trace : Nat → State → List State
  | 0, s => [s]
  | k+1, s => s :: trace k (step s)

def advance : Nat → State → State
  | 0, s => s
  | k+1, s => advance k (step s)

def firstExit : Nat → State → Option (Nat × State)
  | 0, s => if s.port < 0 then some (0,s) else none
  | k+1, s => if s.port < 0 then some (0,s) else
      (firstExit k (step s)).map (fun (c,t) => (c+1,t))

def inc3 : State := ⟨15,3⟩
def decZero : State := ⟨0,1⟩
def overflowCheckpoint : State := advance 4 inc3
def zeroCheckpoint : State := advance 10 decZero

def dataView (s : State) : Nat × Int := (s.pose % 16, s.port)
def ru (s : State) : Nat := (s.pose / 16) % 2
def rv (s : State) : Nat := (s.pose / 32) % 2

/-- Both real prefixes are checked, not hypothesized. -/
theorem prefixes :
    trace 4 inc3 = [⟨15,3⟩,⟨13,0⟩,⟨12,7⟩,⟨4,4⟩,⟨0,9⟩] ∧
    trace 10 decZero =
      [⟨0,1⟩,⟨1,2⟩,⟨3,5⟩,⟨7,6⟩,⟨15,11⟩,⟨47,8⟩,
       ⟨63,3⟩,⟨61,0⟩,⟨60,7⟩,⟨52,4⟩,⟨48,9⟩] := by decide

theorem same_data_same_port :
    dataView overflowCheckpoint = (0,9) ∧
    dataView zeroCheckpoint = (0,9) := by decide

theorem distinct_marker :
    (ru overflowCheckpoint, rv overflowCheckpoint) = (0,0) ∧
    (ru zeroCheckpoint, rv zeroCheckpoint) = (1,1) := by decide

/-- The remainder is literally a different trace; the two runs do not
    magically remember their history after a stateless merge. -/
theorem suffixes :
    trace 4 overflowCheckpoint = [⟨0,9⟩,⟨16,10⟩,⟨48,11⟩,⟨16,8⟩,⟨0,-3⟩] ∧
    trace 2 zeroCheckpoint = [⟨48,9⟩,⟨32,10⟩,⟨0,-4⟩] := by decide

theorem exits :
    firstExit 4 overflowCheckpoint = some (4,⟨0,-3⟩) ∧
    firstExit 4 zeroCheckpoint = some (2,⟨0,-4⟩) := by decide

def eventualOutlet (s : State) : Option Int :=
  (firstExit 4 s).map (fun p => p.2.port)

/-- No deterministic predictor of the next public outlet can factor
     through the retained data bits and current inlet alone on these
     two reachable checkpoints. This is a concrete obstruction, not
     a global minimality theorem about all implementations. -/
theorem erased_view_cannot_predict :
    ¬ ∃ f : Nat × Int → Option Int,
      f (dataView overflowCheckpoint) = eventualOutlet overflowCheckpoint ∧
      f (dataView zeroCheckpoint) = eventualOutlet zeroCheckpoint := by
  rintro ⟨f,h1,h2⟩
  have h : dataView overflowCheckpoint = dataView zeroCheckpoint := by decide
  rw [h, h2] at h1
  exact (by decide : eventualOutlet zeroCheckpoint ≠ eventualOutlet overflowCheckpoint) h1

/-- One retained binary distinction suffices to predict these two tails,
    though this does not mean the second marker switch can be removed. -/
def selectedOutlet (marker : Nat) : Option Int :=
  some (if marker = 0 then -3 else -4)

theorem marker_predicts :
    selectedOutlet (ru overflowCheckpoint) = eventualOutlet overflowCheckpoint ∧
    selectedOutlet (ru zeroCheckpoint) = eventualOutlet zeroCheckpoint := by decide

/-- All eight canonical requests, preserving the original inlet and
    physical data encoding. The bound exceeds every checked first exit. -/
def starts : List State :=
  [⟨0,3⟩,⟨3,3⟩,⟨12,3⟩,⟨15,3⟩,
   ⟨0,1⟩,⟨3,1⟩,⟨12,1⟩,⟨15,1⟩]

def running : Nat → State → List State
  | 0, _ => []
  | k+1, s => if s.port < 0 then [] else s :: running k (step s)

def snapshots : List State := starts.flatMap (running 16)
def outcome (s : State) : Option Int :=
  (firstExit 16 s).map (fun p => p.2.port)

def agrees (marker : State → Nat) (a b : State) : Bool :=
  !(dataView a == dataView b && marker a == marker b) || outcome a == outcome b

theorem all_requests_exit :
    starts.all (fun s => (firstExit 16 s).isSome) = true := by decide

theorem all_snapshots_have_outcome :
    snapshots.all (fun s => (outcome s).isSome) = true := by decide

theorem ru_sufficient_check :
    snapshots.all (fun a => snapshots.all (agrees ru a)) = true := by decide

theorem rv_sufficient_check :
    snapshots.all (fun a => snapshots.all (agrees rv a)) = true := by decide

/-- On these finite reachable snapshots, either one marker coordinate,
    together with all data poses and the inlet, determines the eventual
    outlet. It does not determine the full trace or mechanical state. -/
theorem single_marker_suffices (marker : State → Nat)
    (h : snapshots.all (fun a => snapshots.all (agrees marker a)) = true)
    (a b : State) (ha : a ∈ snapshots) (hb : b ∈ snapshots)
    (hv : dataView a = dataView b) (hm : marker a = marker b) :
    outcome a = outcome b := by
  have hab := List.all_eq_true.mp (List.all_eq_true.mp h a ha) b hb
  simpa [agrees,hv,hm] using hab

#print axioms prefixes
#print axioms same_data_same_port
#print axioms distinct_marker
#print axioms suffixes
#print axioms exits
#print axioms erased_view_cannot_predict
#print axioms marker_predicts
#print axioms all_requests_exit
#print axioms all_snapshots_have_outcome
#print axioms ru_sufficient_check
#print axioms rv_sufficient_check
#print axioms single_marker_suffices

end MergeMarker
