import Bickford

/-!
# A tape-cell completion of Bickford's native double-switch basis

Independently reconstructed missing layer, NOT the original 2014 netlist.
A cyclic n-switch gives a shared retained bit with many separately
identifiable exits. Two visits suffice to implement arbitrary binary
write and branch rules; fixed wires preserve which restoration entry was
selected. All primitive visits are Bickford.step.
-/

namespace PriorArt.BickfordRefinement
open PriorArt.Bickford

/-- Rotate a cyclic list to a named station. This is representation-level
cursor relocation by an output-to-inlet wire, not a modeled search
performed by the marble. It does not create or change station state. -/
def anchorBy {α : Type} (key : Nat) (tag : α → Nat) :
    List α → List α → List α
  | seen, [] => seen
  | seen, x :: xs =>
    if tag x = key then (x :: xs) ++ seen
    else anchorBy key tag (seen ++ [x]) xs

def anchor (key : Nat) (xs : List Nat) : List Nat :=
  anchorBy key id [] xs

theorem anchorBy_map {α β : Type} (key : Nat) (tag : α → Nat)
    (f : α → β) (tag' : β → Nat) (ht : ∀ x, tag' (f x) = tag x)
    (seen xs : List α) :
    anchorBy key tag' (seen.map f) (xs.map f) =
      (anchorBy key tag seen xs).map f := by
  induction xs generalizing seen with
  | nil => rfl
  | cons x xs ih =>
    simp only [List.map_cons, anchorBy, ht]
    split
    · simp
    · simpa [List.map_append] using ih (seen ++ [x])

/-- Rotation preserves the physical sites and their actual local states. -/
theorem anchorBy_perm {α : Type} (key : Nat) (tag : α → Nat)
    (seen xs : List α) :
    (anchorBy key tag seen xs).Perm (seen ++ xs) := by
  induction xs generalizing seen with
  | nil => simp [anchorBy]
  | cons x xs ih =>
    simp only [anchorBy]
    split
    · exact List.perm_append_comm
    · simpa [List.append_assoc] using ih (seen ++ [x])

/-- Stronger than permutation: reanchoring is just a cyclic rotation,
so it preserves every fixed successor relation of the installed ring. -/
theorem anchorBy_rotation {α : Type} (key : Nat) (tag : α → Nat)
    (seen xs : List α) :
    ∃ left right, seen ++ xs = left ++ right ∧
      anchorBy key tag seen xs = right ++ left := by
  induction xs generalizing seen with
  | nil => exact ⟨seen, [], rfl, rfl⟩
  | cons x xs ih =>
    simp only [anchorBy]
    split
    · exact ⟨seen, x :: xs, rfl, rfl⟩
    · obtain ⟨left,right,original,rotation⟩ := ih (seen ++ [x])
      exact ⟨left,right,by simpa [List.append_assoc] using original,rotation⟩

/-- The static ordinal of an inlet in a known cyclic station order.
Only immutable site labels occur in this expression. -/
def staticOffset (key : Nat) (tag : α → Nat) (xs : List α) : Nat :=
  (xs.map tag).findIdx (fun x => x == key)

/-- The implementation's lookup is exactly rotation by a static ordinal.
The offset can therefore be compiled into the fixed wire; no dynamic
search of bits or computation by the marble is required. -/
theorem anchorBy_offset {α : Type} (key : Nat) (tag : α → Nat)
    (seen xs : List α) :
    anchorBy key tag seen xs =
      xs.drop (staticOffset key tag xs) ++ seen ++
        xs.take (staticOffset key tag xs) := by
  induction xs generalizing seen with
  | nil => simp [anchorBy, staticOffset]
  | cons x xs ih =>
    by_cases h : tag x = key
    · have hk : staticOffset key tag (x :: xs) = 0 := by
        simp [staticOffset, List.findIdx_cons, h]
      rw [hk, anchorBy, if_pos h]
      simp
    · have hb : (tag x == key) = false := by simp [h]
      have hk : staticOffset key tag (x :: xs) = staticOffset key tag xs + 1 := by
        simp [staticOffset, List.findIdx_cons, hb]
      rw [hk, anchorBy, if_neg h, ih, List.drop_succ_cons, List.take_succ_cons]
      simp [List.append_assoc]

