import BickfordRefinement
import Common

/-!
# Native Bickford cell at primitive-step granularity

An earlier independent reconstruction evaluates a fixed number of primitive
switch crossings to complete a cell transaction. Here each native double
switch crossing is a separate step, followed by an explicit fixed-wire hop
at a ring exit. A full cell consists of one or two ring traversals.
The wire-hop count is semantic route events, not measured transport time.
-/

namespace PriorArt.BickfordSchema
open PriorArt.Bickford PriorArt.BickfordRefinement PriorArt.Common

inductive Phase (n : Nat) where
  | active (ring : Config)
  | completed (outlet : Destination n) (stations : List Station)
  deriving Repr

def advance (table : Fin n → Bool → Rule n) : Step (Phase n)
  | .completed _ _ => none
  | .active c =>
    match c.port with
    | .exit _ =>
      match follow table c with
      | some (.finish out) => some (.completed out c.ring)
      | some (.reenter d) => some (.active (reenter d c))
      | none => none
    | _ => some (.active (Bickford.step c))

def ready : Phase n → Prop
  | .active _ => False
  | .completed _ _ => True

theorem internal_advance (table : Fin n → Bool → Rule n) (c : Config)
    (notExit : ∀ rail, c.port ≠ .exit rail) :
    advance table (.active c) = some (.active (Bickford.step c)) := by
  cases c with
  | mk ring port =>
    cases port <;> try rfl
    case exit rail => exact (notExit rail rfl).elim

/-- No wire-hop happens during a primitive ring prefix. -/
theorem ring_prefix (table : Fin n → Bool → Rule n) (d : Door n)
    (b : Bool) (ids : List Nat) (len : ids.length = 3*n)
    (mem : doorId d ∈ ids) (k : Nat) (le : k ≤ tau n) :
    Common.run (advance table) k (.active (initial ids d b)) =
      some (.active (Bickford.run k (initial ids d b))) := by
  induction k with
  | zero => rfl
  | succ k ih =>
    rw [show k+1 = k+1 by rfl, Common.run_append, ih (by omega)]
    change Common.run (advance table) 1 (.active (Bickford.run k (initial ids d b))) = _
    rw [show Bickford.run (k+1) (initial ids d b) =
      Bickford.run 1 (Bickford.run k (initial ids d b)) by rw [Bickford.run_add]]
    have h := internal_advance table _
      (oneVisit_notEarlier n d b ids len mem k (by omega))
    simp [Common.run,h,Bickford.run]

theorem ring_exit (table : Fin n → Bool → Rule n) (d : Door n)
    (b : Bool) (ids : List Nat) (len : ids.length = 3*n)
    (mem : doorId d ∈ ids) :
    Common.run (advance table) (tau n) (.active (initial ids d b)) =
      some (.active ⟨(anchor (doorId d) ids).map (clean (!b)), .exit (!b)⟩) := by
  rw [ring_prefix table d b ids len mem _ (Nat.le_refl _), oneVisit n d b ids len mem]

theorem finish_wire (table : Fin n → Bool → Rule n) (c : Config)
    (rail : Bool) (exitPort : c.port = .exit rail) (out : Destination n)
    (route : follow table c = some (.finish out)) :
    advance table (.active c) = some (.completed out c.ring) := by
  simp [advance,exitPort,route]

theorem restore_wire (table : Fin n → Bool → Rule n) (c : Config)
    (rail : Bool) (exitPort : c.port = .exit rail) (d : Door n)
    (route : follow table c = some (.reenter d)) :
    advance table (.active c) = some (.active (reenter d c)) := by
  simp [advance,exitPort,route]

/-- Completed observations have no successors. A successful trace to
a completed configuration is consequently its first completed exit. -/
theorem first_of_complete (table : Fin n → Bool → Rule n)
    (start : Phase n) (out : Destination n) (stations : List Station)
    (k : Nat) (positive : 0 < k)
    (path : Common.run (advance table) k start = some (.completed out stations)) :
    FirstExit (advance table) ready start (.completed out stations) k := by
  refine ⟨positive,path,trivial,?_⟩
  intro i _ lt
  obtain ⟨v,p⟩ := run_prefix path (by omega : i ≤ k)
  refine ⟨v,p,?_⟩
  cases v with
  | active c => simp [ready]
  | completed o s =>
    have split : k = i + (k-i) := by omega
    have tail := path
    rw [split,Common.run_append,p] at tail
    have pos : 0 < k-i := by omega
    obtain ⟨j,eq⟩ : ∃ j, k-i = j+1 := ⟨k-i-1,by omega⟩
    rw [eq] at tail
    simp [Common.run,advance] at tail

