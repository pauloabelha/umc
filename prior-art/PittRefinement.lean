import Pitt
import Schema
import Cycle

/-!
# Pitt’s two-ball, three-hopper protocol in the common refinement vocabulary

This model makes §4's query/compute handoff, interception, and next hopper
trigger separately observable. One semantic transition denotes a phase
boundary, not a gear contact; Pitt.lean proves the underlying gear-row
transactions but an exact ramp netlist remains unformalized.
-/
namespace PriorArt.PittRefinement

open PriorArt.Common
open PriorArt.Pitt
open PriorArt.Cycle

/-- Every encountered source configuration fits the chosen finite prefix,
    and any enabled instruction has a legal destination also in that prefix.
    This safe domain is deliberately narrower than an arbitrary TM. -/
def ValidAt (m : Machine) (rows cells : Nat) (c : Configuration) : Prop :=
  c.state < rows ∧ c.head < cells ∧
  ∀ action, m c.state (c.tape c.head) = some action →
    action.next < rows ∧ ∃ dest, neighbor c.head action.direction = some dest ∧ dest < cells

def Safe (m : Machine) (rows cells : Nat) (c : Configuration) : Prop :=
  ∀ n d, run (sourceStep m) n c = some d → ValidAt m rows cells d

abbrev Domain (m : Machine) (rows cells : Nat) := {c : Configuration // Safe m rows cells c}

theorem safe_now (a : Domain m rows cells) : ValidAt m rows cells a.val :=
  a.property 0 a.val rfl

theorem safe_next {m : Machine} {rows cells : Nat} {a b : Configuration}
    (h : Safe m rows cells a) (step : sourceStep m a = some b) :
    Safe m rows cells b := by
  intro n d path
  exact h (n+1) d (by simp [run, step, path])

def boundedSource (m : Machine) (rows cells : Nat) : Step (Domain m rows cells) :=
  fun a =>
    match e : sourceStep m a.val with
    | none => none
    | some b => some ⟨b,safe_next a.property e⟩

/-- Scratch marker changes are kept in the board even at a terminal STM
    interceptor. The interceptor's route retains the identity of the old
    state. Its label is not a newly stored hidden register. -/
inductive Phase where
  | readyQuery
  | queryBelow
  | requestCompute (symbol : Bool)
  | computeBelow (symbol : Bool)
  | requestQuery
  | stopped (oldState : Nat)
  | exhausted
  | capacity
  | leftCrash
  | invalid
  deriving DecidableEq, Repr

structure Target where
  phase : Phase
  board : Board
  supply : Supply

/-- On an action line L0/L1/R0/R1, Figure 5's actual h crossing is
    Write-0, branching off the bus when the old marker was 1. Unlike Q,
    the action bus does not use non-destructive h reads. -/
def actionBus (bits : Nat → Bool) (start : Nat) : Nat → Option Nat × (Nat → Bool)
  | 0 => (none,bits)
  | n+1 =>
    let encounter := write false (bits start)
    let after := setBit bits start false
    if encounter.1 then (some start,after)
    else actionBus after (start+1) n

theorem write_same (bits : Nat → Bool) (i : Nat) (v : Bool) (old : bits i = v) :
    setBit bits i v = bits := by
  funext j
  by_cases h : i = j
  · subst j; rw [setBit_at,old]
  · exact setBit_elsewhere bits v h

theorem actionBus_oneHot (start distance fuel : Nat) (enough : distance < fuel) :
    actionBus (oneHot (start+distance)) start fuel =
      (some (start+distance),fun _ => false) := by
  induction distance generalizing start fuel with
  | zero =>
      cases fuel with
      | zero => omega
      | succ n =>
          have old : oneHot start start = true := by simp [oneHot]
          simp only [Nat.add_zero,actionBus,write_contract,old,if_true]
          rw [clear_old_head]
  | succ d ih =>
      cases fuel with
      | zero => omega
      | succ n =>
          have ne : start ≠ start + (d+1) := by omega
          have old : oneHot (start+(d+1)) start = false := by simp only [oneHot,ne,decide_false]
          simp only [actionBus,write_contract,old,Bool.false_eq_true,if_false,
            write_same _ _ _ old]
          have eq : start+(d+1) = (start+1)+d := by omega
          rw [eq]
          exact ih (start+1) n (by omega)

theorem actionBus_head (active fuel : Nat) (enough : active < fuel) :
    actionBus (oneHot active) 0 fuel = (some active,fun _ => false) := by
  simpa using actionBus_oneHot 0 active fuel enough

/-- Right movement crosses p and writes 0 (for p at zero there is no h
    alias). Left movement writes the prior h through the p alias. The
    final h write is to the destination, not an assignment of an index. -/
def neighborWrites (markers : Nat → Bool) (origin dest : Nat) (d : Direction) : Nat → Bool :=
  match d with
  | .left => setBit markers dest true
  | .right =>
      let cleared := match origin with | 0 => markers | k+1 => setBit markers k false
      setBit cleared dest true

theorem new_head (dest : Nat) : setBit (fun _ => false) dest true = oneHot dest := by
  funext j
  by_cases h : dest = j
  · subst j; simp [setBit_at,oneHot]
  · simp [setBit_elsewhere _ _ h,oneHot,Ne.symm h]

theorem neighbor_empty (origin dest : Nat) (d : Direction) :
    neighborWrites (fun _ => false) origin dest d = oneHot dest := by
  cases d with
  | left => exact new_head dest
  | right =>
      cases origin with
      | zero => exact new_head dest
      | succ k =>
          simp only [neighborWrites]
          rw [write_same _ _ _ rfl]
          exact new_head dest

/-- A native action-line implementation in which h clearing occurs on the
    bus itself. The STM scans destructively, then rewrites rows; all four
    router exits select the local symbol write and neighboring-marker
    operation. The source transaction table is the fixed finite inscription. -/
def busCompute (table : List TransitionRow) (rows cells : Nat) (b : Board)
    (symbol : Bool) : BallResult :=
  let stm := destructiveScan b.q 0 rows
  match stm.1 with
  | none => .noMarker
  | some q =>
    match tableLookup table q symbol with
    | none => .halt
    | some action =>
      let updatedQ := rewriteRows action.next rows stm.2
      let bus := actionBus b.h 0 cells
      match bus.1 with
      | none => .noMarker
      | some h =>
        let updatedS := setBit b.symbols h action.symbol
        match neighbor h action.direction with
        | none => .boundaryCrash
        | some dest =>
          if dest < cells then
            .next ⟨updatedQ,neighborWrites bus.2 h dest action.direction,updatedS⟩
          else .capacity

theorem bus_refines_native (table : List TransitionRow) (rows cells : Nat)
    (c : Configuration) (symbol : Bool)
    (qfits : c.state < rows) (hfits : c.head < cells) :
    busCompute table rows cells (encode c) symbol =
      computeBall (tableLookup table) rows cells (encode c) symbol := by
  simp only [busCompute,computeBall,encode,destructiveScan_branch,scan_from_zero _ _ qfits,
    actionBus_head _ _ hfits,scan_from_zero _ _ hfits]
  cases e : tableLookup table c.state symbol with
  | none => rfl
  | some instruction =>
      cases h : neighbor c.head instruction.direction with
      | none => simp [h]
      | some dest =>
          simp only [h]
          split
          · simp [neighbor_empty,changeHead_contract]
          · rfl

/-- A left-boundary or capacity fault happens after the finite-control
    rewrite and the selected cell has been changed, but before a new head
    can be established. This records those partial effects, not rollback.
    The source's boundary convention does not define a successful output.
    Unconnected p of cell zero is not tracked outside the h alias. -/
def faultBoard (table : List TransitionRow) (rows cells : Nat) (b : Board) (v : Bool) : Board :=
  let stm := destructiveScan b.q 0 rows
  match stm.1 with
  | none => {b with q := stm.2}
  | some q =>
      match tableLookup table q v with
      | none => {b with q := stm.2}
      | some instruction =>
          let q' := rewriteRows instruction.next rows stm.2
          match scan b.h 0 cells with
          | none => {b with q := q'}
          | some h =>
              ⟨q',setBit b.h h false,setBit b.symbols h instruction.symbol⟩

/-- Three release channels (Q, 0, 1) share an abstract credit supply.
    A ready return consumes no credit; each actual hopper release does.
    The external power value is an explicit ideal unlimited replenishment.
    No control phase carries the source tape or source head index. -/
def advance (table : List TransitionRow) (rows cells : Nat) : Step Target
  | ⟨.readyQuery,b,s⟩ =>
      some (match withdraw s with
      | none => ⟨.exhausted,b,s⟩
      | some s' => ⟨.queryBelow,b,s'⟩)
  | ⟨.queryBelow,b,s⟩ =>
      some (match queryBall cells b with
      | none => ⟨.invalid,b,s⟩
      | some v => ⟨.requestCompute v,b,s⟩)
  | ⟨.requestCompute v,b,s⟩ =>
      some (match withdraw s with
      | none => ⟨.exhausted,b,s⟩
      | some s' => ⟨.computeBelow v,b,s'⟩)
  | ⟨.computeBelow v,b,s⟩ =>
      some (match busCompute table rows cells b v with
      | .halt =>
          let stm := destructiveScan b.q 0 rows
          match stm.1 with
          | none => ⟨.invalid,b,s⟩
          | some q => ⟨.stopped q,{b with q := stm.2},s⟩
      | .next b' => ⟨.requestQuery,b',s⟩
      | .capacity => ⟨.capacity,faultBoard table rows cells b v,s⟩
      | .boundaryCrash => ⟨.leftCrash,faultBoard table rows cells b v,s⟩
      | .noMarker => ⟨.invalid,b,s⟩)
  | ⟨.requestQuery,b,s⟩ => some ⟨.readyQuery,b,s⟩
  | _ => none

def ready (t : Target) : Prop :=
  match t.phase with
  | .readyQuery | .stopped _ | .capacity | .leftCrash | .exhausted | .invalid => True
  | _ => False

def start (c : Configuration) : Target :=
  ⟨.readyQuery,encode c,.externalPower⟩

def terminal (rows : Nat) (c : Configuration) : Target :=
  let b := encode c
  ⟨.stopped c.state, {b with q := (destructiveScan b.q 0 rows).2},.externalPower⟩

/-- Terminal observation reconstructs numeric head from the h marker.
    The state number comes solely from the stopped route. The observer
    reads the actual S chain family. Safety is a domain *predicate*, not
    an input to advance, a transition, or a repair operation. -/
noncomputable def readout (m : Machine) (rows cells : Nat) (t : Target) :
    Option (Domain m rows cells) := by
  classical
  exact match t.phase with
  | .stopped q =>
    match scan t.board.h 0 cells with
    | none => none
    | some h =>
      let c : Configuration := ⟨q,h,t.board.symbols⟩
      if hc : Safe m rows cells c then some ⟨c,hc⟩ else none
  | _ => none

theorem readout_start (m : Machine) (rows cells : Nat) (a : Domain m rows cells) :
    readout m rows cells (start a.val) = none := rfl

theorem readout_terminal (m : Machine) (rows cells : Nat) (a : Domain m rows cells) :
    readout m rows cells (terminal rows a.val) = some a := by
  have fit := (safe_now a).2.1
  unfold readout terminal encode
  simp only [scan_from_zero _ _ fit]
  split
  · congr
  · rename_i bad
    exact (bad a.property).elim

theorem readout_ready (m : Machine) (rows cells : Nat) (t : Target)
    (a : Domain m rows cells) (h : readout m rows cells t = some a) :
    ready t := by
  cases t with
  | mk phase b s =>
    cases phase <;> simp [readout, ready] at h ⊢

theorem readout_stops (m : Machine) (rows cells : Nat) (t : Target)
    (a : Domain m rows cells) (h : readout m rows cells t = some a) :
    advance (compileTable m rows) rows cells t = none := by
  cases t with
  | mk phase b s =>
    cases phase <;> simp [readout, advance] at h ⊢

theorem source_halt (m : Machine) (rows cells : Nat) (a : Domain m rows cells)
    (h : boundedSource m rows cells a = none) :
    m a.val.state (a.val.tape a.val.head) = none := by
  have val : sourceStep m a.val = none := by
    unfold boundedSource at h
    split at h
    · assumption
    · contradiction
  cases e : m a.val.state (a.val.tape a.val.head) with
  | none => rfl
  | some instruction =>
    obtain ⟨_,dest,move,_⟩ := (safe_now a).2.2 instruction e
    simp [sourceStep,e,move] at val

theorem source_transition (m : Machine) (rows cells : Nat) (a a' : Domain m rows cells)
    (h : boundedSource m rows cells a = some a') :
    ∃ instruction destination,
      m a.val.state (a.val.tape a.val.head) = some instruction ∧
      neighbor a.val.head instruction.direction = some destination ∧
      instruction.next < rows ∧ destination < cells ∧
      a'.val = ⟨instruction.next,destination,
        sourceTapeWrite a.val.tape a.val.head instruction.symbol⟩ := by
  have val : sourceStep m a.val = some a'.val := by
    unfold boundedSource at h
    split at h
    · contradiction
    · rename_i b e
      have eq := Option.some.inj h
      rw [←eq]
      exact e
  cases e : m a.val.state (a.val.tape a.val.head) with
  | none => simp [sourceStep,e] at val
  | some instruction =>
    obtain ⟨nextFits,dest,move,destFits⟩ := (safe_now a).2.2 instruction e
    refine ⟨instruction,dest,rfl,move,nextFits,destFits,?_⟩
    simpa [sourceStep,e,move] using (Option.some.inj (by
      simpa [sourceStep,e,move] using val)).symm

/-- The first and second balls in §4 are separately withdrawn from the
    hopper supply. Two complete credits are sufficient for a successful
    query/compute pair. -/
theorem native_compute (m : Machine) (rows cells : Nat) (c : Configuration)
    (instruction : Instruction) (dest : Nat)
    (qfits : c.state < rows) (hfits : c.head < cells)
    (nextfits : instruction.next < rows) (destfits : dest < cells)
    (edge : m c.state (c.tape c.head) = some instruction)
    (move : neighbor c.head instruction.direction = some dest) :
    computeBall (tableLookup (compileTable m rows)) rows cells (encode c)
      (c.tape c.head) =
        .next (encode ⟨instruction.next,dest,sourceTapeWrite c.tape c.head instruction.symbol⟩) := by
  have h := compiled_pair_correct m rows cells c instruction dest qfits hfits nextfits destfits edge move
  unfold pair at h
  rw [queryBall_correct cells c hfits] at h
  exact h

theorem query_release (table : List TransitionRow) (rows cells : Nat) (b : Board)
    (s s' : Supply) (credit : withdraw s = some s') :
    advance table rows cells ⟨.readyQuery,b,s⟩ = some ⟨.queryBelow,b,s'⟩ := by
  simp [advance,credit]

theorem query_intercept (table : List TransitionRow) (rows cells : Nat)
    (c : Configuration) (s : Supply) (hfits : c.head < cells) :
    advance table rows cells ⟨.queryBelow,encode c,s⟩ =
      some ⟨.requestCompute (c.tape c.head),encode c,s⟩ := by
  simp [advance,queryBall_correct _ _ hfits]

theorem compute_release (table : List TransitionRow) (rows cells : Nat) (b : Board)
    (v : Bool) (s s' : Supply) (credit : withdraw s = some s') :
    advance table rows cells ⟨.requestCompute v,b,s⟩ =
      some ⟨.computeBelow v,b,s'⟩ := by
  simp [advance,credit]

theorem compute_intercept (m : Machine) (rows cells : Nat) (c : Configuration)
    (instruction : Instruction) (dest : Nat) (s : Supply)
    (qfits : c.state < rows) (hfits : c.head < cells)
    (nextfits : instruction.next < rows) (destfits : dest < cells)
    (edge : m c.state (c.tape c.head) = some instruction)
    (move : neighbor c.head instruction.direction = some dest) :
    advance (compileTable m rows) rows cells ⟨.computeBelow (c.tape c.head),encode c,s⟩ =
      some ⟨.requestQuery,encode ⟨instruction.next,dest,
        sourceTapeWrite c.tape c.head instruction.symbol⟩,s⟩ := by
  simp only [advance]
  rw [bus_refines_native _ _ _ _ _ qfits hfits,
    native_compute m rows cells c instruction dest qfits hfits nextfits destfits edge move]

theorem query_return (table : List TransitionRow) (rows cells : Nat) (b : Board)
    (s : Supply) :
    advance table rows cells ⟨.requestQuery,b,s⟩ = some ⟨.readyQuery,b,s⟩ := rfl

/-- A pair proceeds through exactly five protocol crossings:
    Q release, query interception, compute release, compute interception,
    then return/next-query readiness. Two withdrawals are explicit.
    This does NOT count physical contacts. -/
theorem pair_first_exit (m : Machine) (rows cells : Nat) (c : Configuration)
    (instruction : Instruction) (dest : Nat)
    (qfits : c.state < rows) (hfits : c.head < cells)
    (nextfits : instruction.next < rows) (destfits : dest < cells)
    (edge : m c.state (c.tape c.head) = some instruction)
    (move : neighbor c.head instruction.direction = some dest)
    (s s1 s2 : Supply) (firstCredit : withdraw s = some s1)
    (secondCredit : withdraw s1 = some s2) :
    FirstExit (advance (compileTable m rows) rows cells) ready
      ⟨.readyQuery,encode c,s⟩
      ⟨.readyQuery,encode ⟨instruction.next,dest,sourceTapeWrite c.tape c.head instruction.symbol⟩,s2⟩ 5 := by
  let table := compileTable m rows
  let step := advance table rows cells
  let b := encode c
  let b' := encode ⟨instruction.next,dest,sourceTapeWrite c.tape c.head instruction.symbol⟩
  let t0 : Target := ⟨.readyQuery,b,s⟩
  let t1 : Target := ⟨.queryBelow,b,s1⟩
  let t2 : Target := ⟨.requestCompute (c.tape c.head),b,s1⟩
  let t3 : Target := ⟨.computeBelow (c.tape c.head),b,s2⟩
  let t4 : Target := ⟨.requestQuery,b',s2⟩
  let t5 : Target := ⟨.readyQuery,b',s2⟩
  have h01 : step t0 = some t1 := query_release table rows cells b s s1 firstCredit
  have h12 : step t1 = some t2 := query_intercept table rows cells c s1 hfits
  have h23 : step t2 = some t3 := compute_release table rows cells b _ s1 s2 secondCredit
  have h34 : step t3 = some t4 :=
    compute_intercept m rows cells c instruction dest s2 qfits hfits nextfits destfits edge move
  have h45 : step t4 = some t5 := query_return table rows cells b' s2
  change FirstExit step ready t0 t5 5
  refine ⟨by omega,?_,by trivial,?_⟩
  · simp only [run,h01,h12,h23,h34,h45,Option.bind_some]
  · intro i hp hi
    have choices : i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 := by omega
    rcases choices with h | h | h | h <;> subst i
    · exact ⟨t1,by simp [run,h01],by simp [ready,t1]⟩
    · exact ⟨t2,by simp [run,h01,h12],by simp [ready,t2]⟩
    · exact ⟨t3,by simp [run,h01,h12,h23],by simp [ready,t3]⟩
    · exact ⟨t4,by simp [run,h01,h12,h23,h34],by simp [ready,t4]⟩

/-- The halted column is itself an observable route. The destructive STM
    traversal may change Q rows before interception; the tape is untouched. -/
theorem compute_halt (m : Machine) (rows cells : Nat) (c : Configuration)
    (s : Supply) (qfits : c.state < rows) (hfits : c.head < cells)
    (halted : m c.state (c.tape c.head) = none) :
    advance (compileTable m rows) rows cells ⟨.computeBelow (c.tape c.head),encode c,s⟩ =
      some ⟨.stopped c.state,
        {encode c with q := (destructiveScan (encode c).q 0 rows).2},s⟩ := by
  have htable : tableLookup (compileTable m rows) c.state (c.tape c.head) = none := by
    rw [tableLookup_compile _ _ _ _ qfits, halted]
  have p := pair_halts (tableLookup (compileTable m rows)) rows cells c qfits hfits htable
  unfold pair at p
  rw [queryBall_correct cells c hfits] at p
  change computeBall (tableLookup (compileTable m rows)) rows cells (encode c) (c.tape c.head) = .halt at p
  simp only [advance]
  rw [bus_refines_native _ _ _ _ _ qfits hfits,p]
  simp [encode,destructiveScan_branch,scan_from_zero _ _ qfits]

theorem halt_first_exit (m : Machine) (rows cells : Nat) (c : Configuration)
    (qfits : c.state < rows) (hfits : c.head < cells)
    (halted : m c.state (c.tape c.head) = none)
    (s s1 s2 : Supply) (firstCredit : withdraw s = some s1)
    (secondCredit : withdraw s1 = some s2) :
    FirstExit (advance (compileTable m rows) rows cells) ready
      ⟨.readyQuery,encode c,s⟩
      ⟨.stopped c.state,{encode c with q := (destructiveScan (encode c).q 0 rows).2},s2⟩ 4 := by
  let table := compileTable m rows
  let step := advance table rows cells
  let b := encode c
  let t0 : Target := ⟨.readyQuery,b,s⟩
  let t1 : Target := ⟨.queryBelow,b,s1⟩
  let t2 : Target := ⟨.requestCompute (c.tape c.head),b,s1⟩
  let t3 : Target := ⟨.computeBelow (c.tape c.head),b,s2⟩
  let t4 : Target := ⟨.stopped c.state,{b with q := (destructiveScan b.q 0 rows).2},s2⟩
  have h01 : step t0 = some t1 := query_release table rows cells b s s1 firstCredit
  have h12 : step t1 = some t2 := query_intercept table rows cells c s1 hfits
  have h23 : step t2 = some t3 := compute_release table rows cells b _ s1 s2 secondCredit
  have h34 : step t3 = some t4 := compute_halt m rows cells c s2 qfits hfits halted
  change FirstExit step ready t0 t4 4
  refine ⟨by omega,?_,by trivial,?_⟩
  · simp only [run,h01,h12,h23,h34,Option.bind_some]
  · intro i hp hi
    have choices : i = 1 ∨ i = 2 ∨ i = 3 := by omega
    rcases choices with h | h | h <;> subst i
    · exact ⟨t1,by simp [run,h01],by simp [ready,t1]⟩
    · exact ⟨t2,by simp [run,h01,h12],by simp [ready,t2]⟩
    · exact ⟨t3,by simp [run,h01,h12,h23],by simp [ready,t3]⟩

theorem empty_query (table : List TransitionRow) (rows cells : Nat) (b : Board) :
    advance table rows cells ⟨.readyQuery,b,.reservoir 0⟩ =
      some ⟨.exhausted,b,.reservoir 0⟩ := rfl

theorem empty_compute (table : List TransitionRow) (rows cells : Nat) (b : Board) (v : Bool) :
    advance table rows cells ⟨.requestCompute v,b,.reservoir 0⟩ =
      some ⟨.exhausted,b,.reservoir 0⟩ := rfl

/-- Every successful finite source prefix has a concrete hopper phase
    trace of length 5*n, consuming precisely 2*n marble credits.
    The source path's existing finite-capacity obligations are unchanged. -/
theorem finite_reservoir_replay (m : Machine) (rows cells steps : Nat)
    (first last : Configuration)
    (sourcePath : SourcePath m rows cells steps first last)
    (remaining : Nat) :
    run (advance (compileTable m rows) rows cells) (5*steps)
      ⟨.readyQuery,encode first,.reservoir (2*steps+remaining)⟩ =
      some ⟨.readyQuery,encode last,.reservoir remaining⟩ := by
  induction sourcePath with
  | nil c => simp [run]
  | cons c instruction dest n last qfits hfits nextfits destfits edge move tail ih =>
      have count : 2*(n+1)+remaining = (2*n+remaining)+2 := by omega
      have total : 5*(n+1) = 5 + 5*n := by omega
      rw [count,total,run_append]
      let credits := 2*n+remaining
      have txn := pair_first_exit m rows cells c instruction dest
        qfits hfits nextfits destfits edge move
        (.reservoir (credits+2)) (.reservoir (credits+1)) (.reservoir credits) rfl rfl
      rw [txn.result]
      exact ih

/-- The table and tape prefix can be enlarged without changing the
    successful finite prefix; here both expanded and original runs are
    certified independently from the same native source path. -/
theorem finite_prefix_extend (m : Machine) (rows cells moreRows moreCells n : Nat)
    (first last : Configuration) (path : SourcePath m rows cells n first last)
    (rowGrowth : rows ≤ moreRows) (cellGrowth : cells ≤ moreCells) (remaining : Nat) :
    run (advance (compileTable m moreRows) moreRows moreCells) (5*n)
      ⟨.readyQuery,encode first,.reservoir (2*n+remaining)⟩ =
      some ⟨.readyQuery,encode last,.reservoir remaining⟩ :=
  finite_reservoir_replay m moreRows moreCells n first last
    (sourcePath_extend m first last path rowGrowth cellGrowth) remaining

theorem finite_prefix_halts (m : Machine) (rows cells n : Nat)
    (first last : Configuration) (path : SourcePath m rows cells n first last)
    (qfits : last.state < rows) (hfits : last.head < cells)
    (halted : m last.state (last.tape last.head) = none) (remaining : Nat) :
    run (advance (compileTable m rows) rows cells) (5*n+4)
      ⟨.readyQuery,encode first,.reservoir (2*n+(remaining+2))⟩ =
      some ⟨.stopped last.state,
        {encode last with q := (destructiveScan (encode last).q 0 rows).2},
        .reservoir remaining⟩ := by
  rw [run_append,finite_reservoir_replay m rows cells n first last path (remaining+2)]
  exact (halt_first_exit m rows cells last qfits hfits halted
    (.reservoir (remaining+2)) (.reservoir (remaining+1)) (.reservoir remaining) rfl rfl).result

/-- On an impossible neighbor outcome, marker and tape writes are already
    committed, but no new head marker exists. The board does not jump back
    to its pre-failure state. -/
theorem fault_effects (m : Machine) (rows cells : Nat) (c : Configuration)
    (instruction : Instruction)
    (qfits : c.state < rows) (hfits : c.head < cells)
    (nextfits : instruction.next < rows)
    (edge : m c.state (c.tape c.head) = some instruction) :
    faultBoard (compileTable m rows) rows cells (encode c) (c.tape c.head) =
      ⟨oneHot instruction.next, (fun _ => false),
       sourceTapeWrite c.tape c.head instruction.symbol⟩ := by
  have cleared : sourceTapeWrite (oneHot c.head) c.head false = (fun _ => false) := by
    rw [← tape_write_correspondence, clear_old_head]
  simp [faultBoard, encode, destructiveScan_branch, scan_from_zero _ _ qfits, scan_from_zero _ _ hfits,
    tableLookup_compile _ _ _ _ qfits, edge,
    destructive_rewrite_contract _ _ _ nextfits qfits, cleared, tape_write_correspondence]

/-- A concrete run from Pitt §4's three-state example on one input 1.
    State numbers are zero-based. The initial tape is 01000..., head=1. -/
def eraseUnary : Machine :=
  fun q b => match q,b with
    | 0,true => some ⟨0,true,.right⟩
    | 0,false => some ⟨1,false,.left⟩
    | 1,true => some ⟨1,false,.left⟩
    | 1,false => some ⟨2,false,.right⟩
    | _,_ => none

def unaryOne : Configuration := ⟨0,1,fun i => decide (i=1)⟩

def observe (t : Target) : Phase × Supply × List Bool × List Bool × List Bool :=
  (t.phase,t.supply,(List.range 3).map t.board.q,
    (List.range 3).map t.board.h,(List.range 3).map t.board.symbols)

def unaryRun (steps fuel cells : Nat) :=
  (run (advance (compileTable eraseUnary 3) 3 cells) steps
    ⟨.readyQuery,encode unaryOne,.reservoir fuel⟩).map observe

/-- Four source transitions, followed by a fifth Q/compute pair that halts.
    Ten marbles total. The destructively read STM state is *not* reset
    after the terminal interceptor; h and S are the relevant final state. -/
theorem unaryOne_halt :
    unaryRun 24 10 3 =
      some (.stopped 2,.reservoir 0,[true,true,false],[false,true,false],[false,false,false]) := rfl

theorem unaryOne_no_extra_ball :
    unaryRun 25 10 3 = none := rfl

/-- One credit too few: no fictitious extra marble appears at the hopper.
    The completed computation remains nonterminal (no stopped route). -/
theorem unaryOne_exhausted :
    unaryRun 23 9 3 =
      some (.exhausted,.reservoir 0,[false,false,true],[false,true,false],[false,false,false]) := rfl

/-- The first move in the example needs cell two. A two-cell board stores
    the attempted write and loses the active h marker, but cannot return. -/
theorem unaryOne_capacity :
    unaryRun 4 10 2 =
      some (.capacity,.reservoir 8,[true,false,false],[false,false,false],[false,true,false]) := rfl

/-- After the native contracts above, the common schema can be discharged
    on the bounded safe source domain. This is not a proof for computations
    that leave the chosen tape capacity. The unlimited supply assumption is
    explicit in encode/terminal; finite supply adequacy is established
    separately by finite_reservoir_replay. -/
noncomputable def safeRefinement (m : Machine) (rows cells : Nat) :
    PriorArt.Schema.Refinement (Domain m rows cells) Target where
  source := boundedSource m rows cells
  target := advance (compileTable m rows) rows cells
  ready := ready
  encode := fun a => start a.val
  terminal := fun a => terminal rows a.val
  readout := readout m rows cells
  bound := 5
  initialReadout := readout_start m rows cells
  terminalReadout := readout_terminal m rows cells
  readoutReady := readout_ready m rows cells
  readoutStops := readout_stops m rows cells
  transition := by
    intro a a' step
    obtain ⟨instruction,dest,edge,move,nextfits,destfits,eq⟩ :=
      source_transition m rows cells a a' step
    have fit := safe_now a
    refine ⟨5,by omega,?_⟩
    rw [eq]
    exact pair_first_exit m rows cells a.val instruction dest
      fit.1 fit.2.1 nextfits destfits edge move
      .externalPower .externalPower .externalPower rfl rfl
  halt := by
    intro a stop
    have fit := safe_now a
    refine ⟨4,by omega,?_⟩
    exact halt_first_exit m rows cells a.val fit.1 fit.2.1
      (source_halt m rows cells a stop) .externalPower .externalPower .externalPower rfl rfl

/-- Common halt/output theorem, with explicitly finite-safe domain.
    Its proof uses the checked native first exits, not an assumed
    synchronous source callback in the target. -/
theorem safe_halt_iff (m : Machine) (rows cells : Nat) (a f : Domain m rows cells) :
    PriorArt.Schema.SourceHalts (safeRefinement m rows cells) a f ↔
    PriorArt.Schema.TargetHalts (safeRefinement m rows cells) a f :=
  PriorArt.Schema.halt_iff _ _ _

#print axioms write_same
#print axioms actionBus_oneHot
#print axioms actionBus_head
#print axioms neighbor_empty
#print axioms bus_refines_native
#print axioms pair_first_exit
#print axioms halt_first_exit
#print axioms finite_reservoir_replay
#print axioms finite_prefix_extend
#print axioms finite_prefix_halts
#print axioms fault_effects
#print axioms unaryOne_halt
#print axioms unaryOne_exhausted
#print axioms unaryOne_capacity
#print axioms safeRefinement
#print axioms safe_halt_iff

end PriorArt.PittRefinement
