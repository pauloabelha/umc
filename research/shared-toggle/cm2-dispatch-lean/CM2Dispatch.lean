import CounterDispatch
import Scan

namespace UMC.CM2Dispatch

open UMC.CounterDispatch
open UMC.CallerTag (Lane)
namespace L
  export UMC.CallerTag (Config initial inlet begin result transition armUnmarked)
  abbrev tick := UMC.CallerTag.tick
  abbrev Bits := UMC.CounterTagged.Latch.Bits
  abbrev init := UMC.CounterTagged.Latch.init
  abbrev run := UMC.CallerTag.run
end L
namespace S
  export UMC.CallerScan (Frame Return enter firstMark allClear)
  abbrev tick := UMC.CallerScan.tick
  abbrev run := UMC.CallerScan.run
end S

inductive Instr where
  | inc (which : Side)
  | dec (which : Side) (positiveJump : Nat)
  deriving DecidableEq, Repr

abbrev Program := List Instr

def Instr.port : Instr → Inlet
  | .inc side => (side,.inc)
  | .dec side _ => (side,.dec)

/-- Immutable instruction/port correspondence, matching CM2's
    fallthrough on INC and zero DEC, and jump on positive DEC.
    INC has no positive-lane wire. -/
def Instr.continuation (pc : Nat) (i : Instr) : Lane → Option Nat
  | .zero => some (pc+1)
  | .positive => match i with
    | .inc _ => none
    | .dec _ j => some j

def lookup : Program → Nat → Option Instr
  | [], _ => none
  | i :: _, 0 => some i
  | _ :: p, n+1 => lookup p n

theorem lookup_lt {p : Program} {pc : Nat} {i : Instr}
    (wired : lookup p pc = some i) : pc < p.length := by
  induction pc generalizing p with
  | zero => cases p <;> simp_all [lookup]
  | succ n ih =>
    cases p with
    | nil => simp [lookup] at wired
    | cons hd tl => have found := ih (p := tl) wired; simp; omega

/-- Addressing here identifies a location in a fixed physical itinerary,
    like indexing a table of wires; it does not compute with bank values. -/
def splitTag : Nat → List Nat → Option (List Nat × Nat × List Nat)
  | _, [] => none
  | 0, b :: bs => some ([],b,bs)
  | n+1, b :: bs => (splitTag n bs).map fun (left, here, right) => (b :: left, here, right)

def clearTags (width : Nat) : List Nat := List.replicate width (L.initial false)

theorem splitClear (pc width : Nat) (within : pc < width) :
    splitTag pc (clearTags width) =
      some (clearTags pc, L.initial false, clearTags (width - pc - 1)) := by
  induction pc generalizing width with
  | zero => cases width with
    | zero => omega
    | succ n => simp [clearTags,List.replicate_succ,splitTag]
  | succ pc ih => cases width with
    | zero => omega
    | succ n =>
      have below : pc < n := by omega
      have split := ih n below
      unfold clearTags at split
      simp [clearTags,List.replicate_succ,splitTag,split,Nat.succ_sub_succ_eq_sub]

inductive Stop where
  | halt | capacity (side : Side) | broken
  deriving DecidableEq, Repr

inductive State where
  | ready (pc : Nat) (banks : Banks) (tags : List Nat)
  | arming (pc : Nat) (banks : Banks) (left right : List Nat) (active : L.Config)
  | banking (which : Side) (idle : Parked) (tags : List Nat) (active : T.State)
  | selecting (banks : Banks) (active : S.Frame)
  | stopped (why : Stop) (banks : Banks) (tags : List Nat)
  deriving DecidableEq, Repr

def arrive (p : Program) (pc : Nat) (banks : Banks) (tags : List Nat) : State :=
  match lookup p pc with
  | none => .stopped .halt banks tags
  | some _ => .ready pc banks tags

def init (p : Program) (pc : Nat) (a b : List Bool) : State :=
  arrive p pc ⟨physical a,physical b⟩ (clearTags p.length)

