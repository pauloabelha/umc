import Std

/-!
# Bickford's marble-run construction (2014)

Reconstruction from the author's G4G11 post, not a transcription of the
unavailable complete netlist. The proof below covers a concrete local
double-switch implementation of the reported mark/erase cyclic n-switch.
No complexity-class or arbitrary-tape universality theorem is claimed.
-/

namespace PriorArt.Bickford

/-- Both mouths of a double switch branch on the same old bit and flip it. -/
inductive Mouth where
  | front | back
  deriving DecidableEq, Repr

def cross (m : Mouth) (b : Bool) : (Mouth × Bool) × Bool :=
  ((m, b), !b)

theorem cross_twice (m₁ m₂ : Mouth) (b : Bool) :
    (cross m₁ b).2 = !b ∧
    (cross m₂ (cross m₁ b).2).1 = (m₂, !b) ∧
    (cross m₂ (cross m₁ b).2).2 = b := by
  cases b <;> simp [cross]

/-- The read port visits a storage switch B and a helper Q twice each.
Both first-round branches of Q return to B. Second-round Q branches
exit on the rail labeled by the *new* B bit (complement of Q's inlet).
The helper starts and ends false. -/
def readReturn (b : Bool) : Bool × Bool × Bool :=
  let ((_, first), b₁) := cross .back b
  let (_, q₁) := cross (if first then .back else .front) false
  let ((_, second), b₂) := cross .back b₁
  let (_, q₂) := cross (if second then .back else .front) q₁
  (!second, b₂, q₂)

theorem readReturn_correct (b : Bool) : readReturn b = (b, b, false) := by
  cases b <;> decide

/-- Station stores four retained bits. Its tag is an observer-only
identifier; routing never inspects it. -/
structure Station where
  tag : Nat
  red : Bool := false
  blue : Bool := false
  phase : Bool := false
  helper : Bool := false
  deriving DecidableEq, Repr

/-- The ports name physical component entrances, not hidden registers. -/
inductive Port where
  | writeRed | writeBlue | phase | eraseRed | readBlue
  | readHelper (oldBlue : Bool)
  | exit (bit : Bool)
  deriving DecidableEq, Repr

/-- The head of the ring is the station currently occupied by the marble.
The tail remains in cyclic order. Rotating the list represents a wire
from this station to its immediate successor, not any search of memory. -/
structure Config where
  ring : List Station
  port : Port
  deriving DecidableEq, Repr

/-- Every step crosses exactly one ideal double switch. An exit is
absorbing; an empty ring is an inadmissible configuration. -/
def step (c : Config) : Config :=
  match c.ring with
  | [] => c
  | s :: tail =>
    match c.port with
    | .writeRed =>
      ⟨{s with red := !s.red} :: tail, if s.red then .phase else .writeBlue⟩
    | .writeBlue =>
      ⟨tail ++ [{s with blue := !s.blue}], .writeRed⟩
    | .phase =>
      let s' := {s with phase := !s.phase}
      if s.phase then ⟨s' :: tail, .readBlue⟩
      else ⟨tail ++ [s'], .eraseRed⟩
    | .eraseRed =>
      let s' := {s with red := !s.red}
      if s.red then ⟨tail ++ [s'], .eraseRed⟩
      else ⟨s' :: tail, .writeRed⟩
    | .readBlue =>
      ⟨{s with blue := !s.blue} :: tail, .readHelper s.blue⟩
    | .readHelper b =>
      ⟨{s with helper := !s.helper} :: tail,
        if s.helper then .exit (!b) else .readBlue⟩
    | .exit _ => c

def run : Nat → Config → Config
  | 0, c => c
  | n+1, c => run n (step c)

theorem run_add (a b : Nat) (c : Config) :
    run (a + b) c = run b (run a c) := by
  induction a generalizing c with
  | zero => simp [run]
  | succ a ih =>
    rw [Nat.succ_add, run, run, ih]

def clean (b : Bool) (id : Nat) : Station := ⟨id, false, b, false, false⟩
def marked (b : Bool) (id : Nat) : Station := ⟨id, true, !b, false, false⟩

/-- One write station: mark visit and flip its blue bit, then take the
only possible forward wire. No caller identity is passed on that wire. -/
theorem write_station (b : Bool) (id : Nat) (tail : List Station) :
    run 2 ⟨clean b id :: tail, .writeRed⟩ =
      ⟨tail ++ [marked b id], .writeRed⟩ := by
  rfl

/-- First pass visits each station once, preserving arbitrary station IDs. -/
theorem write_pass (b : Bool) (ids : List Nat) (done : List Station) :
    run (2 * ids.length) ⟨ids.map (clean b) ++ done, .writeRed⟩ =
      ⟨done ++ ids.map (marked b), .writeRed⟩ := by
  induction ids generalizing done with
  | nil => simp [run]
  | cons id ids ih =>
    simp only [List.length_cons, List.map_cons, List.cons_append]
    rw [show 2 * (ids.length + 1) = 2 + 2 * ids.length by omega,
        run_add, write_station]
    rw [List.append_assoc, ih]
    simp [List.append_assoc]

/-- During erase, a previously marked red bit is cleared without touching
blue, before continuing by the successor's erase inlet. -/
theorem erase_station (b : Bool) (id : Nat) (tail : List Station) :
    step ⟨marked b id :: tail, .eraseRed⟩ =
      ⟨tail ++ [clean (!b) id], .eraseRed⟩ := by
  rfl

theorem erase_pass (b : Bool) (ids : List Nat) (done : List Station) :
    run ids.length ⟨ids.map (marked b) ++ done, .eraseRed⟩ =
      ⟨done ++ ids.map (clean (!b)), .eraseRed⟩ := by
  induction ids generalizing done with
  | nil => simp [run]
  | cons id ids ih =>
    simp only [List.length_cons, List.map_cons, List.cons_append, run]
    rw [erase_station, List.append_assoc, ih]
    simp [List.append_assoc]

/-- The original caller is detected by its old red mark. Its phase bit
records that the erase loop is active until the marble returns. -/
theorem beginErase (b : Bool) (id : Nat) (tail : List Station) :
    run 2 ⟨marked b id :: tail, .writeRed⟩ =
      ⟨tail ++ [⟨id, false, !b, true, false⟩], .eraseRed⟩ := by
  rfl

/-- On reaching the first cleared marker, erase follows the write inlet
once to restore the marker, reset the phase, and read B nondestructively.
The result is the new blue value. -/
theorem finishErase (b : Bool) (id : Nat) (tail : List Station) :
    run 7 ⟨⟨id, false, !b, true, false⟩ :: tail, .eraseRed⟩ =
      ⟨clean (!b) id :: tail, .exit (!b)⟩ := by
  cases b <;> rfl

/-- Complete cyclic n-switch, for every positive n (caller :: rest).
All blue bits flip, all auxiliary bits reset, exact original station
is recovered, and the exiting rail reports the new bit.
The 3n+8 primitive crossings count the original station once; proof
does not postulate an oracle for the return address. -/
theorem nSwitch (b : Bool) (caller : Nat) (rest : List Nat) :
    run (3 * (rest.length + 1) + 8)
      ⟨(caller :: rest).map (clean b), .writeRed⟩ =
    ⟨(caller :: rest).map (clean (!b)), .exit (!b)⟩ := by
  rw [show 3 * (rest.length + 1) + 8 =
        2 * (caller :: rest).length + (2 + (rest.length + 7)) by
          simp <;> omega]
  rw [run_add]
  have h := write_pass b (caller :: rest) []
  simp only [List.append_nil, List.nil_append] at h
  rw [h, run_add]
  simp only [List.map_cons]
  rw [beginErase, run_add, erase_pass]
  simp only [List.singleton_append]
  rw [finishErase]

/-- Exact predecessor checkpoint; enough to establish no earlier exit
since exits are absorbing. -/
theorem finishErase_beforeExit (b : Bool) (id : Nat) (tail : List Station) :
    run 6 ⟨⟨id, false, !b, true, false⟩ :: tail, .eraseRed⟩ =
      ⟨{(clean (!b) id) with helper := true} :: tail, .readHelper b⟩ := by
  cases b <;> rfl

theorem nSwitch_beforeExit (b : Bool) (caller : Nat) (rest : List Nat) :
    run (3 * (rest.length + 1) + 7)
      ⟨(caller :: rest).map (clean b), .writeRed⟩ =
    ⟨{(clean (!b) caller) with helper := true} :: rest.map (clean (!b)),
      .readHelper b⟩ := by
  rw [show 3 * (rest.length + 1) + 7 =
        2 * (caller :: rest).length + (2 + (rest.length + 6)) by
          simp <;> omega]
  rw [run_add]
  have h := write_pass b (caller :: rest) []
  simp only [List.append_nil, List.nil_append] at h
  rw [h, run_add]
  simp only [List.map_cons]
  rw [beginErase, run_add, erase_pass]
  simp only [List.singleton_append]
  rw [finishErase_beforeExit]

theorem exit_absorbing (ring : List Station) (b : Bool) (n : Nat) :
    run n ⟨ring, .exit b⟩ = ⟨ring, .exit b⟩ := by
  induction n with
  | zero => rfl
  | succ n ih => cases ring <;> simpa [run, step] using ih

/-- Source-described caller search, separately reconstructed at primitive
level. Each marker contains M and H (both double switches). Tags label
observable positions and cannot affect branching. -/
structure Marker where
  tag : Nat
  marked : Bool := false
  helper : Bool := false
  deriving DecidableEq, Repr

inductive ScanPort where
  | mark | functionEntry | read | helperFalse | helperTrue | found
  deriving DecidableEq, Repr

/-- The zipper tracks a physical cursor on a linear array of markers;
the visited is purely observational and is not consulted by transitions.
The functionEntry output is the shared function input. The found output
is at the current marker, so no numerical caller address is computed. -/
structure ScanConfig where
  passed : List Marker
  current : List Marker
  port : ScanPort
  deriving DecidableEq, Repr

def scanStep (c : ScanConfig) : ScanConfig :=
  match c.current with
  | [] => c
  | m :: tail =>
    match c.port with
    | .mark =>
      ⟨c.passed, {m with marked := !m.marked} :: tail, .functionEntry⟩
    | .read =>
      ⟨c.passed, {m with marked := !m.marked} :: tail,
        if m.marked then .helperTrue else .helperFalse⟩
    | .helperFalse =>
      ⟨c.passed, {m with helper := !m.helper} :: tail,
        if m.helper then .found else .read⟩
    | .helperTrue =>
      let m' := {m with helper := !m.helper}
      if m.helper then ⟨c.passed ++ [m'], tail, .read⟩
      else ⟨c.passed, m' :: tail, .helperFalse⟩
    | _ => c

def scanRun : Nat → ScanConfig → ScanConfig
  | 0, c => c
  | n+1, c => scanRun n (scanStep c)

theorem scanRun_add (a b : Nat) (c : ScanConfig) :
    scanRun (a + b) c = scanRun b (scanRun a c) := by
  induction a generalizing c with
  | zero => simp [scanRun]
  | succ a ih => rw [Nat.succ_add, scanRun, scanRun, ih]

def blank (id : Nat) : Marker := ⟨id, false, false⟩
def selected (id : Nat) : Marker := ⟨id, true, false⟩

/-- A call records its identity in the chosen physical station. Both
outputs of its mark entrance go to the shared function entrance. -/
theorem markCaller (id : Nat) (visited suffix : List Marker) :
    scanStep ⟨visited, blank id :: suffix, .mark⟩ =
      ⟨visited, selected id :: suffix, .functionEntry⟩ := rfl

/-- False marker: destructive read followed by restoration, then proceed
to the next station. Helper H is restored as well. -/
theorem skipBlank (id : Nat) (visited suffix : List Marker) :
    scanRun 4 ⟨visited, blank id :: suffix, .read⟩ =
      ⟨visited ++ [blank id], suffix, .read⟩ := rfl

/-- True marker: clear it and exit locally, restoring H. -/
theorem findCaller (id : Nat) (visited suffix : List Marker) :
    scanRun 3 ⟨visited, selected id :: suffix, .read⟩ =
      ⟨visited, blank id :: suffix, .found⟩ := rfl

theorem skipPrefix (ids : List Nat) (visited suffix : List Marker) :
    scanRun (4 * ids.length) ⟨visited, ids.map blank ++ suffix, .read⟩ =
      ⟨visited ++ ids.map blank, suffix, .read⟩ := by
  induction ids generalizing visited with
  | nil => simp [scanRun]
  | cons id ids ih =>
    simp only [List.length_cons, List.map_cons, List.cons_append]
    rw [show 4 * (ids.length + 1) = 4 + 4 * ids.length by omega,
      scanRun_add, skipBlank, ih]
    simp [List.append_assoc]

/-- Single-call return search: after the shared function returns to the
start of this physically ordered array, it finds exactly the marker
placed by that call. No caller index survives in the control token.
All traversed marker bits end clean; untraversed suffix is untouched. -/
theorem callerSearch (before after : List Nat) (caller : Nat) :
    scanRun (4 * before.length + 3)
      ⟨[], before.map blank ++ selected caller :: after.map blank, .read⟩ =
    ⟨before.map blank, blank caller :: after.map blank, .found⟩ := by
  rw [scanRun_add, skipPrefix]
  simp only [List.nil_append]
  exact findCaller caller _ _

#print axioms cross_twice
#print axioms readReturn_correct
#print axioms nSwitch
#print axioms nSwitch_beforeExit
#print axioms exit_absorbing
#print axioms callerSearch

end PriorArt.Bickford
