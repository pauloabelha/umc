import PittRefinement
import MemoryFamily

/-!
# Pitt: fixed finite control and uniformly extensible memory

The source has a finite-state transition table with statically bounded
state labels and a finitely supported binary tape. The capacity descriptor
is independent of future transitions. The target is the existing native
three-hopper phase executor at a chosen finite vertical tape extent.
-/
namespace PriorArt.PittMemoryFamily

open PriorArt.Common
open PriorArt.Pitt
open PriorArt.PittRefinement

structure FiniteInstruction (rows : Nat) where
  next : Fin rows
  symbol : Bool
  direction : Direction

/-- Every returned state fits the fixed finite control by construction. -/
abbrev FiniteMachine (rows : Nat) := Fin rows → Bool → Option (FiniteInstruction rows)

def nativeInstruction (a : FiniteInstruction rows) : Instruction :=
  ⟨a.next.val,a.symbol,a.direction⟩

def nativeMachine (m : FiniteMachine rows) : Machine :=
  fun q b =>
    if h : q < rows then (m ⟨q,h⟩ b).map nativeInstruction else none

theorem native_at (m : FiniteMachine rows) (q : Fin rows) (b : Bool) :
    nativeMachine m q.val b = (m q b).map nativeInstruction := by
  simp [nativeMachine,q.isLt]

/-- A finite-support certificate: the descriptor is a finite upper bound,
    not necessarily the minimal support. The tape outside is blank (0). -/
structure FiniteConfig (rows : Nat) where
  state : Fin rows
  head : Nat
  support : Nat
  tape : Nat → Bool
  blank : ∀ i, support ≤ i → tape i = false

/-- Finite input inscription. Outside the supplied list, every tape
    symbol is exactly the blank Boolean 0. The head may start beyond the
    input, so load also checks its position. -/
def ofInput (q : Fin rows) (head : Nat) (input : List Bool) : FiniteConfig rows :=
  ⟨q,head,input.length,fun i => input[i]?.getD false,by
    intro i h
    change input[i]?.getD false = false
    rw [List.getElem?_eq_none (by omega)]
    rfl⟩

def configuration (a : FiniteConfig rows) : Configuration :=
  ⟨a.state.val,a.head,a.tape⟩

/-- A build of extent E stores cells [0,E); fit requires both the current
    head and all possibly nonblank input/data symbols to lie in that prefix. -/
def need (a : FiniteConfig rows) : Nat := max (a.head+1) a.support

theorem head_fits (a : FiniteConfig rows) (extent : Nat) (fits : need a ≤ extent) :
    a.head < extent := by
  simp only [need,Nat.max_le] at fits
  omega

theorem tail_blank (a : FiniteConfig rows) (extent : Nat) (fits : need a ≤ extent)
    (i : Nat) (outside : extent ≤ i) : a.tape i = false := by
  apply a.blank i
  simp only [need,Nat.max_le] at fits
  omega

/-- A single source update increases the certified support only if the
    old head lies beyond it. It performs the ordinary tape write and move.
    The new head is already accounted for by the separate head descriptor. -/
def writeMove (c : FiniteConfig rows) (action : FiniteInstruction rows) (dest : Nat) :
    FiniteConfig rows :=
  ⟨action.next,dest,max c.support (c.head+1),sourceTapeWrite c.tape c.head action.symbol,
    by
      intro i beyond
      simp only [Nat.max_le] at beyond
      have different : i ≠ c.head := by omega
      simp [sourceTapeWrite,different,c.blank _ beyond.1]⟩

def source (m : FiniteMachine rows) : Step (FiniteConfig rows) :=
  fun c => do
    let action ← m c.state (c.tape c.head)
    let dest ← neighbor c.head action.direction
    return writeMove c action dest