def bankEntry (port : Inlet) (banks : Banks) (tags : List Nat) : State :=
  let (act,idle) := select port.1 banks
  let active : T.State := match port.2 with
    | .inc => .bank .inc (UMC.CounterLimbs.enter [] act.memory) act.tag
    | .dec => .latch (UMC.CounterTagged.Latch.enter .a) act.memory act.tag
  .banking port.1 idle tags active

def launchBank (p : Program) (pc : Nat) (banks : Banks)
    (left right : List Nat) (tag : L.Config) : State :=
  let tags := left ++ tag.bits :: right
  match lookup p pc with
  | none => .stopped .broken banks tags
  | some i => bankEntry i.port banks tags

def bankExit (which : Side) (idle : Parked) (tags : List Nat)
    (result : T.Output) (mem : Parked) : State :=
  let banks := replace which mem idle
  match result with
  | .overflow => .stopped (.capacity which) banks tags
  | .incremented | .zero => .selecting banks (S.enter .zero [] tags)
  | .decremented => .selecting banks (S.enter .positive [] tags)

def scanExit (p : Program) (banks : Banks) (result : S.Return) (tags : List Nat) : State :=
  match result with
  | .selected lane caller =>
    match (lookup p caller).bind (fun i => i.continuation caller lane) with
    | some next => arrive p next banks tags
    | none => .stopped .broken banks tags
  | _ => .stopped .broken banks tags

/-- One ideal transition. Cross-device connectors are counted explicitly
    as one transition; they never set a leaf. At a bank's capacity
    terminal the pending caller is retained, so that it is distinct
    from a reusable boundary or source halt. -/
def tick (p : Program) : State → Option State
  | .ready pc banks tags =>
    some (match splitTag pc tags with
          | some (left,here,right) => .arming pc banks left right (L.inlet .arm here)
          | none => .stopped .broken banks tags)
  | .arming pc banks left right active =>
    if active.pos == 68 then some (launchBank p pc banks left right active)
    else (L.tick active).map (.arming pc banks left right)
  | .banking which idle tags active =>
    match active with
    | .done out bits tag => some (bankExit which idle tags out ⟨bits,tag⟩)
    | _ => (T.tick active).map (.banking which idle tags)
  | .selecting banks cur =>
    match cur with
    | .done result tags => some (scanExit p banks result tags)
    | _ => (S.tick cur).map (.selecting banks)
  | .stopped _ _ _ => none

def run (p : Program) : Nat → State → Option State
  | 0, s => some s
  | n+1, s => (tick p s).bind (run p n)

theorem run_append (p : Program) (n m : Nat) (s : State) :
    run p (n+m) s = (run p n s).bind (run p m) := by
  induction n generalizing s with
  | zero => simp [run]
  | succ n ih =>
    rw [Nat.succ_add]
    cases h : tick p s with
    | none => simp [run,h]
    | some next => simpa [run,h] using ih next

theorem chain {p : Program} {n m : Nat} {s t u : State}
    (first : run p n s = some t) (later : run p m t = some u) :
    run p (n+m) s = some u := by
  rw [run_append,first]
  exact later


/-- Observation only: a new instruction inlet or genuine stop marks a
    public checkpoint. The physical-model tick is not gated by this
    observer. -/
def State.isCheckpoint : State → Bool
  | .ready .. | .stopped .. => true
  | _ => false

def quietTick (p : Program) (s : State) : Option State :=
  if s.isCheckpoint then none else tick p s

def interiorRun (p : Program) : Nat → State → Option State
  | 0, s => some s
  | n+1, s => (quietTick p s).bind (interiorRun p n)

def firstCheckpoint (p : Program) (interiorSteps : Nat) (s : State) : Option State :=
  (tick p s).bind (interiorRun p interiorSteps)

