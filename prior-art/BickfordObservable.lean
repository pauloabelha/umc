import BickfordSchema
import Observable

/-!
# Bickford native board as an observable relational refinement

No canonical reordering of the final cyclic list is needed. We observe
a typed terminal outcome and independently decode the actual retained
station records of every physical cell. A capacity observation cannot be
mistaken for a halt. No logical tape is stored in the native board.
-/

namespace PriorArt.BickfordObservable
open PriorArt.BickfordRefinement PriorArt.BickfordSchema

inductive Outcome (n width : Nat) where
  | halted (head : Fin width) (bits : List Bool)
  | capacity (head : Fin width) (request : Destination n) (bits : List Bool)
  deriving DecidableEq, Repr

/-- Source observations include the head and all source tape symbols. -/
def observe (a : Tape n width) : Option (Outcome n width) :=
  match a.control with
  | .running _ _ => none
  | .halted i => some (.halted i ((List.finRange width).map a.tape))
  | .exhausted i request => some (.capacity i request ((List.finRange width).map a.tape))

/-- Decode each actual ring's retained bit. No default bit replaces a
missing station and no output is observed while a transaction is active. -/
def readout (state : BoardPhase n width) : Option (Outcome n width) :=
  match state with
  | .active _ _ _ => none
  | .ready b =>
    match b.control with
    | .running _ _ => none
    | .halted i => ((List.finRange width).mapM (readCell b)).map (.halted i)
    | .exhausted i request =>
      ((List.finRange width).mapM (readCell b)).map (.capacity i request)

theorem decodeList (positive : 0 < n) (a : Tape n width) (b : Board n width)
    (rel : Related a b) (ids : List (Fin width)) :
    ids.mapM (readCell b) = some (ids.map a.tape) := by
  induction ids with
  | nil => rfl
  | cons i ids ih =>
    simp [List.mapM_cons, readCell_correct positive a b rel i, ih]

theorem agrees (positive : 0 < n) (a : Tape n width) (state : BoardPhase n width)
    (rel : boardRelated a state) : readout state = observe a := by
  obtain ⟨b,rfl,rel⟩ := rel
  have decode := decodeList positive a b rel (List.finRange width)
  have ctrl := rel.1
  cases e : a.control <;> simp [observe,readout,←ctrl,e,decode]

/-- This is the actual primitive/wire-level board executor, not a
higher-level machine tick or a direct call to the source transition. -/
def refinement (table : Fin n → Bool → Rule n) (positive : 0 < n) :
    PriorArt.Observable.Refinement (Tape n width) (BoardPhase n width) (Outcome n width)
    where
  source := tapeStep table
  target := boardAdvance table
  related := boardRelated
  ready := boardReady
  bound := 2*tau n+4
  simulate := board_simulation table
  stops := by
    intro a b rel stop
    obtain ⟨board,rfl,h⟩ := rel
    exact terminal_stops table a board h stop
  observe := observe
  readout := readout
  readoutReady := by
    intro b o obs
    cases b with
    | ready board => trivial
    | active i cell other => simp [readout] at obs
  agrees := agrees positive

theorem observation_iff (table : Fin n → Bool → Rule n) (positive : 0 < n)
    (a : Tape n width) (o : Outcome n width) :
    (∃ k a', Common.run (tapeStep table) k a = some a' ∧ observe a' = some o) ↔
    (∃ k b', Common.run (boardAdvance table) k (.ready (compile a)) = some b' ∧
      readout b' = some o) :=
  PriorArt.Observable.observation_iff (refinement table positive) a (.ready (compile a)) o
    ⟨compile a,rfl,compile_related a⟩

#print axioms decodeList
#print axioms agrees
#print axioms refinement
#print axioms observation_iff

end PriorArt.BickfordObservable
