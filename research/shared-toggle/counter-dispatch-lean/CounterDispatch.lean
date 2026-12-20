import CounterTagged

namespace UMC.CounterDispatch

open UMC.CounterLimbs
namespace T
  export UMC.CounterTagged (Command Output State start tick run increment decrement zero overflow)
  abbrev Tag := UMC.CounterTagged.Latch.Bits
  export UMC.CounterTagged.Latch (init enter)
end T

inductive Side where | a | b
  deriving DecidableEq, Repr

/-- A stationary program point is the named inlet to one bank. There
    is one caller per (bank, operation), not an arbitrary program index. -/
abbrev Inlet := Side × T.Command

inductive Route where
  | next (port : Inlet)
  | halt
  | cut
  deriving DecidableEq, Repr

inductive End where
  | halt | capacity (bank : Side) | blocked (bank : Side) (atPort : T.Output)
  deriving DecidableEq, Repr

structure WireRow where
  inc : Route
  positive : Route
  zero : Route
  deriving Repr

structure Wiring where
  a : WireRow
  b : WireRow
  deriving Repr

def Wiring.next (w : Wiring) (side : Side) (out : T.Output) : Option Route :=
  let row := if side == .a then w.a else w.b
  match out with
  | .incremented => some row.inc
  | .decremented => some row.positive
  | .zero => some row.zero
  | .overflow => none

/-- A parked bank retains both complete physical-model words: its
    paired data leaves and all six restorable tag leaves. -/
structure Parked where
  memory : List Limb
  tag : T.Tag
  deriving DecidableEq, Repr

def physical (word : List Bool) : Parked := ⟨paired word, T.init false⟩

structure Banks where
  a : Parked
  b : Parked
  deriving DecidableEq, Repr

def select : Side → Banks → Parked × Parked
  | .a, b => (b.a,b.b)
  | .b, b => (b.b,b.a)

def replace : Side → Parked → Parked → Banks
  | .a, active, idle => ⟨active,idle⟩
  | .b, active, idle => ⟨idle,active⟩

inductive State where
  | inFlight (side : Side) (active : T.State) (idle : Parked)
  | stopped (reason : End) (banks : Banks)
  deriving DecidableEq, Repr

/-- Attaching a route does not reinitialize the tag or payload. -/
def attach (port : Inlet) (banks : Banks) : State :=
  let (active,idle) := select port.1 banks
  let state : T.State := match port.2 with
    | .inc => .bank .inc (UMC.CounterLimbs.enter [] active.memory) active.tag
    | .dec => .latch (T.enter .a) active.memory active.tag
  .inFlight port.1 state idle

def init (port : Inlet) (a b : List Bool) : State := attach port ⟨physical a,physical b⟩

/-- Occupying an outgoing port merely selects its prewired continuation.
    There is no inspection of arithmetic register values. -/
def connect (w : Wiring) (side : Side) (active : T.State) (idle : Parked) : State :=
  match active with
  | .done out bits tag =>
    let banks := replace side ⟨bits,tag⟩ idle
    match w.next side out with
    | none => .stopped (.capacity side) banks
    | some .halt => .stopped .halt banks
    | some .cut => .stopped (.blocked side out) banks
    | some (.next port) => attach port banks
  | x => .inFlight side x idle

/-- A single transit of the only marble. Inter-bank wires cost no
    abstract transits; a later physical layout must account for transport. -/
def tick (w : Wiring) : State → Option State
  | .inFlight side active idle => (T.tick active).map (fun x => connect w side x idle)
  | .stopped _ _ => none

def run (w : Wiring) : Nat → State → Option State
  | 0, s => some s
  | n+1, s => (tick w s).bind (run w n)

theorem run_append (w : Wiring) (n m : Nat) (s : State) :
    run w (n+m) s = (run w n s).bind (run w m) := by
  induction n generalizing s with
  | zero => simp [run]
  | succ n ih =>
    rw [Nat.succ_add]
    cases h : tick w s with
    | none => simp [run,h]
    | some next => simpa [run,h] using ih next

theorem chain {w : Wiring} {n m : Nat} {a b c : State}
    (first : run w n a = some b) (last : run w m b = some c) : run w (n+m) a = some c := by
  rw [run_append, first]
  exact last

/-- Lift an exact tagged-bank passage into either side of the two-bank
    circuit. The other bank's complete state is a free, untouched parameter. -/
theorem segment (w : Wiring) (side : Side) (idle : Parked)
    {n : Nat} {s t : T.State} (pass : T.run n s = some t) :
    run w n (connect w side s idle) = some (connect w side t idle) := by
  induction n generalizing s with
  | zero => cases pass; rfl
  | succ n ih =>
    cases s with
    | done out mem tag => simp [T.run,T.tick] at pass
    | bank dir pos tag =>
      cases h : T.tick (.bank dir pos tag) with
      | none => simp [T.run,h] at pass
      | some next =>
        simp [T.run,h] at pass
        simpa [run,tick,connect,h] using ih pass
    | latch pos mem tag =>
      cases h : T.tick (.latch pos mem tag) with
      | none => simp [T.run,h] at pass
      | some next =>
        simp [T.run,h] at pass
        simpa [run,tick,connect,h] using ih pass

/-- A named terminal port cannot be passed on the way to a later one. -/
theorem noEarlyStop {w : Wiring} {n m : Nat} {s last : State} {reason : End} {data : Banks}
    (first : run w n s = some (.stopped reason data))
    (later : run w (n + (m+1)) s = some last) : False := by
  rw [run_append,first] at later
  simp [run,tick] at later

end UMC.CounterDispatch
