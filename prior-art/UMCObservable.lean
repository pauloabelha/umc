import Observable
import MemoryFamily
import Interop
import Direct
import Full
import Footprint

/-!
# UMC: a native primitive execution as an Observable refinement

The target is the existing UMC step function, not an instruction
interpreter. A one-bit annotation observes whether the most recent
primitive step crossed a cell boundary (or reached a terminal). It
does not affect the next native step; projection erases it exactly.
-/
namespace PriorArt.UMCObservable
open Common
open FixedNeighbor FixedNeighbor.SignedReplay

/-- Package the exact native position and store as a Common.Step. -/
def rawStep [DecidableEq Cell] (wire : Wire Cell Terminal) :
    Step (Pos Cell Terminal × Store Cell) :=
  fun c => FixedNeighbor.step wire c.1 c.2

theorem raw_run_iff [DecidableEq Cell] (wire : Wire Cell Terminal)
    {k : Nat} {p q : Pos Cell Terminal} {s t : Store Cell} :
    run (rawStep wire) k (p,s) = some (q,t) ↔ Steps wire k p s q t := by
  constructor
  · intro h
    induction k generalizing p s with
    | zero =>
      have e : (p,s) = (q,t) := Option.some.inj h
      obtain ⟨rfl,rfl⟩ := Prod.mk.inj e
      exact .nil _ _
    | succ k ih =>
      cases e : FixedNeighbor.step wire p s with
      | none => simp [run,rawStep,e] at h
      | some next =>
        rcases next with ⟨p',s'⟩
        apply Steps.more e
        apply ih
        simpa [run,rawStep,e] using h
  · intro path
    induction path with
    | nil => rfl
    | more act _ ih =>
      simp [run,rawStep,act,ih]

/-- Cell-boundary sensor. Crossing between distinct cells or entering a
terminal is a completed local traversal. The sensor reads position only. -/
def crossed [DecidableEq Cell] (old next : Pos Cell Terminal) : Bool :=
  match old, next with
  | .inlet a _, .inlet b _ => decide (a ≠ b)
  | _, .terminal _ => true
  | .terminal _, .inlet _ _ => false

structure TraceState (Cell Terminal : Type) where
  pos : Pos Cell Terminal
  store : Store Cell
  boundary : Bool

/-- No action depends on the boundary observation. -/
def targetStep [DecidableEq Cell] (wire : Wire Cell Terminal) :
    Step (TraceState Cell Terminal) :=
  fun c => (FixedNeighbor.step wire c.pos c.store).map
    fun (q,t) => ⟨q,t,crossed c.pos q⟩

def erase (b : TraceState Cell Terminal) : Pos Cell Terminal × Store Cell :=
  (b.pos,b.store)

/-- One-step correspondence to the original native execution, including
terminal failure; the extra annotation is demonstrably read-only. -/
theorem erase_step [DecidableEq Cell] (wire : Wire Cell Terminal)
    (b : TraceState Cell Terminal) :
    (targetStep wire b).map erase = rawStep wire (erase b) := by
  cases h : FixedNeighbor.step wire b.pos b.store with
  | none => simp [targetStep,h,rawStep,erase]
  | some pair =>
    rcases pair with ⟨p,s⟩
    simp [targetStep,h,rawStep,erase]

theorem erase_run [DecidableEq Cell] (wire : Wire Cell Terminal)
    (k : Nat) (b : TraceState Cell Terminal) :
    (run (targetStep wire) k b).map erase = run (rawStep wire) k (erase b) := by
  induction k generalizing b with
  | zero => rfl
  | succ k ih =>
    cases e : targetStep wire b with
    | none =>
      have h := erase_step wire b
      simp [e] at h
      simp [run,e,← h]
    | some b' =>
      have h := erase_step wire b
      simp [e] at h
      simp [run,e,← h,ih]

/-- Every raw run has a lift with the boundary observations. The lift
never supplies another position or modifies the retained store. -/
theorem lift_run [DecidableEq Cell] (wire : Wire Cell Terminal)
    (k : Nat) (b : TraceState Cell Terminal) (f : Pos Cell Terminal × Store Cell)
    (path : run (rawStep wire) k (erase b) = some f) :
    ∃ c, run (targetStep wire) k b = some c ∧ erase c = f := by
  have h := erase_run wire k b
  rw [path] at h
  cases e : run (targetStep wire) k b with
  | none => simp [e] at h
  | some c =>
    rw [e] at h
    simp only [Option.map_some,Option.some.injEq] at h
    exact ⟨c,rfl,h⟩

/-- Position belongs to cell a, not to a terminal or neighboring cell. -/
def Inside (a : Cell) : Pos Cell Terminal → Prop
  | .inlet b _ => b = a
  | .terminal _ => False

def Ready (b : TraceState Cell Terminal) : Prop :=
  b.boundary = true ∨ ∃ z, b.pos = .terminal z

