import Std
import CounterLimbs
import ThreeBlind

namespace UMC.CounterTagged

open UMC.CounterLimbs
namespace Latch
  export UMCFormal.ThreeBlind (Entry Bits Output Position init enter advance run time output transition bit)
end Latch

inductive Command where
  | inc | dec
  deriving DecidableEq, Repr

inductive Output where
  | incremented | decremented | zero | overflow
  deriving DecidableEq, Repr

inductive State where
  | bank (dir : Direction) (atLeaf : Position) (latch : Latch.Bits)
  | latch (atLeaf : Latch.Position) (memory : List Limb) (bits : Latch.Bits)
  | done (out : Output) (memory : List Limb) (latch : Latch.Bits)
  deriving DecidableEq, Repr

/-- Fixed connections leaving the six-leaf tag, matching latchWire in
    compiled-counter.mjs. Its read of zero is wired into C, not to overflow
    directly: the same marble must traverse C to restore the marker. -/
def connectTag (mem : List Limb) (q : Latch.Position) (s : Latch.Bits) : State :=
  match q with
  | .atPort site port => .latch (.atPort site port) mem s
  | .exit .a => .bank .dec (enter [] mem) s
  | .exit .b => .done .decremented mem s
  | .exit .c => .done .overflow mem s
  | .exit (.read true) => .done .zero mem s
  | .exit (.read false) => .latch (Latch.enter .c) mem s

/-- Fixed connections leaving the bank. In particular both ordinary
    overflow and the return from zero restoration share INC's top edge
    and therefore enter the *same* tag read port. -/
def connectBank (dir : Direction) (q : Position) (s : Latch.Bits) : State :=
  match q with
  | .line p l a => .bank dir (.line p l a) s
  | .switch p l a => .bank dir (.switch p l a) s
  | .exit e mem => match dir, e with
    | .inc, .ordinary => .done .incremented mem s
    | .inc, .edge => .latch (Latch.enter .read) mem s
    | .dec, .ordinary => .latch (Latch.enter .b) mem s
    | .dec, .edge => .bank .inc (enter [] mem) s

/-- Exactly one leaf transit. Crossing a fixed connector consumes no
    extra transition and does not set a stored bit. -/
def tick : State → Option State
  | .bank dir q s => (step dir q).map (fun dest => connectBank dir dest s)
  | .latch q mem s => (Latch.advance (q,s)).map (fun (next, changed) => connectTag mem next changed)
  | .done _ _ _ => none

def run : Nat → State → Option State
  | 0, s => some s
  | n+1, s => (tick s).bind (run n)

def start (cmd : Command) (word : List Bool) : State :=
  match cmd with
  | .inc => .bank .inc (enter [] (paired word)) (Latch.init false)
  | .dec => .latch (Latch.enter .a) (paired word) (Latch.init false)

/-- Every successful bank-only run embeds in the literal composite:
    switching to the next device can only happen on its last transit. -/
theorem bankSegment (dir : Direction) (mark : Latch.Bits)
    {n : Nat} {src dst : Position}
    (passes : CounterLimbs.run dir n src = some dst) :
    run n (connectBank dir src mark) = some (connectBank dir dst mark) := by
  induction n generalizing src with
  | zero => cases passes; rfl
  | succ n ih =>
    cases src with
    | exit e mem => simp [CounterLimbs.run, step] at passes
    | line p l a =>
      cases h : step dir (.line p l a) with
      | none => simp [CounterLimbs.run, h] at passes
      | some next =>
        simp [CounterLimbs.run, h] at passes
        simpa [run, tick, connectBank, h] using ih passes
    | switch p l a =>
      cases h : step dir (.switch p l a) with
      | none => simp [CounterLimbs.run, h] at passes
      | some next =>
        simp [CounterLimbs.run, h] at passes
        simpa [run, tick, connectBank, h] using ih passes

/-- The identical lifting argument for the pinned six-leaf tag. -/
theorem tagSegment (mem : List Limb)
    {n : Nat} {src dst : Latch.Position} {old new : Latch.Bits}
    (passes : Latch.run n (src, old) = some (dst, new)) :
    run n (connectTag mem src old) = some (connectTag mem dst new) := by
  induction n generalizing src old with
  | zero => cases passes; rfl
  | succ n ih =>
    cases src with
    | exit e => simp [Latch.run, Latch.advance] at passes
    | atPort site port =>
      cases h : Latch.advance (.atPort site port, old) with
      | none => simp [Latch.run, h] at passes
      | some next =>
        rcases next with ⟨target, changed⟩
        simp [Latch.run, h] at passes
        simpa [run, tick, connectTag, h] using ih passes

theorem tagCall (mem : List Limb) (b : Bool) (port : Latch.Entry) :
    run (Latch.time port) (.latch (Latch.enter port) mem (Latch.init b)) =
      some (connectTag mem (.exit (Latch.output b port)) (Latch.init !b)) := by
  have composed := tagSegment mem (Latch.transition b port)
  cases port <;> exact composed

theorem append_run (n m : Nat) (s : State) :
    run (n + m) s = (run n s).bind (run m) := by
  induction n generalizing s with
  | zero => simp [run]
  | succ n ih =>
    rw [Nat.succ_add]
    cases h : tick s with
    | none => simp [run, h]
    | some next => simpa [run, h] using ih next

theorem chain {n m : Nat} {s t u : State}
    (left : run n s = some t) (right : run m t = some u) : run (n + m) s = some u := by
  rw [append_run, left]
  exact right

