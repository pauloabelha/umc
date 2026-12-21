import Relay

/-!
# Two meetings at the same barrel

On a through call the two marbles meet twice. On the first release
each encounters a private alternating lever. The control returns to the
barrel. The helper goes through the data lever and also returns. The
barrel can therefore release the control a second time only after the
write. On this release the two private levers route the control out
and the helper home, restoring their own orientations as they do so.

A read sends the control directly to the data lever. Every lever has
one mouth and obeys the same post-flip rule. Sorters after the barrel
and on the two data arms discriminate the material of the marble.
The barrel waits for both and releases both. These are hypotheses on
components, with no constraint on their relative travel times.
-/

namespace MarbleRelay.OneBarrel

inductive Place where
  | barrel | sorter | phase | mouth | arm (right : Bool) | out (channel : Nat)
  deriving DecidableEq, Repr

structure Room where
  control : Place
  helper : Place
  bit : Bool
  cPhase : Bool
  hPhase : Bool
  deriving DecidableEq, Repr

/-- One direction bit per lever, always the next exit. Each physical
    lever flips to this side, and the marble follows it. -/
def route (next : Bool) (left right : Place) : Place × Bool :=
  match lever next with
  | (.arm true, b) => (right,b)
  | (_, b) => (left,b)

theorem direction (last : Bool) (l r : Place) :
    route (!last) l r = (if last then l else r, last) := by
  cases last <;> rfl

def moveC (s : Room) : Option Room :=
  match s.control with
  | .sorter => some { s with control := .phase }
  | .phase =>
    let (p,b) := route s.cPhase .barrel (.out 2)
    some { s with control := p, cPhase := b }
  | .mouth =>
    let (p,b) := route s.bit (.arm false) (.arm true)
    some { s with control := p, bit := b }
  | .arm side => some { s with control := .out side.toNat }
  | _ => none

def moveH (s : Room) : Option Room :=
  match s.helper with
  | .sorter => some { s with helper := .phase }
  | .phase =>
    let (p,b) := route s.hPhase .mouth .barrel
    some { s with helper := p, hPhase := b }
  | .mouth =>
    let (p,b) := route s.bit (.arm false) (.arm true)
    some { s with helper := p, bit := b }
  | .arm _ => some { s with helper := .barrel }
  | _ => none

/-- The two occurrences of phase name distinct pieces, one on each
    outlet of the single material sorter. There is only one data mouth. -/
def tick (s : Room) (helperFirst : Bool) : Option Room :=
  match s.control,s.helper with
  | .barrel,.barrel => some { s with control := .sorter, helper := .sorter }
  | _,_ => if helperFirst then (moveH s).or (moveC s) else (moveC s).or (moveH s)

inductive ReturnStage where
  | waiting | sorting | resetting
  deriving DecidableEq, Repr

/-- The pending return is a real location and a real orientation.
    In particular the helper lever may still point the wrong way. -/
def home : ReturnStage → Place × Bool
  | .waiting => (.barrel,false)
  | .sorting => (.sorter,true)
  | .resetting => (.phase,true)

def start (line b : Bool) (r : ReturnStage) : Room :=
  ⟨if line then .barrel else .mouth, (home r).1,b,false,(home r).2⟩

structure Receipt where
  channel : Nat
  bit : Bool
  stage : ReturnStage
  deriving DecidableEq, Repr

def stopped (s : Room) : Bool :=
  match s.control with
  | .out _ => true
  | _ => false

/-- Reject a first exit if the control phase was lost, the helper was
    stranded or either of the two phase levers has the wrong tilt. -/
def collect (s : Room) : Option Receipt :=
  match s.control,s.cPhase,s.helper,s.hPhase with
  | .out e,false,.barrel,false => some ⟨e,s.bit,.waiting⟩
  | .out e,false,.sorter,true => some ⟨e,s.bit,.sorting⟩
  | .out e,false,.phase,true => some ⟨e,s.bit,.resetting⟩
  | _,_,_,_ => none

theorem recover (s : Room) (r : Receipt) (ok : collect s = some r) :
    s = ⟨.out r.channel, (home r.stage).1,r.bit,false,(home r.stage).2⟩ := by
  obtain ⟨p,q,b,c,h⟩ := s
  cases p <;> cases c <;> try cases ok
  all_goals cases q <;> cases h <;> cases ok <;> rfl

def follow (order : Order) : Nat → Room → Option Receipt
  | 0, s => collect s
  | k+1, s => if stopped s then collect s else
      (tick s (order 0)).bind (follow (fun j => order (j+1)) k)

/-- Both choices must work at each fork. A stalled call fails. -/
def accepts (e : Nat) (b : Bool) (s : Room) : Bool :=
  match collect s with
  | none => false
  | some r => decide (r.channel = e ∧ r.bit = b)

def safe (e : Nat) (b : Bool) : Nat → Room → Bool
  | 0, s => accepts e b s
  | k+1, s => if stopped s then accepts e b s else
      let branch := fun h => match tick s h with
        | none => false
        | some y => safe e b k y
      branch false && branch true

private theorem receipt {s : Room} {e : Nat} {b : Bool}
    (ok : accepts e b s = true) : ∃ p, collect s = some ⟨e,b,p⟩ := by
  unfold accepts at ok
  cases h : collect s with
  | none => rw [h] at ok; cases ok
  | some r =>
    obtain ⟨x,y,p⟩ := r
    rw [h] at ok
    have test : decide (x = e ∧ y = b) = true := ok
    obtain ⟨rfl,rfl⟩ := of_decide_eq_true test
    exact ⟨p,rfl⟩

private theorem select {f : Bool → Bool} (h : (f false && f true) = true)
    (p : Bool) : f p = true := by
  cases p <;> cases l : f false <;> cases r : f true <;> rw [l,r] at h <;> cases h <;> rfl

theorem sound {s : Room} {k e : Nat} {b : Bool} (order : Order)
    (ok : safe e b k s = true) :
    ∃ p, follow order k s = some ⟨e,b,p⟩ := by
  induction k generalizing s order with
  | zero => exact receipt ok
  | succ k ih =>
    rw [safe] at ok
    rw [follow]
    cases stop : stopped s with
    | true =>
      rw [stop] at ok
      exact receipt ok
    | false =>
      rw [stop] at ok
      have yes := select (f := fun h => match tick s h with
        | none => false
        | some t => safe e b k t) ok (order 0)
      cases ht : tick s (order 0) with
      | none => rw [ht] at yes; cases yes
      | some t =>
        rw [ht] at yes
        exact ih (fun j => order (j+1)) yes

/-- The twelve roots comprise two requests, two data tilts and three
    physical return stages. Kernel reduction explores both priorities. -/
theorem check (line b : Bool) (r : ReturnStage) :
    safe (answer line b) (!b) 14 (start line b r) = true := by
  cases line <;> cases b <;> cases r <;> decide

theorem relay (line b : Bool) (r : ReturnStage) (order : Order) :
    ∃ p, follow order 14 (start line b r) = some ⟨answer line b,!b,p⟩ :=
  sound order (check line b r)

#print axioms direction
#print axioms recover
#print axioms sound
#print axioms check
#print axioms relay
end MarbleRelay.OneBarrel