/-- Any two states of the same installed ring have the same wire
destination ordinal. No mutable switch bit can influence reanchoring. -/
theorem staticOffset_stateIndependent (key : Nat) (a b : List Station)
    (tags : a.map Station.tag = b.map Station.tag) :
    staticOffset key Station.tag a = staticOffset key Station.tag b := by
  unfold staticOffset
  rw [tags]

/-- A native primitive step never rewrites any station tag. Its only
possible cursor movements are staying put or taking the installed
successor wire. -/
theorem native_tags (s : Station) (tail : List Station) (port : Port) :
    ((step ⟨s :: tail, port⟩).ring.map Station.tag =
      s.tag :: tail.map Station.tag) ∨
    ((step ⟨s :: tail, port⟩).ring.map Station.tag =
      tail.map Station.tag ++ [s.tag]) := by
  cases port with
  | writeRed => left; rfl
  | writeBlue => right; simp [step]
  | phase =>
    cases h : s.phase
    · right; simp [step,h]
    · left; simp [step,h]
  | eraseRed =>
    cases h : s.red
    · left; simp [step,h]
    · right; simp [step,h]
  | readBlue => left; rfl
  | readHelper b => left; rfl
  | exit b => left; rfl

theorem anchor_head (key : Nat) (seen xs : List Nat) (h : key ∈ xs) :
    ∃ rest, anchorBy key id seen xs = key :: rest := by
  induction xs generalizing seen with
  | nil => simp at h
  | cons x xs ih =>
    simp only [List.mem_cons] at h
    simp only [anchorBy, id_eq]
    split <;> rename_i e
    · subst x
      exact ⟨xs ++ seen, rfl⟩
    · exact ih (seen ++ [x]) (h.resolve_left (Ne.symm e))

/-- Numbered mouths: one read mouth per state, plus distinct restoration
mouths for every (state, old bit). -/
inductive Door (n : Nat) where
  | read (q : Fin n)
  | restore (q : Fin n) (old : Bool)
  deriving DecidableEq, Repr

def bitNat (b : Bool) : Nat := if b then 1 else 0

def doorId {n : Nat} : Door n → Nat
  | .read q => q.val
  | .restore q b => n + 2*q.val + bitNat b

theorem doorId_bound (d : Door n) : doorId d < 3*n := by
  cases d with
  | read q => have h := q.isLt; simp [doorId]; omega
  | restore q b =>
    have h := q.isLt
    cases b <;> simp [doorId, bitNat] <;> omega

def decodeDoor (n i : Nat) : Option (Door n) :=
  if h : i < n then some (.read ⟨i,h⟩)
  else if h' : i < 3*n then
    some (.restore ⟨(i-n)/2, by omega⟩ ((i-n)%2 == 1))
  else none

@[simp] theorem decodeDoor_id (d : Door n) :
    decodeDoor n (doorId d) = some d := by
  cases d with
  | read q => simp [decodeDoor, doorId, q.isLt]
  | restore q b =>
    have bound := q.isLt
    have low : ¬ doorId (Door.restore q b) < n := by simp [doorId]; omega
    have high := doorId_bound (Door.restore q b)
    rw [decodeDoor, dif_neg low, dif_pos high]
    congr 2
    · apply Fin.ext
      cases b <;> simp [doorId, bitNat] <;> omega
    · cases b <;> simp [doorId, bitNat] <;> omega

inductive Destination (n : Nat) where
  | halt | left (q : Fin n) | right (q : Fin n)
  deriving DecidableEq, Repr