/-- A fully specified cell transaction at native granularities:
τ switch crossings and one wire event if the bit changes; otherwise
2τ switch crossings and two wire events. Every intermediate state is an
actual ring configuration and its local switch transition. No source
step or completed macro evaluator is used in advance. -/
theorem cell_firstExit (table : Fin n → Bool → Rule n) (q : Fin n)
    (b : Bool) (order : List Nat) (valid : order.Perm (List.range (3*n))) :
    ∃ ids' : List Nat, ids'.Perm order ∧
      FirstExit (advance table) ready
        (.active (initial order (.read q) b))
        (.completed (table q b).next (ids'.map (clean (table q b).write)))
        (if (table q b).write = !b then tau n + 1 else 2*tau n + 2) := by
  have mem : doorId (Door.read q) ∈ order :=
    valid.mem_iff.mpr (List.mem_range.mpr (doorId_bound (.read q)))
  have len : order.length = 3*n := valid.length_eq.trans List.length_range
  let ids := anchor (doorId (Door.read q)) order
  have per : ids.Perm order := by
    simpa [ids,anchor] using anchorBy_perm (doorId (Door.read q)) id [] order
  have len' : ids.length = 3*n := per.length_eq.trans len
  have h₁ := ring_exit table (.read q) b order len mem
  have route := followVisit table (.read q) (!b) order mem
  by_cases w : (table q b).write = !b
  · simp only [wire,Bool.not_not,if_pos w] at route
    refine ⟨ids,per,?_⟩
    rw [if_pos w, w]
    apply first_of_complete
    · unfold tau; omega
    · rw [Common.run_append,h₁]
      simp [Common.run,finish_wire table _ (!b) rfl _ route]
      rfl
  · let d : Door n := .restore q b
    have mem' : doorId d ∈ ids :=
      (per.trans valid).mem_iff.mpr (List.mem_range.mpr (doorId_bound d))
    have restore := ring_exit table d (!b) ids len' mem'
    have done := followVisit table d b ids mem'
    simp only [Bool.not_not] at restore
    simp only [wire,Bool.not_not,if_neg w] at route
    have wb : (table q b).write = b := by
      cases b
      case false => cases h : (table q false).write <;> simp_all
      case true => cases h : (table q true).write <;> simp_all
    have per' : (anchor (doorId d) ids).Perm ids := by
      simpa [anchor] using anchorBy_perm (doorId d) id [] ids
    refine ⟨anchor (doorId d) ids,per'.trans per,?_⟩
    rw [if_neg w, wb]
    apply first_of_complete
    · unfold tau; omega
    · rw [show 2*tau n+2 = tau n + (1 + (tau n+1)) by omega,
        Common.run_append,h₁]
      simp only [Option.bind_some]
      rw [Common.run_append]
      rw [show Common.run (advance table) 1
        (.active ⟨ids.map (clean (!b)), .exit (!b)⟩) =
        some (.active (reenter d ⟨ids.map (clean (!b)), .exit (!b)⟩)) by
          have hw := restore_wire table ⟨ids.map (clean (!b)), .exit (!b)⟩ (!b) rfl d route
          simp [Common.run,hw]]
      simp only [Option.bind_some]
      rw [reenterVisit,Common.run_append,restore]
      simp only [Option.bind_some]
      have hw := finish_wire table ⟨(anchor (doorId d) ids).map (clean b), .exit b⟩ b rfl
        (table q b).next (by simpa [wire,d] using done)
      simp [Common.run,hw]

/-- During a cell transaction the active ring is removed from the
passive store; the single head address is a physical position. No
duplicate copy of its switch bits remains available to the executor. -/
inductive BoardPhase (n width : Nat) where
  | ready (board : Board n width)
  | active (head : Fin width) (cell : Phase n) (other : Fin width → List Station)

def boardAdvance (table : Fin n → Bool → Rule n) : Step (BoardPhase n width)
  | .ready b =>
    match b.control with
    | .running i q =>
      some (.active i (.active (enterFrom (.read q) (b.rings i)))
        (overwrite b.rings i []))
    | _ => none
  | .active i (.completed out stations) other =>
    some (.ready ⟨nextControl i out, overwrite other i stations⟩)
  | .active i (.active c) other =>
    (advance table (.active c)).map (fun cell => .active i cell other)

def boardReady : BoardPhase n width → Prop
  | .ready _ => True
  | .active _ _ _ => False

def boardRelated (a : Tape n width) (b : BoardPhase n width) : Prop :=
  ∃ board, b = .ready board ∧ Related a board

/-- A successful local primitive path lifts to the active cell while
all other physical cells are preserved untouched. -/
theorem liftCellRun (table : Fin n → Bool → Rule n)
    (i : Fin width) (other : Fin width → List Station) (k : Nat) (s f : Phase n)
    (path : Common.run (advance table) k s = some f) :
    Common.run (boardAdvance table) k (.active i s other) =
      some (.active i f other) := by
  induction k generalizing s with
  | zero =>
    have eq : s = f := Option.some.inj path
    subst s
    rfl
  | succ k ih =>
    cases s with
    | completed out sites => simp [Common.run,advance] at path
    | active c =>
      cases h : advance table (.active c) with
      | none => simp [Common.run,h] at path
      | some t =>
        have tail : Common.run (advance table) k t = some f := by
          simpa [Common.run,h] using path
        simp only [Common.run,boardAdvance,h,Option.map_some,Option.bind_some]
        exact ih t tail

/-- One dispatch wire, the proved primitive cell transaction, and one
neighbor/terminal wire. All actual internal transitions are exposed,
and completion occurs at the first next ready board checkpoint. -/
theorem board_firstExit (table : Fin n → Bool → Rule n)
    (a a' : Tape n width) (b : Board n width)
    (rel : Related a b) (source : tapeStep table a = some a') :
    ∃ k b', k ≤ 2*tau n + 4 ∧ Related a' b' ∧
      FirstExit (boardAdvance table) boardReady (.ready b) (.ready b') k := by
  rcases a with ⟨control, bits⟩
  rcases b with ⟨bc, rings⟩
  obtain ⟨eq,mem⟩ := rel
  change control = bc at eq
  subst bc
  cases control with
  | halted i => simp [tapeStep] at source
  | exhausted i request => simp [tapeStep] at source
  | running i q =>
    have sa : a' = ⟨nextControl i (table q (bits i)).next,
      overwrite bits i (table q (bits i)).write⟩ :=
      (Option.some.inj source).symm
    subst a'
    obtain ⟨order,valid,stored⟩ := mem i
    change rings i = order.map (clean (bits i)) at stored
    obtain ⟨ids',per,first⟩ := cell_firstExit table q (bits i) order valid
    let len := if (table q (bits i)).write = !(bits i) then tau n+1 else 2*tau n+2
    let other := overwrite rings i []
    let startCell : Phase n := .active (initial order (.read q) (bits i))
    let finishCell : Phase n := .completed (table q (bits i)).next
      (ids'.map (clean (table q (bits i)).write))
    let target : Board n width := ⟨nextControl i (table q (bits i)).next,
      overwrite other i (ids'.map (clean (table q (bits i)).write))⟩
    have dispatch : Common.run (boardAdvance table) 1
      (.ready ⟨.running i q,rings⟩) = some (.active i startCell other) := by
        simp [Common.run,boardAdvance,startCell,other,stored,enterFrom_clean]
    have middle := liftCellRun table i other len startCell finishCell first.result
    have complete : Common.run (boardAdvance table) 1
      (.active i finishCell other) = some (.ready target) := by rfl
    refine ⟨1+len+1,target,?_,?_,?_⟩
    · dsimp [len]; split <;> omega
    · constructor
      · rfl
      · intro j
        by_cases same : j = i
        · subst j
          refine ⟨ids',per.trans valid,?_⟩
          simp [target,overwrite]
        · obtain ⟨ids,v,h⟩ := mem j
          refine ⟨ids,v,?_⟩
          simpa [target,other,overwrite,same] using h
    · refine ⟨by omega,?_,trivial,?_⟩
      · rw [Common.run_append,Common.run_append,dispatch]
        simp only [Option.bind_some]
        rw [middle]
        exact complete
      · intro j pos lt
        have le : j-1 ≤ len := by omega
        obtain ⟨middleState,p⟩ := run_prefix first.result le
        have lifted := liftCellRun table i other (j-1) startCell middleState p
        have eqj : j = 1+(j-1) := by omega
        refine ⟨.active i middleState other,?_,by simp [boardReady]⟩
        rw [eqj,Common.run_append,dispatch]
        simpa [Option.bind_some] using lifted

/-- There is a genuine common Simulation at primitive/explicit-wire
granularity, not a source macro tick disguised as a primitive. -/
theorem board_simulation (table : Fin n → Bool → Rule n) :
    Simulation (tapeStep (width := width) table) (boardAdvance table)
      boardRelated boardReady (2*tau n+4) := by
  constructor
  · intro a b rel
    obtain ⟨board,rfl,_⟩ := rel
    trivial
  · intro a a' b source rel
    obtain ⟨board,rfl,rel⟩ := rel
    obtain ⟨k,b',bound,rel',first⟩ := board_firstExit table a a' board rel source
    exact ⟨k,.ready b',bound,first,⟨b',rfl,rel'⟩⟩

/-- Every finite source prefix is replayed in individual switch crossings
and explicit wire hops on the active physical cell. -/
theorem board_primitive_prefix (table : Fin n → Bool → Rule n)
    (a a' : Tape n width) (steps : Nat)
    (path : Common.run (tapeStep table) steps a = some a') :
    ∃ k b, steps ≤ k ∧ k ≤ (2*tau n+4)*steps ∧
      Common.run (boardAdvance table) k (.ready (compile a)) = some (.ready b) ∧
      Related a' b := by
  obtain ⟨k,target,lo,hi,trace,rel⟩ :=
    (board_simulation (width := width) table).simulate path
      (show boardRelated a (.ready (compile a)) from ⟨_,rfl,compile_related a⟩)
  obtain ⟨b,rfl,r⟩ := rel
  exact ⟨k,b,lo,hi,trace,r⟩

/-- A terminal control has no board successor. This checks the native
stop rather than assuming a depleted experiment is successful. -/
theorem terminal_stops (table : Fin n → Bool → Rule n)
    (a : Tape n width) (b : Board n width) (rel : Related a b)
    (stop : tapeStep table a = none) :
    boardAdvance table (.ready b) = none := by
  rcases a with ⟨ac,bits⟩
  rcases b with ⟨bc,rings⟩
  have eq := rel.1
  change ac = bc at eq
  subst bc
  cases ac <;> simp_all [tapeStep,boardAdvance]

/-- A ready observation cannot occur in the middle of a local transaction.
Factor the target path at its first proved ready checkpoint and reflect
the remaining suffix inductively. This is a relational counterpart to
Schema.reflect: it does not require an artificial canonical reset of
the cyclic-list representation. -/
theorem board_ready_reflect (table : Fin n → Bool → Rule n)
    (a : Tape n width) (b target : Board n width) (rel : Related a b)
    (k : Nat) (path : Common.run (boardAdvance table) k (.ready b) =
      some (.ready target)) :
    ∃ steps a', Common.run (tapeStep table) steps a = some a' ∧ Related a' target := by
  induction k using Nat.strongRecOn generalizing a b with
  | ind k ih =>
    cases k with
    | zero =>
      have same := Option.some.inj path
      cases same
      exact ⟨0,a,rfl,rel⟩
    | succ j =>
      cases source : tapeStep table a with
      | none =>
        have h := terminal_stops table a b rel source
        simp [Common.run,h] at path
      | some next =>
        obtain ⟨m,b',_,rel',first⟩ :=
          board_firstExit table a next b rel source
        have le : m ≤ j+1 := by
          by_cases h : m ≤ j+1
          · exact h
          · obtain ⟨s,p,nr⟩ := first.internal (j+1) (by omega) (by omega)
            rw [path] at p
            have e := Option.some.inj p
            have r : boardReady (.ready target) := trivial
            exact (nr (e ▸ r)).elim
        have tail := path
        have decomp : j+1 = m + (j+1-m) := by omega
        rw [decomp,Common.run_append,first.result] at tail
        have pos := first.positive
        obtain ⟨steps,a',sourcePath,relation⟩ :=
          ih (j+1-m) (by omega) next b' rel' tail
        exact ⟨steps+1,a',by simpa [Common.run,source] using sourcePath,relation⟩

/-- Logical data decoded from one ready physical board is unique. -/
theorem related_unique (positive : 0 < n) (a a' : Tape n width)
    (b : Board n width) (h : Related a b) (h' : Related a' b) : a = a' := by
  have ctrl := h.1.trans h'.1.symm
  have tape : a.tape = a'.tape := by
    funext i
    exact Option.some.inj ((readCell_correct positive a b h i).symm.trans
      (readCell_correct positive a' b h' i))
  cases a; cases a'
  cases ctrl; cases tape; rfl

/-- Halt and output equivalence for complete primitive traces. True
halt is a distinguished external state, not a capacity outcome. -/
theorem primitive_halt_iff (table : Fin n → Bool → Rule n)
    (positive : 0 < n) (a f : Tape n width) (head : Fin width) :
    ((∃ steps, Common.run (tapeStep table) steps a = some f) ∧ f.control = .halted head) ↔
    (∃ k b, Common.run (boardAdvance table) k (.ready (compile a)) =
      some (.ready b) ∧ b.control = .halted head ∧ Related f b) := by
  constructor
  · rintro ⟨⟨steps,path⟩,halt⟩
    obtain ⟨k,b,_,_,trace,rel⟩ := board_primitive_prefix table a f steps path
    exact ⟨k,b,trace,rel.1.symm.trans halt,rel⟩
  · rintro ⟨k,b,path,halt,rel⟩
    obtain ⟨steps,a',trace,rel'⟩ :=
      board_ready_reflect table a (compile a) b (compile_related a) k path
    have same := related_unique positive a' f b rel' rel
    subst f
    exact ⟨⟨steps,trace⟩,rel.1.trans halt⟩

theorem primitive_capacity_iff (table : Fin n → Bool → Rule n)
    (positive : 0 < n) (a f : Tape n width) (head : Fin width)
    (requested : Destination n) :
    ((∃ steps, Common.run (tapeStep table) steps a = some f) ∧
      f.control = .exhausted head requested) ↔
    (∃ k b, Common.run (boardAdvance table) k (.ready (compile a)) =
      some (.ready b) ∧ b.control = .exhausted head requested ∧ Related f b) := by
  constructor
  · rintro ⟨⟨steps,path⟩,cap⟩
    obtain ⟨k,b,_,_,trace,rel⟩ := board_primitive_prefix table a f steps path
    exact ⟨k,b,trace,rel.1.symm.trans cap,rel⟩
  · rintro ⟨k,b,path,cap,rel⟩
    obtain ⟨steps,a',trace,rel'⟩ :=
      board_ready_reflect table a (compile a) b (compile_related a) k path
    have same := related_unique positive a' f b rel' rel
    subst f
    exact ⟨⟨steps,trace⟩,rel.1.trans cap⟩

/-- A source convention matching the customary partial instruction
table: an absent instruction halts without writing. The compiled
transition selects the restoration mouth, flipping the cell twice. -/
def haltTable (m : Fin n → Bool → Option (Rule n)) (q : Fin n) (b : Bool) :
    Rule n :=
  (m q b).getD ⟨b,.halt⟩

theorem haltTable_noWrite (m : Fin n → Bool → Option (Rule n))
    (q : Fin n) (b : Bool) (halt : m q b = none)
    (order : List Nat) (valid : order.Perm (List.range (3*n))) :
    ∃ ids' : List Nat, ids'.Perm order ∧
      FirstExit (advance (haltTable m)) ready
        (.active (initial order (.read q) b))
        (.completed .halt (ids'.map (clean b))) (2*tau n+2) := by
  obtain ⟨ids',per,first⟩ := cell_firstExit (haltTable m) q b order valid
  refine ⟨ids',per,?_⟩
  cases b <;> simpa [haltTable,halt] using first

#print axioms ring_prefix
#print axioms ring_exit
#print axioms cell_firstExit
#print axioms liftCellRun
#print axioms board_firstExit
#print axioms board_simulation
#print axioms board_primitive_prefix
#print axioms board_ready_reflect
#print axioms related_unique
#print axioms primitive_halt_iff
#print axioms primitive_capacity_iff
#print axioms haltTable_noWrite

end PriorArt.BickfordSchema
