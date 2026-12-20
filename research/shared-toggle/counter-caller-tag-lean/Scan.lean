import CallerTag

namespace UMC.CallerScan

open UMC.CallerTag

inductive Return where
  | selected (lane : Lane) (caller : Nat)
  | noMark (lane : Lane)
  | invalidPort
  deriving DecidableEq, Repr

inductive Frame where
  | visiting (pastRev : List Nat) (here : Config) (tail : List Nat)
  | done (result : Return) (tags : List Nat)
  deriving DecidableEq, Repr

def enter (lane : Lane) (past : List Nat) : List Nat → Frame
  | [] => .done (.noMark lane) past.reverse
  | head :: tail => .visiting past (inlet (.read lane) head) tail

/-- The physical wiring for both lanes. Miss continues to the next
    tag's matching reader. Hit enters the current tag's matching
    clear. Once the clear finishes, the lane and the site are fixed by
    the surviving exit wire, not by scanning the full state. -/
def connect (past tail : List Nat) (s : Config) : Frame :=
  if s.pos < 64 then .visiting past s tail else
    match s.pos with
    | 64 => enter .zero (s.bits :: past) tail
    | 65 => .visiting past (inlet (.clear .zero) s.bits) tail
    | 66 => enter .positive (s.bits :: past) tail
    | 67 => .visiting past (inlet (.clear .positive) s.bits) tail
    | 69 => .done (.selected .zero past.length) (past.reverse ++ s.bits :: tail)
    | 70 => .done (.selected .positive past.length) (past.reverse ++ s.bits :: tail)
    | _ => .done .invalidPort (past.reverse ++ s.bits :: tail)

def tick : Frame → Option Frame
  | .visiting past s tail => (CallerTag.tick s).map (connect past tail)
  | .done _ _ => none

def run : Nat → Frame → Option Frame
  | 0, s => some s
  | n+1, s => (tick s).bind (run n)

theorem run_append (n m : Nat) (s : Frame) :
    run (n+m) s = (run n s).bind (run m) := by
  induction n generalizing s with
  | zero => simp [run]
  | succ n ih =>
    rw [Nat.succ_add]
    cases h : tick s with
    | none => simp [run,h]
    | some next => simpa [run,h] using ih next

theorem chain {n m : Nat} {s t u : Frame}
    (first : run n s = some t) (later : run m t = some u) :
    run (n+m) s = some u := by
  rw [run_append,first]
  exact later

/-- An embedded tag behaves literally until its terminal wire, then that
    wire alone changes which tag or operation the marble enters. -/
theorem segment (past tail : List Nat) {n : Nat} {s t : Config}
    (passes : CallerTag.run n s = some t) :
    run n (connect past tail s) = some (connect past tail t) := by
  induction n generalizing s with
  | zero => cases passes; rfl
  | succ n ih =>
    by_cases inside : s.pos < 64
    · cases h : CallerTag.tick s with
      | none => simp [CallerTag.run,h] at passes
      | some next =>
        simp [CallerTag.run,h] at passes
        simpa [run,tick,connect,inside,h] using ih passes
    · simp [CallerTag.run,CallerTag.tick,inside] at passes

theorem skipClearTag (lane : Lane) (past tail : List Nat) :
    run 44 (enter lane past (initial false :: tail)) =
      some (enter lane (initial false :: past) tail) := by
  have lifted := segment past tail (probeUnarmed lane)
  cases lane <;> exact lifted

theorem selectMarkedTag (lane : Lane) (past tail : List Nat) :
    run (44+28) (enter lane past (initial true :: tail)) =
      some (.done (.selected lane past.length) (past.reverse ++ initial false :: tail)) := by
  have read := segment past tail (probeArmed lane)
  have clear := segment past tail (clearArmed lane)
  cases lane <;> exact chain read clear

/-- A list of earlier unarmed tags cannot take either lane's hit wire.
    The first armed tag is returned on the chosen lane and cleared.
    All later tags are untouched, even if presented with a dirty tail.
    For a well-formed one-hot bank, that tail is all unarmed. -/
theorem firstMark (lane : Lane) (n : Nat) (past tail : List Nat) :
    run (44*n + 72)
      (enter lane past (List.replicate n (initial false) ++ initial true :: tail)) =
      some (.done (.selected lane (past.length+n))
        (past.reverse ++ List.replicate (n+1) (initial false) ++ tail)) := by
  induction n generalizing past with
  | zero => simpa using selectMarkedTag lane past tail
  | succ n ih =>
    have continued := chain
      (skipClearTag lane past (List.replicate n (initial false) ++ initial true :: tail))
      (ih (initial false :: past))
    have cost : 44 * (n+1) + 72 = 44 + (44 * n + 72) := by omega
    rw [cost]
    simpa [List.replicate_succ, List.reverse_cons, List.append_assoc,
      Nat.add_comm, Nat.add_left_comm, Nat.add_assoc] using continued

/-- No marked tag is an explicit failed search, never a default caller. -/
theorem allClear (lane : Lane) (n : Nat) (past : List Nat) :
    run (44*n) (enter lane past (List.replicate n (initial false))) =
      some (.done (.noMark lane) (past.reverse ++ List.replicate n (initial false))) := by
  induction n generalizing past with
  | zero => simp [enter,run]
  | succ n ih =>
    have continued := chain (skipClearTag lane past (List.replicate n (initial false)))
      (ih (initial false :: past))
    have cost : 44 * (n+1) = 44 + (44 * n) := by omega
    rw [cost]
    simpa [List.replicate_succ,List.reverse_cons,List.append_assoc] using continued

/-- The first reported caller cannot be followed by the later certified
    selection: outputs have no outgoing scan wire. -/
theorem noEarlierReturn {n m : Nat} {s last : Frame} {out : Return} {tags : List Nat}
    (early : run n s = some (.done out tags))
    (later : run (n+(m+1)) s = some last) : False := by
  rw [run_append,early] at later
  simp [run,tick] at later

#print axioms segment
#print axioms firstMark
#print axioms allClear
#print axioms noEarlierReturn

end UMC.CallerScan
