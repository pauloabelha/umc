import Std

/-!
Untimed transport rewrites for a single travelling marble. A checkpoint is
an inlet of a retained component, or a named external exit. Between two
checkpoints there must be a finite path. A circuit may revisit a checkpoint
arbitrarily often. There is no rule here for erasing an unobserved cycle,
moving a join past a storage cell, or racing two marbles through one path.

The semantic premise for each hidden contact is total passage with the same
marble. The trace keeps the entire store, selected outlet, next inlet and
marble. Internal path names, round counts, dimensions and times are hidden.
-/
namespace Booklet.Transport

inductive Material where
  | B | C

structure Marble where
  id : String
  material : Material

/-- A local one-inlet, one-outlet contact with no memory. -/
abbrev Link := Marble → Option Marble
abbrev Path := List Link

def travel : Path → Link
  | [], m => some m
  | f :: fs, m => (f m).bind (travel fs)

/-- Each contact passes any legal marble, including its identity and material. -/
def Clear (p : Path) : Prop := ∀ f ∈ p, ∀ m, f m = some m

theorem chain {p : Path} (h : Clear p) (m : Marble) : travel p m = some m := by
  induction p generalizing m with
  | nil => rfl
  | cons f p ih =>
    rw [travel, h f List.mem_cons_self m]
    exact ih (fun g hg => h g (List.mem_cons_of_mem f hg)) m

theorem serial (p q : Path) (m : Marble) :
    travel (p ++ q) m = (travel p m).bind (travel q) := by
  induction p generalizing m with
  | nil => rfl
  | cons f p ih =>
    simp only [List.cons_append, travel]
    cases f m with
    | none => rfl
    | some a => exact ih a

/-- Eliminate any clear segment. Neighbouring partial contacts can still fail. -/
theorem erase (pre post : Path) {middle : Path} (h : Clear middle) (m : Marble) :
    travel (pre ++ (middle ++ post)) m = travel (pre ++ post) m := by
  rw [serial, serial pre post]
  cases travel pre m with
  | none => rfl
  | some a => exact (serial middle post a).trans (by rw [chain h] <;> rfl)

variable {O I S : Type}

/-- After a particular outlet is chosen, the return has a unique destination. -/
abbrev Wiring (O I : Type) := O → Marble → Option (I × Marble)

def wire (dst : O → I) (paths : O → Path) : Wiring O I :=
  fun o m => (travel (paths o) m).map (fun a => (dst o, a))

def Same (u v : Wiring O I) : Prop := ∀ o m, u o m = v o m

/-- For finite clear routes, the destination table is a complete invariant
    of serialized passage. It is checked separately for every named outlet. -/
theorem signature {before after : O → I} {p q : O → Path}
    (h : ∀ o, Clear (p o)) (k : ∀ o, Clear (q o)) :
    Same (wire before p) (wire after q) ↔ ∀ o, before o = after o := by
  constructor
  · intro eq o
    have e := eq o ⟨"visitor", .B⟩
    unfold wire at e
    rw [chain (h o), chain (k o)] at e
    exact congrArg Prod.fst (Option.some.inj e)
  · intro eq o m
    unfold wire
    rw [chain (h o), chain (k o), eq o]

/-- A passive join forgets which inlet the marble came from. With O = Bool
    this is exactly the two-inlet join. The common continuation has no O input. -/
def merge (_ : O) : Link := some

/-- Move the join upstream. Keep arbitrary branch approaches, including faults.
    The old arms can have different lengths. A single clear path suffices
    after the join. A common destination and serialized entries are essential. -/
theorem factor (dst : I) (approach : O → Path) {arms : O → Path} {shared : Path}
    (h : ∀ o, Clear (arms o)) (k : Clear shared) :
    Same (wire (fun _ => dst) (fun o => approach o ++ (arms o ++ [merge o])))
         (wire (fun _ => dst) (fun o => approach o ++ (merge o :: shared))) := by
  intro o m
  unfold wire
  rw [erase _ _ (h o), serial, serial (approach o)]
  cases travel (approach o) m with
  | none => rfl
  | some a =>
    change some (dst, a) = (travel shared a).map _
    rw [chain k]
    rfl

/-- If two branches carry identical marbles to distinct sinks, forgetting
    the branch before the continuation cannot preserve both observations. -/
theorem distinct_sinks {dst : O → I} (a b : O) (different : dst a ≠ dst b)
    (m : Marble) (tail : Link) (sink : I) :
    ¬ Same (wire dst (fun _ => [])) (wire (fun _ => sink) (fun _ => [tail])) := by
  intro h
  have eq : some (dst a, m) = some (dst b, m) := (h a m).trans (h b m).symm
  exact different (congrArg Prod.fst (Option.some.inj eq))

/-- The next stateful component may consult the entire retained store, inlet
    and marble. One positive step must finish before the next step begins. -/
abbrev Visit (S I O : Type) := S → I → Marble → Option (S × O)
abbrev Observation (S O I : Type) := S × O × I × Marble

def checkpoints (visit : Visit S I O) (w : Wiring O I) :
    Nat → S → I → Marble → Option (List (Observation S O I))
  | 0, _, _, _ => some []
  | n+1, s, i, m =>
    match visit s i m with
    | none => none
    | some (t, o) =>
      match w o m with
      | none => none
      | some (j, a) =>
        (checkpoints visit w n t j a).map (fun rest => (t, o, j, a) :: rest)

/-- Pointwise rewrites compose inside feedback. Every finite observation
    prefix agrees, including the first unfinished request. -/
theorem reuse {u v : Wiring O I} (h : Same u v) (visit : Visit S I O)
    (n : Nat) (s : S) (i : I) (m : Marble) :
    checkpoints visit u n s i m = checkpoints visit v n s i m := by
  induction n generalizing s i m with
  | zero => rfl
  | succ n ih =>
    rw [checkpoints, checkpoints]
    cases visit s i m with
    | none => rfl
    | some r =>
      obtain ⟨t, o⟩ := r
      simp only [h o]
      cases v o m with
      | none => rfl
      | some p =>
        obtain ⟨j, a⟩ := p
        exact congrArg (Option.map ((t, o, j, a) :: ·)) (ih t j a)

/-- A cut anywhere in the path prevents completion even if the preceding
    contacts and the lever itself have already succeeded. -/
theorem cut (pre post : Path) (m : Marble) :
    travel (pre ++ ((fun _ => none) :: post)) m = none := by
  rw [serial]
  cases travel pre m <;> rfl

/-- False and true are the left and right poses. The new pose selects the exit. -/
def rocker : Visit Bool Unit Bool := fun b _ _ => some (!b, !b)

def alternating (m : Marble) : Nat → Bool → List (Observation Bool Bool Unit)
  | 0, _ => []
  | n+1, b => (!b, !b, (), m) :: alternating m n (!b)

/-- Retain the same marble and the actual new pose for every subsequent lap.
    This instance covers separate return arms and a shared suffix. -/
theorem loop (paths : Bool → Path) (h : ∀ side, Clear (paths side))
    (m : Marble) (n : Nat) (b : Bool) :
    checkpoints rocker (wire (fun _ => ()) paths) n b () m = some (alternating m n b) := by
  induction n generalizing b with
  | zero => rfl
  | succ n ih =>
    rw [checkpoints, alternating]
    simp only [rocker, wire, chain (h _), Option.map_some]
    exact congrArg (Option.map ((!b, !b, (), m) :: ·)) (ih (!b))

#print axioms erase
#print axioms signature
#print axioms factor
#print axioms distinct_sinks
#print axioms reuse
#print axioms cut
#print axioms loop
end Booklet.Transport