/-- An actual native Within relation guarantees all proper
positive-length positions still lie in the cell, with no boundary event.
The final annotation is not prescribed by this lemma. -/
theorem within_prefix [DecidableEq Cell] {wire : Wire Cell Terminal} {a : Cell}
    {k : Nat} {p q : Pos Cell Terminal} {s t : Store Cell}
    (h : Within wire a k p s q t) {i : Nat} (hi : i < k) (b : Bool) :
    ∃ port u, run (targetStep wire) i ⟨p,s,b⟩ =
      some ⟨.inlet a port,u,if i = 0 then b else false⟩ := by
  induction h generalizing i b with
  | nil => omega
  | @more n p s mid smid fin sfin inside move rest ih =>
    cases i with
    | zero => exact ⟨p,s,rfl⟩
    | succ i =>
      have hlt : i < n := by omega
      cases rest with
      | nil => omega
      | @more l p' s' mid' smid' fin' sfin' inside' move' rest' =>
        obtain ⟨port,u,sub⟩ := ih (i := i) hlt false
        refine ⟨port,u,?_⟩
        simp only [run,targetStep,move,Option.map_some,Option.bind_some]
        simp only [crossed,ne_eq,not_true_eq_false,decide_false]
        simpa using sub

/-- The final step is the first boundary exit: unlike a native
Steps endpoint alone, Within excludes an earlier exit. -/
theorem within_finish [DecidableEq Cell] {wire : Wire Cell Terminal} {a : Cell}
    {k : Nat} {p q : Pos Cell Terminal} {s t : Store Cell}
    (h : Within wire a k p s q t) (positive : 0 < k)
    (leaves : ¬ Inside a q) (b : Bool) :
    run (targetStep wire) k ⟨p,s,b⟩ = some ⟨q,t,true⟩ := by
  induction h generalizing b with
  | nil => omega
  | @more n p s mid smid fin sfin inside move rest ih =>
    cases rest with
    | nil =>
      have cross : crossed (.inlet a p) mid = true := by
        cases mid with
        | terminal => rfl
        | inlet d port =>
          change d ≠ a at leaves
          simp [crossed,Ne.symm leaves]
      simp [run,targetStep,move,cross]
    | @more l p' s' mid' smid' fin' sfin' inside' move' rest' =>
      simp only [run,targetStep,move,Option.map_some,Option.bind_some]
      simp only [crossed,ne_eq]
      exact ih (by omega) leaves false

/-- Lift the actual first-exit relation from the UMC native proof.
Ready is an observation of the previous cell crossing, not a source
state, oracle, or condition on the stored tape. -/
theorem within_first_exit [DecidableEq Cell] {wire : Wire Cell Terminal} {a : Cell}
    {k : Nat} {p q : Pos Cell Terminal} {s t : Store Cell}
    (h : Within wire a k p s q t) (positive : 0 < k)
    (leaves : ¬ Inside a q) (b : Bool) :
    FirstExit (targetStep wire) Ready ⟨p,s,b⟩ ⟨q,t,true⟩ k := by
  refine ⟨positive,within_finish h positive leaves b,Or.inl rfl,?_⟩
  intro i hp hi
  obtain ⟨port,u,trace⟩ := within_prefix h hi b
  have ne : i ≠ 0 := by omega
  simp only [ne,if_false] at trace
  exact ⟨⟨.inlet a port,u,false⟩,trace,by simp [Ready]⟩

/-! ## Fixed seven-state four-symbol universal line -/

namespace UniversalLine

inductive Source where
  | active (c : FixedNeighbor.SignedReplay.Config)
  | done (t : Int → Sym)

/-- The source is the actual fixed Minsky table already used by the native
proof. A halt is explicit, rather than stopping at an active halt row. -/
def sourceStep : Step Source
  | .done _ => none
  | .active c => some <|
    match instruction (output c) with
    | none => .done c.tape
    | some (d,q) => .active (successor c d q)

abbrev Target := TraceState Int Stop

def encode : Source → Target
  | .active c => ⟨lineInlet c,lineStore c.tape,true⟩
  | .done t => ⟨.terminal .halt,lineStore t,true⟩

def related (a : Source) (b : Target) : Prop := b = encode a

/-- Output uses the native physical readout (two observed bits per bank).
A distinct invalid terminal observation cannot masquerade as a successful
halt; the exact relation excludes such terminals from a valid run. -/
def readout : Target → Option (Stop × (Int → Sym))
  | ⟨.terminal z,s,_⟩ => some (z,lineRead s)
  | _ => none

def observe : Source → Option (Stop × (Int → Sym))
  | .done t => some (.halt,t)
  | _ => none

/-- Entire fixed universal line instantiates the common refinement
schema for its native machine table, using its existing 28 local
cell certificates to obtain the Within proof. -/
def refinement : Observable.Refinement Source Target (Stop × (Int → Sym)) where
  source := sourceStep
  target := targetStep lineWire
  related := related
  ready := Ready
  bound := 1500
  simulate := {
    initialReady := by
      intro a b rel
      subst b
      cases a <;> exact Or.inl rfl
    localStep := by
      intro a a' b src rel
      subst b
      cases a with
      | done t => cases src
      | active c =>
        obtain ⟨k,pos,cap,walk⟩ := unbounded_transaction c
        cases kind : instruction (output c) with
        | none =>
          simp [sourceStep,kind] at src
          subst a'
          rw [kind,halt_write c kind] at walk
          exact ⟨k,_,cap,within_first_exit walk pos (by simp [Inside]) true,rfl⟩
        | some a =>
          rcases a with ⟨d,q⟩
          simp [sourceStep,kind] at src
          subst a'
          rw [kind] at walk
          have leaves : ¬ Inside c.head (lineInlet (successor c d q)) := by
            cases d <;> simp [Inside,lineInlet,successor,motion] <;> omega
          exact ⟨k,_,cap,within_first_exit walk pos leaves true,rfl⟩
  }
  stops := by
    intro a b rel stopped
    subst b
    cases a with
    | active c =>
      simp only [sourceStep,Option.some_ne_none] at stopped
    | done t => rfl
  observe := observe
  readout := readout
  readoutReady := by
    intro b o obs
    rcases b with ⟨p,s,k⟩
    cases p with
    | inlet x port => cases obs
    | terminal z => exact Or.inr ⟨z,rfl⟩
  agrees := by
    intro a b rel
    subst b
    cases a with
    | active c => rfl
    | done t => simp [readout,encode,observe,lineRead_store]