structure Rule (n : Nat) where
  write : Bool
  next : Destination n
  deriving DecidableEq, Repr

inductive Wire (n : Nat) where
  | finish (out : Destination n)
  | reenter (d : Door n)
  deriving DecidableEq, Repr

/-- Static output wiring compiled from a binary transition table.
No retained bit is consulted here: old = !new is inferred from the
physical exit rail of the first n-switch traversal. A restoration
mouth's two exits have the same fixed destination. -/
def wire (table : Fin n → Bool → Rule n) (d : Door n) (new : Bool) : Wire n :=
  match d with
  | .read q =>
    let r := table q (!new)
    if r.write = new then .finish r.next else .reenter (.restore q (!new))
  | .restore q old => .finish (table q old).next

def follow (table : Fin n → Bool → Rule n) (c : Config) : Option (Wire n) :=
  match c.ring, c.port with
  | s :: _, .exit b => (decodeDoor n s.tag).map (fun d => wire table d b)
  | _, _ => none

def tau (n : Nat) : Nat := 9*n+8

def initial (ids : List Nat) (d : Door n) (b : Bool) : Config :=
  ⟨(anchor (doorId d) ids).map (clean b), .writeRed⟩

/-- Change only the observer's cursor at a fixed reentry wire; all actual
station records are moved unchanged. -/
def reenter (d : Door n) (c : Config) : Config :=
  ⟨anchorBy (doorId d) Station.tag [] c.ring, .writeRed⟩

structure Complete (n : Nat) where
  outlet : Destination n
  stations : List Station
  visits : Nat
  deriving Repr

/-- Each call evaluates actual primitive crossings, using the known
exact length tau. Two ring exits are possible. An unexpected exit or
second restoration request is rejected, not repaired. -/
def execute (table : Fin n → Bool → Rule n) (start : Config) :
    Option (Complete n) :=
  let first := run (tau n) start
  match follow table first with
  | some (.finish out) => some ⟨out, first.ring, tau n⟩
  | some (.reenter d) =>
    let second := run (tau n) (reenter d first)
    match follow table second with
    | some (.finish out) => some ⟨out, second.ring, 2*tau n⟩
    | _ => none
  | none => none

