import Std

/-!
One resident B, one request C and no further admission before rearming.
A step is a local contact, one complete trip through a return, or the
joint discharge of a mixed pair. Neither marble has priority. A return
is occupied from selection until arrival in the barrel. Travel times,
motor throughput, contact faults and simultaneous physical jams lie
outside this untimed model.
-/
namespace Booklet.SharedReturns

inductive Port where
  | blind | branch | barrel | control | helper | cBack | cExit
  | hData | hBack | left | right | c0 | c1 | b0 | b1
  deriving DecidableEq

inductive Sink where
  | tray | strip | cPhase | hPhase | bit | s0 | s1 | zero | one | exit
  deriving DecidableEq

def Port.name : Port → String
  | .blind => "L.out" | .branch => "S.out" | .barrel => "B.out"
  | .control => "X.control" | .helper => "X.helper"
  | .cBack => "C.return" | .cExit => "C.exit"
  | .hData => "H.data" | .hBack => "H.return"
  | .left => "D.left" | .right => "D.right"
  | .c0 => "S0.control" | .c1 => "S1.control"
  | .b0 => "S0.helper" | .b1 => "S1.helper"

def Sink.name : Sink → String
  | .tray => "B.in" | .strip => "X.in" | .cPhase => "C.in"
  | .hPhase => "H.in" | .bit => "D.in" | .s0 => "S0.in" | .s1 => "S1.in"
  | .zero => "0.in" | .one => "1.in" | .exit => "Lexit.in"

def destination : Port → Sink
  | .blind | .cBack | .hBack | .b0 | .b1 => .tray
  | .branch | .hData => .bit
  | .barrel => .strip
  | .control => .cPhase | .helper => .hPhase
  | .cExit => .exit
  | .left => .s0 | .right => .s1
  | .c0 => .zero | .c1 => .one

/-- Trace one output through an exported wiring table. Only checked
    transparent components contribute internal socket pairs. -/
abbrev Table := List (String × (String × List String))
def resolve (table : Table) : Nat → String → Option (String × List String)
  | 0, _ => none
  | n+1, port =>
    match table.lookup port with
    | none => some (port, [])
    | some (next, bank) =>
      (resolve table n next).map (fun (dst, tail) => (dst, bank ++ tail))

/-- Distinct names denote physically separate return banks. -/
def bank (paired : Bool) : Port → List String
  | .b0 | .b1 => ["merge1-out"]
  | .cBack => [if paired then "merge0-out" else "C-return"]
  | .hBack => [if paired then "merge0-out" else "H-return"]
  | _ => []

inductive Place where
  | atPart (p : Sink)
  | returning (source : Port)
  deriving DecidableEq

def leave (p : Port) : Place :=
  match p with
  | .b0 | .b1 | .hBack | .cBack => .returning p
  | _ => .atPart (destination p)

structure Room where
  b : Place
  c : Place
  data : Bool
  hPhase : Bool := true
  cPhase : Bool := true
  /-- Observation only. No mechanism consults this field. -/
  cReturned : Bool := false
  deriving DecidableEq

def start (bit blind : Bool) : Room :=
  { b := .atPart .tray, c := leave (if blind then .blind else .branch), data := bit }

def goal (bit blind : Bool) : Room :=
  { b := .atPart .tray, c := .atPart (if blind then .exit else if bit then .zero else .one),
    data := !bit, cReturned := blind }

def put (s : Room) (control : Bool) (p : Place) : Room :=
  if control then {s with c := p} else {s with b := p}

def contact (s : Room) (control : Bool) : Option Room :=
  match (if control then s.c else s.b) with
  | .returning p =>
    some (put {s with cReturned := s.cReturned || control} control (.atPart (destination p)))
  | .atPart .strip => some (put s control (leave (if control then .control else .helper)))
  | .atPart .s0 => some (put s control (leave (if control then .c0 else .b0)))
  | .atPart .s1 => some (put s control (leave (if control then .c1 else .b1)))
  | .atPart .bit =>
    some (put {s with data := !s.data} control (leave (if s.data then .left else .right)))
  | .atPart .hPhase =>
    some (put {s with hPhase := !s.hPhase} control (leave (if s.hPhase then .hData else .hBack)))
  | .atPart .cPhase =>
    some (put {s with cPhase := !s.cPhase} control (leave (if s.cPhase then .cBack else .cExit)))
  | _ => none