theorem source_transition (m : FiniteMachine rows) (a a' : FiniteConfig rows)
    (step : source m a = some a') :
    ∃ action dest,
      m a.state (a.tape a.head) = some action ∧
      neighbor a.head action.direction = some dest ∧ a' = writeMove a action dest := by
  cases h : m a.state (a.tape a.head) with
  | none => simp [source,h] at step
  | some action =>
      cases e : neighbor a.head action.direction with
      | none => simp [source,h,e] at step
      | some dest =>
          have same : writeMove a action dest = a' := by simpa [source,h,e] using step
          exact ⟨action,dest,rfl,e,same.symm⟩

/-- Loading uses only the input descriptor and the chosen extent. It does
    not inspect or execute the source's transition table. -/
def load (extent : Nat) (a : FiniteConfig rows) : Option Target :=
  if need a ≤ extent then some (start (configuration a)) else none

theorem load_insufficient (extent : Nat) (a : FiniteConfig rows) (tooSmall : extent < need a) :
    load extent a = none := by
  simp [load,show ¬ need a ≤ extent by omega]

def related (_extent : Nat) (a : FiniteConfig rows) (b : Target) : Prop :=
  b = start (configuration a)

/-- Same fixed state table for every extent; only the number of available
    tape cells changes. Unlimited hopper replenishment is an explicit
    assumption of the canonical start/return checkpoint. -/
def target (m : FiniteMachine rows) (extent : Nat) : Step Target :=
  advance (compileTable (nativeMachine m) rows) rows extent

/-- A single source transition between fitting endpoints gives the native
    five-phase first exit. This proof is local: it uses no theorem about
    the existence or adequacy of an already executed finite prefix. -/
theorem local_first_exit (m : FiniteMachine rows) (extent : Nat)
    (a a' : FiniteConfig rows) (b : Target)
    (step : source m a = some a') (fits : need a ≤ extent) (nextFits : need a' ≤ extent)
    (rel : related extent a b) :
    FirstExit (target m extent) ready b (start (configuration a')) 5 := by
  obtain ⟨instruction,dest,edge,move,eq⟩ := source_transition m a a' step
  subst a'
  have fromFits := head_fits a extent fits
  have toFits := head_fits (writeMove a instruction dest) extent nextFits
  have ins : nativeMachine m a.state.val (a.tape a.head) = some (nativeInstruction instruction) := by
    rw [native_at m a.state (a.tape a.head),edge]
    rfl
  have trace := pair_first_exit (nativeMachine m) rows extent (configuration a)
    (nativeInstruction instruction) dest a.state.isLt fromFits instruction.next.isLt toFits
    ins move .externalPower .externalPower .externalPower rfl rfl
  exact rel ▸ trace

/-- The Family interface forgets exact phase count but keeps the proved bound. -/
theorem local_step (m : FiniteMachine rows) (extent : Nat)
    (a a' : FiniteConfig rows) (b : Target)
    (step : source m a = some a') (fits : need a ≤ extent) (nextFits : need a' ≤ extent)
    (rel : related extent a b) :
    ∃ k b', k ≤ 5 ∧ FirstExit (target m extent) ready b b' k ∧ related extent a' b' :=
  ⟨5,start (configuration a'),by omega,local_first_exit m extent a a' b step fits nextFits rel,rfl⟩

def family (m : FiniteMachine rows) :
    PriorArt.MemoryFamily.Family (FiniteConfig rows) (fun _ => Target) where
  source := source m
  need := need
  target := target m
  ready := fun _ => ready
  related := related
  load := load
  bound := fun _ => 5
  init_correct := by
    intro extent a fit
    exact ⟨start (configuration a),by simp [load,fit],rfl⟩
  local_step := local_step m

/-- An adequate finite prefix exists; every larger initially loaded tape
    can re-simulate it by the same native local proof. -/
theorem finite_family (m : FiniteMachine rows) (n : Nat) (first last : FiniteConfig rows)
    (path : run (source m) n first = some last) :
    ∃ minimum, ∀ extent, minimum ≤ extent →
      ∃ b b' phases, load extent first = some b ∧
        n ≤ phases ∧ phases ≤ 5*n ∧
        run (target m extent) phases b = some b' ∧ related extent last b' :=
  PriorArt.MemoryFamily.every_finite_prefix (family m) n first last path

/-- The native proof has exact cost, stronger than Family's upper bound:
    every fitting prefix of n successful instructions executes exactly 5n
    protocol phases. -/
theorem exact_fitting_prefix (m : FiniteMachine rows) (extent n : Nat)
    (a f : FiniteConfig rows)
    (path : PriorArt.MemoryFamily.FitsRun (source m) need extent n a f) :
    run (target m extent) (5*n) (start (configuration a)) =
      some (start (configuration f)) := by
  induction path with
  | nil initial fit => rfl
  | @cons initial next n final step fit tail ih =>
      have phasePath := local_first_exit m extent initial next (start (configuration initial))
        step fit tail.initial rfl
      rw [show 5*(n+1)=5+5*n by omega,run_append,phasePath.result]
      exact ih

theorem exact_family (m : FiniteMachine rows) (n : Nat)
    (a f : FiniteConfig rows) (path : run (source m) n a = some f) :
    ∃ minimum, ∀ extent, minimum ≤ extent →
      load extent a = some (start (configuration a)) ∧
      run (target m extent) (5*n) (start (configuration a)) = some (start (configuration f)) := by
  obtain ⟨minimum,p⟩ := PriorArt.MemoryFamily.finite_extent (source m) need n a f path
  refine ⟨minimum,?_⟩
  intro extent le
  have wide := p.expand le
  exact ⟨by simp [load,wide.initial],exact_fitting_prefix m extent n a f wide⟩

/-- Enlarging a scan's depth bound cannot change a previously found
    marker. This is true even for non-one-hot marker families. -/
theorem scan_found_extend (bits : Nat → Bool) (start small large i : Nat)
    (le : small ≤ large) (found : scan bits start small = some i) :
    scan bits start large = some i := by
  induction small generalizing start large with
  | zero => simp [scan] at found
  | succ n ih =>
      cases large with
      | zero => omega
      | succ g =>
          by_cases old : bits start = true
          · simpa [scan,read_contract,old] using found
          · simp [scan,read_contract,old] at found ⊢
            exact ih (start+1) g (by omega) found

/-- A found marker on the action bus has the same actual sequence of
    preceding writes and the same resulting marker family after extension. -/
theorem actionBus_found_extend (bits : Nat → Bool) (start small large i : Nat)
    (after : Nat → Bool) (le : small ≤ large)
    (found : actionBus bits start small = (some i,after)) :
    actionBus bits start large = (some i,after) := by
  induction small generalizing bits start large with
  | zero => simp [actionBus] at found
  | succ n ih =>
      cases large with
      | zero => omega
      | succ g =>
          by_cases old : bits start = true
          · simpa [actionBus,write_contract,old] using found
          · simp [actionBus,write_contract,old] at found ⊢
            exact ih (setBit bits start false) (start+1) g (by omega) found

theorem query_found_extend (b : Board) (small large : Nat) (v : Bool)
    (le : small ≤ large) (found : queryBall small b = some v) :
    queryBall large b = some v := by
  unfold queryBall at found ⊢
  cases e : scan b.h 0 small with
  | none => simp [e] at found
  | some i =>
      rw [scan_found_extend b.h 0 small large i le e]
      simpa [e] using found

/-- Halt in the STM happens before the downward tape pass, independent of
    tape extent. -/
theorem compute_halt_extend (table : List TransitionRow) (rows small large : Nat)
    (b : Board) (v : Bool) (halted : busCompute table rows small b v = .halt) :
    busCompute table rows large b v = .halt := by
  unfold busCompute at halted ⊢
  cases q : (destructiveScan b.q 0 rows).1 with
  | none => simp [q] at halted
  | some state =>
      simp only [q] at halted ⊢
      cases action : tableLookup table state v with
      | none => rfl
      | some a =>
          simp only [action] at halted
          cases h : (actionBus b.h 0 small).1 with
          | none => simp [h] at halted
          | some head =>
              simp only [h] at halted
              cases move : neighbor head a.direction with
              | none => simp [move] at halted
              | some dest =>
                  by_cases fits : dest < small <;> simp [move,fits] at halted

/-- Every successful action-line pass, including its exact retained-state
    result, survives bumping up the available tape depth. -/
theorem compute_next_extend (table : List TransitionRow) (rows small large : Nat)
    (b next : Board) (v : Bool) (le : small ≤ large)
    (success : busCompute table rows small b v = .next next) :
    busCompute table rows large b v = .next next := by
  unfold busCompute at success ⊢
  cases q : (destructiveScan b.q 0 rows).1 with
  | none => simp [q] at success
  | some state =>
      simp only [q] at success ⊢
      cases action : tableLookup table state v with
      | none => simp [action] at success
      | some a =>
          simp only [action] at success ⊢
          cases bus : actionBus b.h 0 small with
          | mk marker after =>
              cases marker with
              | none => simp [bus] at success
              | some head =>
                  rw [actionBus_found_extend b.h 0 small large head after le bus]
                  simp only [bus] at success
                  cases move : neighbor head a.direction with
                  | none => simp [move] at success
                  | some dest =>
                      by_cases fit : dest < small
                      · have wide : dest < large := by omega
                        simpa [move,fit,wide] using success
                      · simp [move,fit] at success

/-- Literal phase widening is only certified through nonfault endpoints.
    An old capacity failure can become a legal move on a larger board; it
    must not be falsely preserved. -/
def survives (_extent : Nat) (b : Target) : Prop :=
  match b.phase with
  | .capacity | .leftCrash | .invalid | .exhausted => False
  | _ => True

theorem phase_commute (table : List TransitionRow) (rows small large : Nat)
    (le : small ≤ large) (b next : Target)
    (step : advance table rows small b = some next)
    (ok : survives small next) :
    advance table rows large b = some next := by
  cases b with
  | mk phase board supply =>
    cases phase with
    | readyQuery => exact step
    | requestCompute v => exact step
    | requestQuery => exact step
    | stopped q => simp [advance] at step
    | exhausted => simp [advance] at step
    | capacity => simp [advance] at step
    | leftCrash => simp [advance] at step
    | invalid => simp [advance] at step
    | queryBelow =>
      simp only [advance] at step ⊢
      cases hit : queryBall small board with
      | none =>
          simp [hit] at step
          subst next
          contradiction
      | some v =>
          rw [query_found_extend board small large v le hit]
          simpa [hit] using step
    | computeBelow v =>
      simp only [advance] at step ⊢
      cases result : busCompute table rows small board v with
      | next newBoard =>
          rw [compute_next_extend table rows small large board newBoard v le result]
          simpa [result] using step
      | halt =>
          rw [compute_halt_extend table rows small large board v result]
          simpa [result] using step
      | boundaryCrash =>
          simp [result] at step
          subst next
          contradiction
      | capacity =>
          simp [result] at step
          subst next
          contradiction
      | noMarker =>
          simp [result] at step
          subst next
          contradiction

/-- Since the native semantic representation is a Boolean function with
    a certified blank tail, extending the finite interval changes only the
    permitted depth of visits. The actual phase state is embedded
    identically, not recomputed from a source checkpoint. -/
def widening (m : FiniteMachine rows) :
    PriorArt.MemoryFamily.Widening (fun _ => Target) (target m) where
  embed := fun _ b => b
  survives := survives
  commute := by
    intro small large le b next step ok
    exact phase_commute (compileTable (nativeMachine m) rows) rows small large le b next step ok

theorem literal_phase_extension (m : FiniteMachine rows) {small large k : Nat}
    (le : small ≤ large) {a f : Target}
    (path : PriorArt.MemoryFamily.SurvivingRun (widening m) small k a f) :
    run (target m large) k a = some f :=
  PriorArt.MemoryFamily.literal_extension (widening m) le path

#print axioms ofInput
#print axioms native_at
#print axioms tail_blank
#print axioms local_step
#print axioms family
#print axioms finite_family
#print axioms exact_family
#print axioms scan_found_extend
#print axioms actionBus_found_extend
#print axioms phase_commute
#print axioms literal_phase_extension

end PriorArt.PittMemoryFamily