theorem interior_append (p : Program) (n m : Nat) (s : State) :
    interiorRun p (n+m) s = (interiorRun p n s).bind (interiorRun p m) := by
  induction n generalizing s with
  | zero => simp [interiorRun]
  | succ n ih =>
    rw [Nat.succ_add]
    cases h : quietTick p s with
    | none => simp [interiorRun,h]
    | some next => simpa [interiorRun,h] using ih next

theorem interior_chain {p : Program} {n m : Nat} {s t u : State}
    (first : interiorRun p n s = some t) (later : interiorRun p m t = some u) :
    interiorRun p (n+m) s = some u := by
  rw [interior_append,first]
  exact later

theorem realizes {p : Program} {n : Nat} {s t : State}
    (h : interiorRun p n s = some t) : run p n s = some t := by
  induction n generalizing s with
  | zero => exact h
  | succ n ih =>
    by_cases isPublic : s.isCheckpoint
    · simp [interiorRun,quietTick,isPublic] at h
    · cases move : tick p s with
      | none => simp [interiorRun,quietTick,isPublic,move] at h
      | some next =>
        simp [interiorRun,quietTick,isPublic,move] at h
        simpa [run,move] using ih h

theorem firstRealizes {p : Program} {n : Nat} {s t : State}
    (h : firstCheckpoint p n s = some t) : run p (n+1) s = some t := by
  cases move : tick p s with
  | none => simp [firstCheckpoint,move] at h
  | some next =>
    simp [firstCheckpoint,move] at h
    simpa [run,move] using realizes h

theorem liftArm (p : Program) (pc : Nat) (banks : Banks) (left right : List Nat)
    {n : Nat} {s t : L.Config} (walk : L.run n s = some t) :
    interiorRun p n (.arming pc banks left right s) = some (.arming pc banks left right t) := by
  induction n generalizing s with
  | zero => cases walk; rfl
  | succ n ih =>
    by_cases h : s.pos = 68
    · simp [L.run,UMC.CallerTag.run,UMC.CallerTag.tick,h] at walk
    · cases h2 : L.tick s with
      | none => simp [L.run,UMC.CallerTag.run,h2] at walk
      | some next =>
        simp [L.run,UMC.CallerTag.run,h2] at walk
        simpa [interiorRun,quietTick,State.isCheckpoint,tick,h,h2] using ih walk

theorem liftBank (p : Program) (side : Side) (idle : Parked) (tags : List Nat)
    {n : Nat} {s t : T.State} (walk : T.run n s = some t) :
    interiorRun p n (.banking side idle tags s) = some (.banking side idle tags t) := by
  induction n generalizing s with
  | zero => cases walk; rfl
  | succ n ih =>
    cases s with
    | done e b t => simp [T.run,T.tick] at walk
    | bank dir q tag =>
      cases h : T.tick (.bank dir q tag) with
      | none => simp [T.run,h] at walk
      | some next =>
        simp [T.run,h] at walk
        simpa [interiorRun,quietTick,State.isCheckpoint,tick,h] using ih walk
    | latch q b tag =>
      cases h : T.tick (.latch q b tag) with
      | none => simp [T.run,h] at walk
      | some next =>
        simp [T.run,h] at walk
        simpa [interiorRun,quietTick,State.isCheckpoint,tick,h] using ih walk

theorem liftScan (p : Program) (banks : Banks) {n : Nat} {s t : S.Frame}
    (walk : S.run n s = some t) :
    interiorRun p n (.selecting banks s) = some (.selecting banks t) := by
  induction n generalizing s with
  | zero => cases walk; rfl
  | succ n ih =>
    cases s with
    | done ret tags => simp [S.run,UMC.CallerScan.run,UMC.CallerScan.tick] at walk
    | visiting past q tail =>
      cases h : S.tick (.visiting past q tail) with
      | none => simp [S.run,UMC.CallerScan.run,h] at walk
      | some next =>
        simp [S.run,UMC.CallerScan.run,h] at walk
        simpa [interiorRun,quietTick,State.isCheckpoint,tick,h] using ih walk

end UMC.CM2Dispatch