/-- No other public output can have occurred before any admitted output. -/
theorem noEarlyOutput {n k : Nat} {s last : State} {e : Output}
    {bs : List Limb} {tag : Latch.Bits}
    (early : run n s = some (.done e bs tag))
    (later : run (n + (k + 1)) s = some last) : False := by
  rw [append_run, early] at later
  simp [run, tick] at later


private theorem bankIn (dir : Direction) (word : List Bool) (tag : Latch.Bits)
    (nonempty : word ≠ []) :
    connectBank dir (enter [] (paired word)) tag =
      .bank dir (enter [] (paired word)) tag := by
  cases word with
  | nil => exact (nonempty rfl).elim
  | cons low high => rfl

private theorem onBank (dir : Direction) (word : List Bool) (tag : Latch.Bits)
    (nonempty : word ≠ []) :
    let out := scan dir word
    run out.visits (.bank dir (enter [] (paired word)) tag) =
      some (connectBank dir (.exit out.which (paired out.bits)) tag) := by
  simpa [bankIn dir word tag nonempty] using
    bankSegment dir tag (literalRipple dir word [])

private theorem markForDec (word : List Bool) :
    run 10 (start .dec word) =
      some (.bank .dec (enter [] (paired word)) (Latch.init true)) :=
  tagCall (paired word) false .a

/-- Ordinary increment takes no tag transits and leaves its clear state. -/
theorem increment (word : List Bool) (nonempty : word ≠ [])
    (fits : value word + 1 < capacity word) :
    let out := scan .inc word
    run out.visits (start .inc word) =
      some (.done .incremented (paired out.bits) (Latch.init false)) ∧
    value out.bits = value word + 1 := by
  obtain ⟨passes, math⟩ := inBoundsInc word fits
  have lifted := bankSegment .inc (Latch.init false) passes
  rw [bankIn .inc word (Latch.init false) nonempty] at lifted
  exact ⟨lifted, math⟩

/-- Positive decrement uses A before its bank call and B afterward.
    Neither outgoing control nor clear tag is assumed by the arithmetic. -/
theorem decrement (word : List Bool) (nonempty : word ≠ []) (positive : 0 < value word) :
    let out := scan .dec word
    run (10 + out.visits + 6) (start .dec word) =
      some (.done .decremented (paired out.bits) (Latch.init false)) ∧
    value out.bits + 1 = value word := by
  obtain ⟨passes, math⟩ := positiveDec word positive
  have lifted := bankSegment .dec (Latch.init true) passes
  rw [bankIn .dec word (Latch.init true) nonempty] at lifted
  exact ⟨chain (chain (markForDec word) lifted) (tagCall (paired (scan .dec word).bits) true .b), math⟩

/-- INC overflow enters the common Read port with tag zero. Read takes
    its old-zero wire to C; that blind passage clears the tag again. -/
theorem overflow (word : List Bool) (nonempty : word ≠ [])
    (full : value word + 1 = capacity word) :
    let out := scan .inc word
    run (out.visits + 2 + 10) (start .inc word) =
      some (.done .overflow (paired out.bits) (Latch.init false)) ∧
    value out.bits = 0 := by
  have atEdge := (incEdge_iff word).2 full
  have bank := onBank .inc word (Latch.init false) nonempty
  dsimp only at bank
  rw [atEdge] at bank
  have arithmetic := successor word
  simp [edgeCredit, atEdge, full] at arithmetic
  exact ⟨chain (chain bank (tagCall (paired (scan .inc word).bits) false .read))
    (tagCall (paired (scan .inc word).bits) true .c), arithmetic⟩

private theorem replicate_ne_nil {n : Nat} (b : Bool) (positive : 0 < n) :
    List.replicate n b ≠ [] := by
  cases n with
  | zero => omega
  | succ n => simp

/-- Zero DEC must traverse the physical all-ones borrow word and the
    restoring INC run before it can take the old-one Read exit. -/
theorem zeroDecrement (n : Nat) (positive : 0 < n) :
    let word := List.replicate n false
    run (10 + 2*n + 2*n + 2) (start .dec word) =
      some (.done .zero (paired word) (Latch.init false)) := by
  have ⟨borrow, restore⟩ := zeroRollback n
  have borrowLift := bankSegment .dec (Latch.init true) borrow
  rw [bankIn .dec _ (Latch.init true) (replicate_ne_nil false positive)] at borrowLift
  have restoreLift := bankSegment .inc (Latch.init true) restore
  rw [bankIn .inc _ (Latch.init true) (replicate_ne_nil true positive)] at restoreLift
  exact chain (chain (chain (markForDec _) borrowLift) restoreLift) (tagCall _ true .read)

theorem zeroWord (word : List Bool) (nilValue : value word = 0) :
    word = List.replicate word.length false := by
  induction word with
  | nil => rfl
  | cons l ls ih =>
    cases l with
    | false =>
      have tailValue : value ls = 0 := by simp [value] at nilValue; omega
      simpa only [List.length_cons, List.replicate_succ] using congrArg (List.cons false) (ih tailValue)
    | true => simp [value] at nilValue

theorem zero (word : List Bool) (nonempty : word ≠ []) (nilValue : value word = 0) :
    run (10 + 2*word.length + 2*word.length + 2) (start .dec word) =
      some (.done .zero (paired word) (Latch.init false)) := by
  have n : 0 < word.length := by cases word <;> simp_all
  have claim := zeroDecrement word.length n
  rw [← zeroWord word nilValue] at claim
  exact claim

#print axioms bankSegment
#print axioms tagSegment
#print axioms increment
#print axioms decrement
#print axioms overflow
#print axioms zero
#print axioms noEarlyOutput

end UMC.CounterTagged