theorem exact_observation (a : Source) (o : Stop × (Int → Sym)) :
    (∃ k a', run sourceStep k a = some a' ∧ observe a' = some o) ↔
    (∃ n b', run (targetStep lineWire) n (encode a) = some b' ∧ readout b' = some o) :=
  Observable.observation_iff refinement a (encode a) o rfl

/-- Exact equality to the preexisting unbounded primitive result relation.
This theorem prevents a transducer at the common-schema boundary from
inventing a successful result not present in the original marble graph. -/
theorem native_observation (c : FixedNeighbor.SignedReplay.Config) (y : Tape) :
    (∃ n b', run (targetStep lineWire) n (encode (.active c)) = some b' ∧
      readout b' = some (.halt,y)) ↔ UnboundedResult c y := by
  constructor
  · rintro ⟨k, b, path, observed⟩
    rcases b with ⟨p,s,bb⟩
    cases p with
    | inlet x i => cases observed
    | terminal z =>
      simp only [readout, Option.some.injEq, Prod.mk.injEq] at observed
      obtain ⟨rfl,readEq⟩ := observed
      have h := erase_run lineWire k (encode (.active c))
      rw [path] at h
      have raw : run (rawStep lineWire) k (lineInlet c,lineStore c.tape) =
          some (.terminal .halt,s) := h.symm
      exact ⟨k,s,(raw_run_iff _).mp raw,readEq⟩
  · rintro ⟨k,s,path,obs⟩
    obtain ⟨b,trace,erased⟩ := lift_run lineWire k (encode (.active c))
      (.terminal .halt,s) ((raw_run_iff _).mpr path)
    rcases b with ⟨p,t,bb⟩
    obtain ⟨rfl,rfl⟩ := Prod.mk.inj erased
    exact ⟨k,_,trace,by simp [readout,obs]⟩

/-- The actual common observation theorem reflects the native table
relation, with ordinary finite source steps and a separate halt event. -/
theorem table_observation (a : Start) (y : Tape) :
    (∃ k a', run sourceStep k (.active a.config) = some a' ∧
      observe a' = some (.halt,y)) ↔ TableResult a y := by
  exact (exact_observation _ _).trans ((native_observation _ _).trans
    (unbounded_exact a y).symm)

/-- Any observed success has a native finite board witness, and every
sufficiently large extension gives the same result. Uses the existing
uniform native memory-extension theorem, not a conjectured finite tape. -/
theorem memory_extension (a : Start) (y : Tape) :
    (∃ n b', run (targetStep lineWire) n (encode (.active a.config)) = some b' ∧
      readout b' = some (.halt,y)) ↔ AllLarger a y := by
  exact (native_observation _ _).trans
    ((main_theorem a y).2.1.trans (main_theorem a y).2.2)

/-- At the source-program level the already-proved universal compilation
is preserved by the common refinement. The fixed native graph remains
the target for every binary program and finite input. -/
theorem arbitrary_program {n : Nat} (M : Cocke.Machine n)
    (t : Cocke.Ordinary.Config n) (r : Nat) (b : Cocke.Ordinary.Bounded t r)
    (f : Cocke.Config n) :
    Seven.result M t f ↔
    ∃ y, (∃ k v, run (targetStep lineWire) k
      (encode (.active (Seven.loadMachine M t r).config)) = some v ∧
      readout v = some (.halt,y)) ∧ Seven.Decodes y (Seven.report f) := by
  have h := ((Seven.universal M b).2.2.1 f)
  constructor
  · intro src
    obtain ⟨y,path,dec⟩ := h.mp src
    exact ⟨y,(native_observation _ _).mpr path,dec⟩
  · rintro ⟨y,path,dec⟩
    exact h.mpr ⟨y,(native_observation _ _).mp path,dec⟩

#print axioms native_observation
#print axioms table_observation
#print axioms memory_extension
#print axioms arbitrary_program
/-- Real canonical export to the pinned UniversalityDB adapter. It forgets
the richer typed observation; that guarantee remains above. -/
def exportSimulation : ComputationalMachine.Simulation
    (Interop.machine refinement.target) (Interop.machine refinement.source) :=
  Interop.toSimulation refinement encode (fun _ => rfl) (fun _ _ h => h)

#print axioms exportSimulation
#print axioms refinement
#print axioms exact_observation
end UniversalLine

/-! ## Finite native board: overflow is observed, not called a halt -/
namespace FiniteLine

inductive Source (lo hi : Int) where
  | active (c : FixedNeighbor.SignedReplay.Config) (fit : Fits lo hi c)
  | done (why : Stop) (t : Tape)

def overflow : Direction → Stop
  | .left => .leftOverflow
  | .right => .rightOverflow

local instance (lo hi : Int) (c : FixedNeighbor.SignedReplay.Config) :
    Decidable (Fits lo hi c) := inferInstanceAs (Decidable (lo ≤ c.head ∧ c.head ≤ hi))

def sourceStep (lo hi : Int) : Step (Source lo hi)
  | .done _ _ => none
  | .active c _ => some <|
    match instruction (output c) with
    | none => .done .halt (write c)
    | some (d,q) =>
      let next := successor c d q
      if fit : Fits lo hi next then .active next fit
      else .done (overflow d) (write c)

abbrev Target (lo hi : Int) := TraceState (Address lo hi) Stop

def encode {lo hi : Int} : Source lo hi → Target lo hi
  | .active c fit => ⟨actualInlet c fit,initStore c.tape,true⟩
  | .done why t => ⟨.terminal why,initStore t,true⟩

def related {lo hi : Int} (a : Source lo hi) (b : Target lo hi) : Prop :=
  b = encode a

/-- Source-side observation is the actual observable finite window, from
source symbols directly, not from a fabricated target bank. -/
def clip (lo hi : Int) (t : Tape) (x : Int) : Sym :=
  if lo ≤ x ∧ x ≤ hi then t x else 0

def observe {lo hi : Int} : Source lo hi → Option (Stop × Tape)
  | .active _ _ => none
  | .done why t => some (why,clip lo hi t)

def readout {lo hi : Int} : Target lo hi → Option (Stop × Tape)
  | ⟨.terminal why,s,_⟩ => some (why,readTape s)
  | _ => none

theorem read_clip (lo hi : Int) (t : Tape) :
    readTape (initStore (lo:=lo) (hi:=hi) t) = clip lo hi t := by
  funext x
  unfold readTape clip
  split
  · rename_i h
    simp [initStore,readSymbol_initial]
  · rename_i h
    rfl

theorem move_leaves {lo hi : Int} (c : FixedNeighbor.SignedReplay.Config)
    (fit : Fits lo hi c) (d : Direction) (q : Control)
    (next : Fits lo hi (successor c d q)) :
    ¬ Inside (⟨c.head,fit⟩ : Address lo hi)
      (actualInlet (successor c d q) next) := by
  change ¬ (⟨(successor c d q).head,next⟩ : Address lo hi) = ⟨c.head,fit⟩
  intro eq
  have same := congrArg Subtype.val eq
  change (successor c d q).head = c.head at same
  cases d <;> simp [successor,motion] at same <;> omega

theorem overflow_route {lo hi : Int} (c : FixedNeighbor.SignedReplay.Config)
    (fit : Fits lo hi c) (d : Direction) (q : Control)
    (outside : ¬ Fits lo hi (successor c d q)) :
    routeMove ⟨c.head,fit⟩ d q = .terminal (overflow d) := by
  cases d with
  | left =>
    have atEdge : c.head = lo := by
      unfold Fits at fit outside
      simp [successor,motion] at outside
      omega
    exact signed_left_at_bound ⟨c.head,fit⟩ atEdge q.val
  | right =>
    have atEdge : c.head = hi := by
      unfold Fits at fit outside
      simp [successor,motion] at outside
      omega
    exact signed_right_at_bound ⟨c.head,fit⟩ atEdge q.val

/-- The boundary-sensitive schema instance for each actual finite signed
board. Every overflow is a terminal observation distinct from halt.
The native signed_source_step proves exactly the same local trace and
whole-store correspondence for the clipped tape. -/
def refinement (lo hi : Int) : Observable.Refinement
    (Source lo hi) (Target lo hi) (Stop × Tape) where
  source := sourceStep lo hi
  target := targetStep (signedWire lo hi)
  related := related
  ready := Ready
  bound := 1500
  simulate := {
    initialReady := by
      intro a b rel
      subst b
      cases a <;> exact Or.inl rfl
    localStep := by
      intro a a' b src rel
      subst b
      cases a with
      | done why t => cases src
      | active c fit =>
        obtain ⟨k,positive,cap,s',walk,bank⟩ :=
          signed_source_step c fit (initStore c.tape) (initialized c.tape)
        have eq : s' = initStore (write c) := funext bank
        rw [eq] at walk
        cases kind : instruction (output c) with
        | none =>
          simp [sourceStep,kind] at src
          subst a'
          rw [kind] at walk
          exact ⟨k,_,cap,within_first_exit walk positive (by simp [Inside]) true,rfl⟩
        | some p =>
          rcases p with ⟨d,q⟩
          by_cases next : Fits lo hi (successor c d q)
          · simp [sourceStep,kind,next] at src
            subst a'
            simp only [kind] at walk
            rw [routeMove_inside c fit d q next] at walk
            exact ⟨k,_,cap,within_first_exit walk positive
              (move_leaves c fit d q next) true,rfl⟩
          · simp [sourceStep,kind,next] at src
            subst a'
            simp only [kind] at walk
            rw [overflow_route c fit d q next] at walk
            exact ⟨k,_,cap,within_first_exit walk positive (by simp [Inside]) true,rfl⟩
  }
  stops := by
    intro a b rel stopped
    subst b
    cases a with
    | active c fit => simp only [sourceStep,Option.some_ne_none] at stopped
    | done why t => rfl
  observe := observe
  readout := readout
  readoutReady := by
    intro b o obs
    rcases b with ⟨p,s,k⟩
    cases p with
    | inlet x i => cases obs
    | terminal z => exact Or.inr ⟨z,rfl⟩
  agrees := by
    intro a b rel
    subst b
    cases a with
    | active c fit => rfl
    | done why t => simp [readout,encode,observe,read_clip]

theorem exact_observation {lo hi : Int} (a : Source lo hi) (o : Stop × Tape) :
    (∃ k a', run (sourceStep lo hi) k a = some a' ∧ observe a' = some o) ↔
    (∃ n b', run (targetStep (signedWire lo hi)) n (encode a) = some b' ∧
      readout b' = some o) :=
  Observable.observation_iff (refinement lo hi) a (encode a) o rfl

/-- All four physical sink labels are distinguished, even if the final
visible tape is identical. This includes capacity overflows. -/
theorem distinct_sinks {lo hi : Int} (t : Tape) {a b : Stop} (ne : a ≠ b) :
    readout (encode (.done a t : Source lo hi)) ≠
      readout (encode (.done b t : Source lo hi)) := by
  intro eq
  apply ne
  exact congrArg Prod.fst (Option.some.inj eq)

#print axioms read_clip
#print axioms overflow_route
#print axioms refinement
#print axioms exact_observation
/-- Every actual finite board also has a canonical simulation export.
Its upstream halting convention is intentionally weaker than our own
typed terminal observation (capacity and halt remain distinct above). -/
def exportSimulation (lo hi : Int) : ComputationalMachine.Simulation
    (Interop.machine (refinement lo hi).target) (Interop.machine (refinement lo hi).source) :=
  Interop.toSimulation (refinement lo hi) encode (fun _ => rfl) (fun _ _ h => h)

#print axioms exportSimulation
#print axioms distinct_sinks
end FiniteLine

/-! ## A common finite-memory family: a symmetric integer interval -/
namespace RadiusFamily

def low (r : Nat) : Int := -(r : Int)
def high (r : Nat) : Int := (r : Int)
abbrev Target (r : Nat) := FiniteLine.Target (low r) (high r)
abbrev Cropped (r : Nat) := FiniteLine.Source (low r) (high r)

/-- Base radius covers the supplied finite inscription. It is an input
parameter, not a bound inferred by looking at the future run. -/
def need (base : Nat) : UniversalLine.Source → Nat
  | .active c => max base c.head.natAbs
  | .done _ => base

theorem fits_of_radius (c : FixedNeighbor.SignedReplay.Config) (r : Nat)
    (h : c.head.natAbs ≤ r) : Fits (low r) (high r) c := by
  unfold Fits low high
  generalize c.head = x at h ⊢
  cases x <;> simp at h ⊢ <;> omega

local instance (lo hi : Int) (c : FixedNeighbor.SignedReplay.Config) :
    Decidable (Fits lo hi c) := inferInstanceAs (Decidable (lo ≤ c.head ∧ c.head ≤ hi))

/-- Crop the address domain, not the retained native tape values supplied
to the initializer. The finite board only stores and reads in-domain bits.
Capacity events belong to the finite machine, not the unbounded source. -/
def crop (r : Nat) : UniversalLine.Source → Option (Cropped r)
  | .active c =>
    if h : Fits (low r) (high r) c then some (.active c h) else none
  | .done t => some (.done .halt t)

theorem crop_exists (base r : Nat) (a : UniversalLine.Source) (fit : need base a ≤ r) :
    ∃ p, crop r a = some p := by
  cases a with
  | done t => exact ⟨_,rfl⟩
  | active c =>
    have h : c.head.natAbs ≤ r := by
      exact Nat.le_trans (Nat.le_max_right _ _) fit
    have fits := fits_of_radius c r h
    exact ⟨FiniteLine.Source.active c fits,by simp [crop,fits]⟩

/-- No finite overflow occurs on a move whose unbounded source
start and finish both fit the same interval. The source output rule
is the same native Minsky table on both sides. -/
theorem crop_step (base r : Nat) (a a' : UniversalLine.Source)
    (p p' : Cropped r)
    (step : UniversalLine.sourceStep a = some a')
    (fit : need base a ≤ r) (fit' : need base a' ≤ r)
    (before : crop r a = some p) (after : crop r a' = some p') :
    FiniteLine.sourceStep (low r) (high r) p = some p' := by
  cases a with
  | done t => cases step
  | active c =>
    have fits := fits_of_radius c r (Nat.le_trans (Nat.le_max_right _ _) fit)
    simp [crop,fits] at before
    subst p
    cases kind : instruction (output c) with
    | none =>
      simp [UniversalLine.sourceStep,kind] at step
      subst a'
      simp only [crop,Option.some.injEq] at after
      subst p'
      simp [FiniteLine.sourceStep,kind,halt_write c kind]
    | some d =>
      rcases d with ⟨d,q⟩
      simp [UniversalLine.sourceStep,kind] at step
      subst a'
      have next := fits_of_radius (successor c d q) r
        (Nat.le_trans (Nat.le_max_right _ _) fit')
      simp [crop,next] at after
      subst p'
      simp [FiniteLine.sourceStep,kind,next]

def related (r : Nat) (a : UniversalLine.Source) (b : Target r) : Prop :=
  ∃ p, crop r a = some p ∧ FiniteLine.related p b

def load (r : Nat) (a : UniversalLine.Source) : Option (Target r) :=
  (crop r a).map FiniteLine.encode

/-- Uniform family of actual finite signed interval boards; the common
finite-extent proof can now be instantiated without a UMC-specific
prefix induction. In this relation the full source is retained only
in the mathematical witness, never in the target. The target's store
has domain exactly the selected finite interval. -/
def family (base : Nat) : MemoryFamily.Family UniversalLine.Source Target where
  source := UniversalLine.sourceStep
  need := need base
  target := fun r => targetStep (signedWire (low r) (high r))
  ready := fun _ => Ready
  related := related
  load := load
  bound := fun _ => 1500
  init_correct := by
    intro r a fit
    obtain ⟨p,h⟩ := crop_exists base r a fit
    exact ⟨FiniteLine.encode p,by simp [load,h],p,h,rfl⟩
  local_step := by
    intro r a a' b src fit fit' rel
    obtain ⟨p,before,nativeRel⟩ := rel
    obtain ⟨p',after⟩ := crop_exists base r a' fit'
    have step := crop_step base r a a' p p' src fit fit' before after
    obtain ⟨k,b',cap,first,next⟩ :=
      (FiniteLine.refinement (low r) (high r)).simulate.localStep
        p p' b step nativeRel
    exact ⟨k,b',cap,first,p',after,next⟩

/-- A finite source run can be executed by every sufficiently large
centered finite interval. Each primitive count is at most 1500 per
source transaction. This is the common MemoryFamily theorem. -/
theorem every_finite_prefix (base k : Nat) (a f : UniversalLine.Source)
    (p : run UniversalLine.sourceStep k a = some f) :
    ∃ minimum, ∀ r, minimum ≤ r →
      ∃ b b' visits, load r a = some b ∧ k ≤ visits ∧ visits ≤ 1500*k ∧
        run (targetStep (signedWire (low r) (high r))) visits b = some b' ∧
        related r f b' :=
  MemoryFamily.every_finite_prefix (family base) k a f p

/-! Optional stronger continuity: literal primitive steps on widening. -/

def addressEmbed {small large : Nat} (le : small ≤ large)
    (a : Address (low small) (high small)) : Address (low large) (high large) :=
  ⟨a.val,by have h := a.property.1; unfold low at h ⊢; omega,
    by have h := a.property.2; unfold high at h ⊢; omega⟩

def positionEmbed {small large : Nat} (le : small ≤ large) :
    Pos (Address (low small) (high small)) Stop →
      Pos (Address (low large) (high large)) Stop
  | .inlet a p => .inlet (addressEmbed le a) p
  | .terminal z => .terminal z

def storeEmbed {small large : Nat}
    (s : Store (Address (low small) (high small))) :
    Store (Address (low large) (high large)) :=
  fun d =>
    if h : low small ≤ d.val ∧ d.val ≤ high small then s ⟨d.val,h⟩
    else initial[0]!

theorem storeEmbed_old {small large : Nat} (le : small ≤ large)
    (s : Store (Address (low small) (high small)))
    (a : Address (low small) (high small)) :
    storeEmbed s (addressEmbed le a) = s a := by
  unfold storeEmbed
  exact dif_pos a.property

theorem addressEmbed_injective {small large : Nat} (le : small ≤ large)
    (a b : Address (low small) (high small))
    (eq : addressEmbed le a = addressEmbed le b) : a = b :=
  Subtype.ext (congrArg (fun x : Address (low large) (high large) => x.val) eq)

theorem storeEmbed_replace {small large : Nat} (le : small ≤ large)
    (s : Store (Address (low small) (high small)))
    (a : Address (low small) (high small)) (v : Bank) :
    storeEmbed (replace s a v) =
      replace (storeEmbed s) (addressEmbed le a) v := by
  funext d
  by_cases inSmall : low small ≤ d.val ∧ d.val ≤ high small
  · let old : Address (low small) (high small) := ⟨d.val,inSmall⟩
    have eq : addressEmbed le old = d := Subtype.ext rfl
    rw [←eq,storeEmbed_old]
    by_cases e : old = a
    · rw [e,replace_same,replace_same]
    · have ne : addressEmbed le old ≠ addressEmbed le a :=
        fun h => e (addressEmbed_injective le _ _ h)
      rw [replace_other _ _ _ _ e,replace_other _ _ _ _ ne,storeEmbed_old]
  · have ne : d ≠ addressEmbed le a := by
      intro e
      apply inSmall
      rw [e]
      exact a.property
    rw [replace_other _ _ _ _ ne]
    simp [storeEmbed,inSmall]

/-- If the old interval contains every nonblank input symbol, installing
blank new banks is the same as a fresh wider initialization. -/
theorem storeEmbed_initialized {small large : Nat} (t : Tape)
    (support : ∀ x, ¬ (low small ≤ x ∧ x ≤ high small) → t x = 0) :
    storeEmbed (large:=large) (initStore (lo:=low small) (hi:=high small) t) =
      initStore t := by
  funext a
  by_cases fit : low small ≤ a.val ∧ a.val ≤ high small
  · simp [storeEmbed,fit,initStore]
  · simp [storeEmbed,fit,initStore,support a.val fit]

/-- Only a capacity sink can disappear upon enlarging the finite board.
Ordinary inlets, halt, and invalid sink retain their exact position. -/
def survivesPos : Pos Cell Stop → Prop
  | .terminal .leftOverflow => False
  | .terminal .rightOverflow => False
  | _ => True

theorem left_embed {small large : Nat} (le : small ≤ large)
    (a : Address (low small) (high small)) (q : Nat)
    (safe : survivesPos (left a q)) :
    left (addressEmbed le a) q = positionEmbed le (left a q) := by
  by_cases old : low small ≤ a.val - 1
  · have wide : low large ≤ a.val - 1 := by
      unfold low at old ⊢
      omega
    simp [left,old,wide,positionEmbed,addressEmbed]
  · simp [left,old,survivesPos] at safe

theorem right_embed {small large : Nat} (le : small ≤ large)
    (a : Address (low small) (high small)) (q : Nat)
    (safe : survivesPos (right a q)) :
    right (addressEmbed le a) q = positionEmbed le (right a q) := by
  by_cases old : a.val + 1 ≤ high small
  · have wide : a.val + 1 ≤ high large := by
      unfold high at old ⊢
      omega
    simp [right,old,wide,positionEmbed,addressEmbed]
  · simp [right,old,survivesPos] at safe

theorem link_embed {small large : Nat} (le : small ≤ large)
    (a : Address (low small) (high small)) (label : Nat)
    (safe : survivesPos (signedLinks a label)) :
    signedLinks (addressEmbed le a) label = positionEmbed le (signedLinks a label) := by
  unfold signedLinks at safe ⊢
  split <;> first | exact left_embed le a _ safe | exact right_embed le a _ safe | rfl

theorem wire_embed {small large : Nat} (le : small ≤ large)
    (a : Address (low small) (high small)) (p v : Nat)
    (safe : survivesPos (signedWire (low small) (high small) a p v)) :
    signedWire (low large) (high large) (addressEmbed le a) p v =
      positionEmbed le (signedWire (low small) (high small) a p v) := by
  unfold signedWire compile resolve at safe ⊢
  by_cases h : destination wires p v < 3332
  · simp [h,positionEmbed]
  · simp only [if_neg h] at safe ⊢
    exact link_embed le a _ safe

theorem crossed_embed {small large : Nat} (le : small ≤ large)
    (a b : Pos (Address (low small) (high small)) Stop) :
    crossed (positionEmbed le a) (positionEmbed le b) = crossed a b := by
  cases a <;> cases b <;> try rfl
  rename_i a p b q
  by_cases e : a = b
  · subst b
    simp [positionEmbed,crossed]
  · have ne : addressEmbed le a ≠ addressEmbed le b :=
      fun h => e (addressEmbed_injective le _ _ h)
    simp [positionEmbed,crossed,e,ne]

def embed {small large : Nat} (le : small ≤ large) (b : Target small) : Target large :=
  ⟨positionEmbed le b.pos,storeEmbed b.store,b.boundary⟩

/-- Starting the same finitely inscribed input on a wider centered
interval agrees exactly with the embedding of the narrower input. -/
theorem embed_initialized {small large : Nat} (le : small ≤ large)
    (c : FixedNeighbor.SignedReplay.Config)
    (fit : Fits (low small) (high small) c)
    (wide : Fits (low large) (high large) c)
    (support : ∀ x, ¬ (low small ≤ x ∧ x ≤ high small) → c.tape x = 0) :
    embed le (FiniteLine.encode (.active c fit)) =
      FiniteLine.encode (.active c wide) := by
  simp only [embed,FiniteLine.encode,actualInlet,positionEmbed]
  rw [storeEmbed_initialized c.tape support]
  rfl

/-- Exact preservation of each non-overflow primitive operation under
embedding, with all newly installed banks initialized to blank. This
proof uses the actual signed native wire function and primitive step. -/
theorem embed_step {small large : Nat} (le : small ≤ large)
    (b next : Target small)
    (move : targetStep (signedWire (low small) (high small)) b = some next)
    (safe : survivesPos next.pos) :
    targetStep (signedWire (low large) (high large)) (embed le b) = some (embed le next) := by
  rcases b with ⟨p,s,bb⟩
  cases p with
  | terminal z => cases move
  | inlet a i =>
    change some ⟨signedWire (low small) (high small) a (i/2) (outlet i (s a)),
        replace s a (changed i (s a)),_⟩ = some next at move
    cases move
    have safe' := wire_embed le a (i/2) (outlet i (s a)) safe
    simp only [targetStep,embed,positionEmbed,FixedNeighbor.step,
      storeEmbed_old,Option.map_some]
    rw [safe',← storeEmbed_replace]
    have sense := crossed_embed le (.inlet a i)
      (signedWire (low small) (high small) a (i/2) (outlet i (s a)))
    change crossed (.inlet (addressEmbed le a) i) _ = _ at sense
    rw [sense]
    rfl

/-- Optional common literal widening law, not just equality of source
output between differently sized boards. -/
def widening : MemoryFamily.Widening Target
    (fun r => targetStep (signedWire (low r) (high r))) where
  embed := embed
  survives := fun _ b => survivesPos b.pos
  commute := embed_step

theorem literal_extension {small large k : Nat} (le : small ≤ large)
    {a f : Target small} (p : MemoryFamily.SurvivingRun widening small k a f) :
    run (targetStep (signedWire (low large) (high large))) k (embed le a) =
      some (embed le f) :=
  MemoryFamily.literal_extension widening le p

#print axioms wire_embed
#print axioms embed_initialized
#print axioms embed_step
#print axioms widening
#print axioms literal_extension

#print axioms fits_of_radius
#print axioms crop_step
#print axioms family
#print axioms every_finite_prefix

end RadiusFamily

/-! ## Direct compiler: raw primitive execution, no new abstract step -/
namespace DirectCompiler
variable {n : Nat} (M : Cocke.Machine n)

/-- The original theorem with the target expressed as Common.run. The
observation is actual terminal head/state + independently read bit bank,
not a readout of the source machine. -/
theorem universal_run (c f : Cocke.Ordinary.Config n) :
    (∃ j, Cocke.Ordinary.Run M j c f ∧ M f.state (f.tape f.head) = none) ↔
    ∃ k s, run (rawStep (Direct.board M)) k (Direct.inlet c,Direct.memory c.tape) =
      some (Direct.sink f,s) ∧ Direct.inspect s = f.tape := by
  rw [Direct.universal M c f]
  unfold Direct.observed
  constructor
  · rintro ⟨k,s,p,e⟩
    exact ⟨k,s,(raw_run_iff _).mpr p,e⟩
  · rintro ⟨k,s,p,e⟩
    exact ⟨k,s,(raw_run_iff _).mp p,e⟩

/-- Same unary-erasure source as the Bickford and Pitt concrete examples:
start at 1 containing one, go to blank 2, erase left, reverse at blank
0, and halt at 1. The action table is fixed wiring at compilation. -/
def eraseUnary : Cocke.Machine 3 := fun q b =>
  match q.val,b with
  | 0,true => some ⟨true,false,0⟩
  | 0,false => some ⟨false,true,1⟩
  | 1,true => some ⟨false,true,1⟩
  | 1,false => some ⟨false,false,2⟩
  | _,_ => none

def unaryInput : Int → Bool := fun x => decide (x = 1)
def blank : Int → Bool := fun _ => false

private theorem keep (t : Int → Bool) (x : Int) :
    Direct.update t x (t x) = t := by
  funext y
  by_cases e : y = x
  · simp [Direct.update,e]
  · simp [Direct.update,e]

private theorem clear_unary : Direct.update unaryInput 1 false = blank := by
  funext y
  by_cases e : y = 1 <;> simp [Direct.update,unaryInput,blank,e]

/-- Exact native primitive visit cost, not a count of time, gears,
releases, or physical transport. The five certified native instruction
transactions compose without running a new interpreter. -/
theorem unary_trace :
    Steps (Direct.board eraseUnary) 405 (Direct.entry 1 (Direct.slot (0 : Fin 3) false))
      (Direct.memory unaryInput) (.terminal (some (1,2))) (Direct.memory blank) := by
  have s1 := Direct.instruction_exact eraseUnary 1 0 unaryInput
  change Steps _ 60 _ _ (Direct.entry 2 (Direct.slot (0 : Fin 3) false))
    (Direct.memory (Direct.update unaryInput 1 true)) at s1
  rw [show Direct.update unaryInput 1 true = unaryInput from keep unaryInput 1] at s1
  have s2 := Direct.instruction_exact eraseUnary 2 0 unaryInput
  change Steps _ 60 _ _ (Direct.entry 1 (Direct.slot (1 : Fin 3) false))
    (Direct.memory (Direct.update unaryInput 2 false)) at s2
  rw [show Direct.update unaryInput 2 false = unaryInput from keep unaryInput 2] at s2
  have s3 := Direct.instruction_exact eraseUnary 1 1 unaryInput
  change Steps _ 45 _ _ (Direct.entry 0 (Direct.slot (1 : Fin 3) false))
    (Direct.memory (Direct.update unaryInput 1 false)) at s3
  rw [clear_unary] at s3
  have s4 := Direct.instruction_exact eraseUnary 0 1 blank
  change Steps _ 100 _ _ (Direct.entry 1 (Direct.slot (2 : Fin 3) false))
    (Direct.memory (Direct.update blank 0 false)) at s4
  rw [show Direct.update blank 0 false = blank from keep blank 0] at s4
  have s5 := Direct.instruction_exact eraseUnary 1 2 blank
  change Steps _ 140 _ _ (.terminal (some (1,2)))
    (Direct.memory (Direct.update blank 1 false)) at s5
  rw [show Direct.update blank 1 false = blank from keep blank 1] at s5
  exact (((s1.append s2).append s3).append s4).append s5

theorem unary_run :
    run (rawStep (Direct.board eraseUnary)) 405
      (Direct.entry 1 (Direct.slot (0 : Fin 3) false),Direct.memory unaryInput) =
    some (.terminal (some (1,2)),Direct.memory blank) :=
  (raw_run_iff _).mpr unary_trace

/-- Three squares of the direct compiler each use the existing native
switch footprint 20*n+1, including both entry ports of each site just once.
Transport/lifts/wires are not counted here. -/
theorem unary_footprint : 3 * (20*3+1) = 183 := by decide

#print axioms unary_trace
#print axioms unary_run
#print axioms universal_run
end DirectCompiler

#print axioms raw_run_iff
#print axioms erase_run
#print axioms lift_run
#print axioms within_first_exit

end PriorArt.UMCObservable