/-- Full physical transaction of one n-switch entry (the ring contains
the fixed compiler's 3n stations). Returned list has exactly the same
cyclic order, now with all blue bits flipped. -/
theorem oneVisit (n : Nat) (d : Door n) (b : Bool) (ids : List Nat)
    (len : ids.length = 3*n) (mem : doorId d ∈ ids) :
    run (tau n) (initial ids d b) =
      ⟨(anchor (doorId d) ids).map (clean (!b)), .exit (!b)⟩ := by
  obtain ⟨rest,h⟩ := anchor_head (doorId d) [] ids mem
  have count := (anchorBy_perm (doorId d) id [] ids).length_eq
  rw [h] at count
  simp at count
  have size : tau n = 3*(rest.length+1)+8 := by
    unfold tau
    omega
  simp only [initial, anchor, h]
  rw [size]
  exact nSwitch b (doorId d) rest

/-- The preceding primitive visit is still internal. Therefore using
tau as the evaluator budget does not mask an earlier exit on any
correctly initialized ring. -/
theorem oneVisit_notEarlier (n : Nat) (d : Door n) (b : Bool) (ids : List Nat)
    (len : ids.length = 3*n) (mem : doorId d ∈ ids) (k : Nat) (lt : k < tau n) :
    ∀ rail, (run k (initial ids d b)).port ≠ .exit rail := by
  obtain ⟨rest,h⟩ := anchor_head (doorId d) [] ids mem
  have count := (anchorBy_perm (doorId d) id [] ids).length_eq
  rw [h] at count
  simp at count
  have bound : k ≤ 3*(rest.length+1)+7 := by unfold tau at lt; omega
  have last := nSwitch_beforeExit b (doorId d) rest
  have start : initial ids d b = ⟨(doorId d :: rest).map (clean b), .writeRed⟩ := by
    simp [initial,anchor,h]
  rw [←start] at last
  intro rail early
  cases eq : run k (initial ids d b) with
  | mk ring port =>
    rw [eq] at early
    change port = .exit rail at early
    subst port
    have decomposition : 3*(rest.length+1)+7 =
      k + (3*(rest.length+1)+7-k) := by omega
    rw [decomposition,run_add,eq,exit_absorbing] at last
    cases last

theorem followVisit (table : Fin n → Bool → Rule n) (d : Door n)
    (b : Bool) (ids : List Nat) (mem : doorId d ∈ ids) :
    follow table ⟨(anchor (doorId d) ids).map (clean b), .exit b⟩ =
      some (wire table d b) := by
  obtain ⟨rest,h⟩ := anchor_head (doorId d) [] ids mem
  simp [anchor, h, follow, clean]

theorem reenterVisit (d : Door n) (b : Bool) (ids : List Nat) :
    reenter d ⟨ids.map (clean b), .exit b⟩ = initial ids d b := by
  unfold reenter initial anchor
  have h := anchorBy_map (doorId d) id (clean b) Station.tag
    (fun _ => rfl) [] ids
  simp only [List.map_nil] at h
  rw [h]

/-- For any fixed cyclic arrangement of the 3n numbered mouths,
the primitive evaluator implements every binary write/branch table
entry. All auxiliary bits are clear at the exit and the retained site
records represent the new bit on exactly the original physical sites. -/
theorem cell_correct_any (table : Fin n → Bool → Rule n) (q : Fin n) (b : Bool)
    (order : List Nat) (valid : order.Perm (List.range (3*n))) :
    ∃ (result : Complete n) (ids' : List Nat), execute table (initial order (.read q) b) = some result ∧
      result.outlet = (table q b).next ∧
      ids'.Perm order ∧
      result.stations = ids'.map (clean (table q b).write) ∧
      result.visits = if (table q b).write = !b then tau n else 2*tau n := by
  have mem : doorId (Door.read q) ∈ order :=
    valid.mem_iff.mpr (List.mem_range.mpr (doorId_bound (.read q)))
  have len : order.length = 3*n := valid.length_eq.trans List.length_range
  let ids := anchor (doorId (Door.read q)) order
  have per : ids.Perm order := by
    simpa [ids, anchor] using anchorBy_perm (doorId (Door.read q)) id [] order
  have len' : ids.length = 3*n := per.length_eq.trans len
  have h₁ := oneVisit n (.read q) b _ len mem
  have hwire := followVisit table (.read q) (!b) _ mem
  by_cases w : (table q b).write = !b
  · simp only [execute, h₁, hwire, wire, Bool.not_not, if_pos w]
    refine ⟨_, ids, rfl, rfl, per, ?_, rfl⟩
    rw [w]
  · let d : Door n := .restore q b
    have mem' : doorId d ∈ ids :=
      (per.trans valid).mem_iff.mpr (List.mem_range.mpr (doorId_bound d))
    have restore := oneVisit n d (!b) ids len' mem'
    have done := followVisit table d b ids mem'
    simp only [Bool.not_not] at restore
    have wb : (table q b).write = b := by
      cases b
      case false => cases h : (table q false).write <;> simp_all
      case true => cases h : (table q true).write <;> simp_all
    simp only [execute, h₁, hwire, wire, Bool.not_not, if_neg w]
    rw [reenterVisit, restore, done]
    simp only [wire, d]
    have per' : (anchor (doorId d) ids).Perm ids := by
      simpa [anchor] using anchorBy_perm (doorId d) id [] ids
    refine ⟨_, anchor (doorId d) ids, rfl, rfl, per'.trans per, ?_, rfl⟩
    rw [wb]

theorem cell_correct (table : Fin n → Bool → Rule n) (q : Fin n) (b : Bool) :
    ∃ result, execute table (initial (List.range (3*n)) (.read q) b) = some result ∧
      result.outlet = (table q b).next ∧
      result.stations.Perm ((List.range (3*n)).map (clean (table q b).write)) ∧
      result.visits = if (table q b).write = !b then tau n else 2*tau n := by
  obtain ⟨res, ids, exec, out, per, contents, visits⟩ :=
    cell_correct_any table q b _ (List.Perm.refl _)
  exact ⟨res,exec,out,contents ▸ per.map _,visits⟩

/-- Reanchor an existing physical list; used by a board input wire. -/
def enterFrom (d : Door n) (stations : List Station) : Config :=
  ⟨anchorBy (doorId d) Station.tag [] stations, .writeRed⟩

theorem enterFrom_clean (d : Door n) (b : Bool) (ids : List Nat) :
    enterFrom d (ids.map (clean b)) = initial ids d b := by
  exact reenterVisit d b ids

/-- Physical head control is a position and a state-specific inlet, or
a genuine external halt/capacity port. A capacity port preserves the
last valid head address and requested direction for diagnosis. -/
inductive Control (n width : Nat) where
  | running (head : Fin width) (q : Fin n)
  | halted (head : Fin width)
  | exhausted (head : Fin width) (requested : Destination n)
  deriving DecidableEq, Repr

def nextControl (head : Fin width) (out : Destination n) : Control n width :=
  match out with
  | .halt => .halted head
  | .left q =>
    if h : 0 < head.val then .running ⟨head.val-1, by omega⟩ q
    else .exhausted head (.left q)
  | .right q =>
    if h : head.val+1 < width then .running ⟨head.val+1,h⟩ q
    else .exhausted head (.right q)

/-- A finite source tape; instruction-table entries are independent of
how their physical circuits are realized. -/
structure Tape (n width : Nat) where
  control : Control n width
  tape : Fin width → Bool

/-- All actual double-switch bits of every bounded tape cell. The
representation does not store a separate logical tape or source state. -/
structure Board (n width : Nat) where
  control : Control n width
  rings : Fin width → List Station

def overwrite (f : Fin width → α) (i : Fin width) (value : α) :
    Fin width → α := fun j => if j = i then value else f j

def tapeStep (table : Fin n → Bool → Rule n) (s : Tape n width) :
    Option (Tape n width) :=
  match s.control with
  | .running i q =>
    let rule := table q (s.tape i)
    some ⟨nextControl i rule.next, overwrite s.tape i rule.write⟩
  | _ => none

/-- One completed cell transaction, using its actual switches. Only the
visited ring can change. The output is wired to a state-specific
entrance of the adjacent cell, or an external terminal. No call to
tapeStep and no logical bit stored alongside the actual records. -/
def boardStep (table : Fin n → Bool → Rule n) (s : Board n width) :
    Option (Board n width) :=
  match s.control with
  | .running i q => do
    let result ← execute table (enterFrom (.read q) (s.rings i))
    return ⟨nextControl i result.outlet, overwrite s.rings i result.stations⟩
  | _ => none

/-- Ready board state realizes the logical tape. Each cell has exactly
3n numbered mouths (one station record per physical station) with
four bits each, plus its fixed static ring wiring. -/
def Related (a : Tape n width) (b : Board n width) : Prop :=
  a.control = b.control ∧ ∀ i, ∃ order : List Nat,
    order.Perm (List.range (3*n)) ∧ b.rings i = order.map (clean (a.tape i))

def compile (a : Tape n width) : Board n width :=
  ⟨a.control, fun i => (List.range (3*n)).map (clean (a.tape i))⟩

theorem compile_related (a : Tape n width) : Related a (compile a) :=
  ⟨rfl, fun _ => ⟨_, List.Perm.refl _, rfl⟩⟩

/-- Exact finite-tape source-step simulation, including capacity and halt
exits. The proof never postulates the cell contract: cell_correct_any
derives it from native double-switch crossings. -/
theorem board_correct (table : Fin n → Bool → Rule n)
    (a : Tape n width) (b : Board n width) (related : Related a b) :
    match tapeStep table a, boardStep table b with
    | some a', some b' => Related a' b'
    | none, none => True
    | _, _ => False := by
  rcases a with ⟨ac, bits⟩
  rcases b with ⟨bc, rings⟩
  obtain ⟨eq, mem⟩ := related
  change ac = bc at eq
  subst bc
  cases ac with
  | halted i => trivial
  | exhausted i destination => trivial
  | running i q =>
    obtain ⟨order,valid,stored⟩ := mem i
    change rings i = order.map (clean (bits i)) at stored
    obtain ⟨result,ids',exec,out,per,contents,_⟩ :=
      cell_correct_any table q (bits i) order valid
    simp only [tapeStep, boardStep, stored, enterFrom_clean, exec]
    constructor
    · change nextControl i (table q (bits i)).next = nextControl i result.outlet
      rw [out]
    · intro j
      change ∃ ids : List Nat, ids.Perm (List.range (3*n)) ∧
        overwrite rings i result.stations j =
          ids.map (clean (overwrite bits i (table q (bits i)).write j))
      by_cases same : j = i
      · subst j
        exact ⟨ids',per.trans valid,by simpa [overwrite] using contents⟩
      · obtain ⟨ids,valid',memory⟩ := mem j
        exact ⟨ids,valid',by simpa [overwrite,same] using memory⟩

/-- Generic iteration counts completed cell transactions, not primitive
crossings. Every active cell transaction consumes between tau and 2 tau
primitive crossings; the static return-travel time is not counted. -/
def replay (step : α → Option α) : Nat → α → Option α
  | 0, a => some a
  | k+1, a => (step a).bind (replay step k)

theorem board_prefix (table : Fin n → Bool → Rule n) (k : Nat)
    (a : Tape n width) (b : Board n width) (rel : Related a b) :
    match replay (tapeStep table) k a, replay (boardStep table) k b with
    | some a', some b' => Related a' b'
    | none, none => True
    | _, _ => False := by
  induction k generalizing a b with
  | zero => exact rel
  | succ k ih =>
    have localCorrect := board_correct table a b rel
    cases h : tapeStep table a <;> cases e : boardStep table b <;>
      rw [h,e] at localCorrect
    · simp [replay,h,e]
    · contradiction
    · contradiction
    · rename_i a' b'
      simpa [replay,h,e] using ih a' b' localCorrect

/-- At a ready checkpoint all blue switches in a cell agree.
Readout is an observer, not a route decision. -/
def readCell (b : Board n width) (i : Fin width) : Option Bool :=
  (b.rings i).head?.map Station.blue

theorem readCell_correct (positive : 0 < n) (a : Tape n width)
    (b : Board n width) (rel : Related a b) (i : Fin width) :
    readCell b i = some (a.tape i) := by
  obtain ⟨order, valid, eq⟩ := rel.2 i
  rcases order with _ | ⟨head, tail⟩
  · have h := valid.length_eq
    simp at h
    omega
  · simp [readCell,eq,clean]

theorem board_prefix_forward (table : Fin n → Bool → Rule n)
    (k : Nat) (a a' : Tape n width) (b : Board n width)
    (rel : Related a b) (path : replay (tapeStep table) k a = some a') :
    ∃ b', replay (boardStep table) k b = some b' ∧ Related a' b' := by
  have h := board_prefix table k a b rel
  rw [path] at h
  cases e : replay (boardStep table) k b with
  | none => rw [e] at h; contradiction
  | some b' => rw [e] at h; exact ⟨b',rfl,h⟩

theorem board_prefix_reflect (table : Fin n → Bool → Rule n)
    (k : Nat) (a : Tape n width) (b b' : Board n width)
    (rel : Related a b) (path : replay (boardStep table) k b = some b') :
    ∃ a', replay (tapeStep table) k a = some a' ∧ Related a' b' := by
  have h := board_prefix table k a b rel
  rw [path] at h
  cases e : replay (tapeStep table) k a with
  | none => rw [e] at h; contradiction
  | some a' => rw [e] at h; exact ⟨a',rfl,h⟩

/-- True halt equivalence at a requested completed-cell checkpoint.
A capacity exit is explicitly not a true halt. The original input/
program are not precomputed in the encoding. -/
theorem haltAt_iff (table : Fin n → Bool → Rule n)
    (k : Nat) (a : Tape n width) (head : Fin width) :
    (∃ a', replay (tapeStep table) k a = some a' ∧ a'.control = .halted head) ↔
    (∃ b', replay (boardStep table) k (compile a) = some b' ∧ b'.control = .halted head) := by
  constructor
  · rintro ⟨a',path,halt⟩
    obtain ⟨b',actual,rel⟩ :=
      board_prefix_forward table k a a' (compile a) (compile_related a) path
    exact ⟨b',actual,rel.1.symm.trans halt⟩
  · rintro ⟨b',path,halt⟩
    obtain ⟨a',source,rel⟩ :=
      board_prefix_reflect table k a (compile a) b' (compile_related a) path
    exact ⟨a',source,rel.1.trans halt⟩

theorem capacityAt_iff (table : Fin n → Bool → Rule n)
    (k : Nat) (a : Tape n width) (head : Fin width) (request : Destination n) :
    (∃ a', replay (tapeStep table) k a = some a' ∧ a'.control = .exhausted head request) ↔
    (∃ b', replay (boardStep table) k (compile a) = some b' ∧ b'.control = .exhausted head request) := by
  constructor
  · rintro ⟨a',path,capacity⟩
    obtain ⟨b',actual,rel⟩ :=
      board_prefix_forward table k a a' (compile a) (compile_related a) path
    exact ⟨b',actual,rel.1.symm.trans capacity⟩
  · rintro ⟨b',path,capacity⟩
    obtain ⟨a',source,rel⟩ :=
      board_prefix_reflect table k a (compile a) b' (compile_related a) path
    exact ⟨a',source,rel.1.trans capacity⟩

/-- A successful finite target trace has a source trace with identical
terminal control and complete decoded memory. This includes writes on
the transition that halts or encounters a capacity terminal. -/
theorem finite_readout (table : Fin n → Bool → Rule n) (positive : 0 < n)
    (k : Nat) (a : Tape n width) (b' : Board n width)
    (path : replay (boardStep table) k (compile a) = some b') :
    ∃ a', replay (tapeStep table) k a = some a' ∧
      a'.control = b'.control ∧ ∀ i, readCell b' i = some (a'.tape i) := by
  obtain ⟨a',source,rel⟩ :=
    board_prefix_reflect table k a (compile a) b' (compile_related a) path
  exact ⟨a',source,rel.1,readCell_correct positive a' b' rel⟩

/-- Per-cell retained-double-switch site count; each station has R B P Q.
No wires, lifts or transport have been counted as switches. -/
theorem site_count (a : Tape n width) (i : Fin width) :
    4 * ((compile a).rings i).length = 12*n := by
  simp [compile]
  omega

#print axioms anchorBy_perm
#print axioms decodeDoor_id
#print axioms oneVisit
#print axioms oneVisit_notEarlier
#print axioms cell_correct
#print axioms cell_correct_any
#print axioms anchorBy_rotation
#print axioms anchorBy_offset
#print axioms staticOffset_stateIndependent
#print axioms native_tags
#print axioms board_correct
#print axioms board_prefix
#print axioms readCell_correct
#print axioms haltAt_iff
#print axioms capacityAt_iff
#print axioms finite_readout
#print axioms site_count

end PriorArt.BickfordRefinement