def actions (s : Room) : List Room :=
  match s.b, s.c with
  | .atPart .tray, .atPart .tray => [{s with b := leave .barrel, c := leave .barrel}]
  | _, _ => (contact s false).toList ++ (contact s true).toList

/-- The S0/S1 bank only carries the one B. H may take the phase bank
    only once C has completed that return and is no longer in flight. -/
def safe (s : Room) : Bool :=
  match s.c, s.b with
  | .returning .b0, _ | .returning .b1, _ | .returning .hBack, _ => false
  | _, .returning .cBack => false
  | .returning .cBack, .returning .hBack => false
  | _, .returning .hBack => s.cReturned
  | _, _ => true

/-- Finite branching tree with no unsafe state, deadlock or wrong endpoint. -/
inductive Certified (target : Room) : Room → Prop where
  | done (safeEnd : safe target) (quiet : actions target = []) : Certified target target
  | move {s : Room} (ok : safe s) (progress : actions s ≠ [])
      (all : ∀ t ∈ actions s, Certified target t) : Certified target s

def allTrue (pred : Room → Bool) : List Room → Bool
  | [] => true
  | x :: xs => if pred x then allTrue pred xs else false

theorem allChecked {p : Room → Bool} {xs : List Room} (h : allTrue p xs) :
    ∀ t ∈ xs, p t := by
  induction xs with
  | nil => intro t ht; cases ht
  | cons x xs ih =>
    rw [allTrue] at h
    split at h
    · rename_i valid
      intro t ht
      cases ht with
      | head => exact valid
      | tail _ m => exact ih h _ m
    · contradiction

def check (target : Room) : Nat → Room → Bool
  | 0, _ => false
  | n+1, s =>
    if safe s then
      match actions s with
      | [] => decide (s = target)
      | x :: xs => allTrue (check target n) (x :: xs)
    else false

theorem certify (target s : Room) (n : Nat) (h : check target n s) : Certified target s := by
  induction n generalizing s with
  | zero => contradiction
  | succ n ih =>
    rw [check] at h
    split at h
    · rename_i valid
      cases act : actions s with
      | nil =>
        rw [act] at h
        obtain rfl := of_decide_eq_true h
        exact .done valid act
      | cons x xs =>
        rw [act] at h
        apply Certified.move valid
        · rw [act]; intro bad; cases bad
        · rw [act]; exact fun t ht => ih t (allChecked h t ht)
    · contradiction

set_option maxHeartbeats 2000000 in
theorem rearm (bit blind : Bool) : Certified (goal bit blind) (start bit blind) := by
  apply certify _ _ 16
  cases bit <;> cases blind <;> decide +kernel

inductive Reached (initial : Room) : Room → Prop where
  | here : Reached initial initial
  | next {s t} (prior : Reached initial s) (act : t ∈ actions s) : Reached initial t

/-- Every finite prefix preserves the certificate for the same endpoint. -/
theorem preserve {initial s target : Room} (h : Certified target initial)
    (prefixRun : Reached initial s) : Certified target s := by
  induction prefixRun with
  | here => exact h
  | next _ act ih =>
    cases ih with
    | done _ quiet => rw [quiet] at act; cases act
    | move _ _ all => exact all _ act

def disjoint (paired : Bool) : Place → Place → Bool
  | .returning p, .returning q => bank paired p == [] || bank paired p != bank paired q
  | _, _ => true

theorem exclusive {s : Room} {bit blind : Bool} (run : Reached (start bit blind) s) (paired : Bool) :
    disjoint paired s.b s.c := by
  have ok : safe s := by
    cases preserve (rearm bit blind) run with
    | done valid _ => exact valid
    | move valid _ _ => exact valid
  cases s with
  | mk b c _ _ _ _ =>
    cases b with
    | atPart _ => rfl
    | returning p =>
      cases c with
      | atPart _ => rfl
      | returning q =>
        cases p <;> cases q <;> first | rfl | contradiction | cases paired <;> rfl

/-- The first paired discharge may have both return banks occupied together. -/
def concurrent : Nat → Room → Bool
  | 0, s =>
    match s.b, s.c with
    | .returning .b0, .returning .cBack | .returning .b1, .returning .cBack => true
    | _, _ => false
  | n+1, s => (actions s).any (concurrent n)

theorem conflict (bit : Bool) : concurrent 7 (start bit true) := by
  cases bit <;> decide +kernel

#print axioms rearm
#print axioms exclusive
#print axioms conflict
end Booklet.SharedReturns
