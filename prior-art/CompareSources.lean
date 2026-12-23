import BickfordSchema
import PittRefinement

/-!
# Alignment of the two native source conventions

We compare a finite Bickford tape with Pitt's natural-address tape by
zero extension. This module is a source-model correspondence, not a
new target executor. The two native proof files retain their own carrier
protocols and work counts.

For an interior move, the two source steps commute. Pitt's halt transition
is absent; Bickford executes a final cell transaction. We require the
Bickford halt rule to preserve the scanned bit before identifying the
observable tape outputs. Bickford's current generic halt port retains the
head but not the source state; it would need a state-indexed outlet to
match Pitt's *full* terminal output. We do not invent that output here.
-/
namespace PriorArt.CompareSources

abbrev BTable (n : Nat) := Fin n → Bool → BickfordRefinement.Rule n

def toPittTable (table : BTable n) : Pitt.Machine := fun q b =>
  if h : q < n then
    let r := table ⟨q,h⟩ b
    match r.next with
    | .halt => none
    | .left q' => some ⟨q'.val,r.write,.left⟩
    | .right q' => some ⟨q'.val,r.write,.right⟩
  else none

def extendTape (t : Fin width → Bool) : Nat → Bool :=
  fun j => if h : j < width then t ⟨j,h⟩ else false

@[simp] theorem extend_at (t : Fin width → Bool) (i : Fin width) :
    extendTape t i.val = t i := by simp [extendTape, i.isLt]

/-- The same local write, with all other addresses unchanged. -/
theorem extend_write (t : Fin width → Bool) (i : Fin width) (b : Bool) :
    extendTape (BickfordRefinement.overwrite t i b) =
      Pitt.sourceTapeWrite (extendTape t) i.val b := by
  funext j
  by_cases hj : j < width
  · by_cases e : j = i.val
    · subst j
      simp [extendTape, BickfordRefinement.overwrite, Pitt.sourceTapeWrite, i.isLt]
    · have ne : (⟨j,hj⟩ : Fin width) ≠ i := fun h => e (congrArg Fin.val h)
      simp [extendTape, BickfordRefinement.overwrite, Pitt.sourceTapeWrite, hj, e, ne]
  · have e : j ≠ i.val := by intro eq; subst j; exact hj i.isLt
    simp [extendTape, Pitt.sourceTapeWrite, hj, e]

def view (t : BickfordRefinement.Tape n width) : Option Pitt.Configuration :=
  match t.control with
  | .running i q => some ⟨q.val,i.val,extendTape t.tape⟩
  | _ => none

/-- Align a left move without claiming equivalence at capacity failure. -/
theorem left_commutes (table : BTable n) (i : Fin width) (q q' : Fin n)
    (t : Fin width → Bool) (b : Bool)
    (edge : table q (t i) = ⟨b,.left q'⟩) (fits : 0 < i.val) :
    Pitt.sourceStep (toPittTable table) ⟨q.val,i.val,extendTape t⟩ =
      (BickfordRefinement.tapeStep table ⟨.running i q,t⟩).bind view := by
  simp [Pitt.sourceStep, toPittTable, q.isLt, edge,
    BickfordRefinement.tapeStep, BickfordRefinement.nextControl,
    fits, view, extend_write]
  cases h : i.val with
  | zero => omega
  | succ k => simp [Pitt.neighbor]

/-- Align a right move while sufficient tape exists. -/
theorem right_commutes (table : BTable n) (i : Fin width) (q q' : Fin n)
    (t : Fin width → Bool) (b : Bool)
    (edge : table q (t i) = ⟨b,.right q'⟩) (fits : i.val+1 < width) :
    Pitt.sourceStep (toPittTable table) ⟨q.val,i.val,extendTape t⟩ =
      (BickfordRefinement.tapeStep table ⟨.running i q,t⟩).bind view := by
  simp [Pitt.sourceStep, toPittTable, q.isLt, edge, Pitt.neighbor,
    BickfordRefinement.tapeStep, BickfordRefinement.nextControl,
    fits, view, extend_write]

/-- A Bickford halt transaction and Pitt halt detection agree on an
    unchanged tape/head if the explicit halt rule preserves the read bit. -/
theorem halt_tape (table : BTable n) (i : Fin width) (q : Fin n)
    (t : Fin width → Bool)
    (edge : table q (t i) = ⟨t i,.halt⟩) :
    Pitt.sourceStep (toPittTable table) ⟨q.val,i.val,extendTape t⟩ = none ∧
    BickfordRefinement.tapeStep table ⟨.running i q,t⟩ =
      some ⟨.halted i,t⟩ := by
  have same : BickfordRefinement.overwrite t i (t i) = t := by
    funext j
    by_cases e : j = i
    · subst j; simp [BickfordRefinement.overwrite]
    · simp [BickfordRefinement.overwrite,e]
  simp [Pitt.sourceStep,toPittTable,q.isLt,edge,BickfordRefinement.tapeStep,
    BickfordRefinement.nextControl,same]

/-- A source step reaching another running Bickford configuration
    corresponds to one Pitt step. Terminal and exhausted ports are not
    identified with ordinary progress. -/
theorem step_commutes (table : BTable n)
    (a b : BickfordRefinement.Tape n width) (v : Pitt.Configuration)
    (step : BickfordRefinement.tapeStep table a = some b)
    (targetView : view b = some v) :
    ∃ u, view a = some u ∧ Pitt.sourceStep (toPittTable table) u = some v := by
  rcases a with ⟨control,t⟩
  cases control with
  | halted i => simp [BickfordRefinement.tapeStep] at step
  | exhausted i d => simp [BickfordRefinement.tapeStep] at step
  | running i q =>
    let u : Pitt.Configuration := ⟨q.val,i.val,extendTape t⟩
    refine ⟨u,rfl,?_⟩
    have e := congrArg (fun z => z.bind view) step
    simp only [Option.bind_some] at e
    rw [targetView] at e
    rcases h : table q (t i) with ⟨bit,dest⟩
    cases dest with
    | halt =>
      simp [BickfordRefinement.tapeStep,h,
        BickfordRefinement.nextControl,view] at e
    | left q' =>
      by_cases fit : 0 < i.val
      · exact (left_commutes table i q q' t bit h fit).trans e
      · simp [BickfordRefinement.tapeStep,h,
          BickfordRefinement.nextControl,fit,view] at e
    | right q' =>
      by_cases fit : i.val+1 < width
      · exact (right_commutes table i q q' t bit h fit).trans e
      · simp [BickfordRefinement.tapeStep,h,
          BickfordRefinement.nextControl,fit,view] at e

/-- Every finite source execution ending at a running Bickford checkpoint
    has the same Pitt execution, including all zero-extended tape bits.
    This is a source-model bridge rather than a hardware refinement. -/
theorem prefix_commutes (table : BTable n) (k : Nat)
    (a f : BickfordRefinement.Tape n width) (v : Pitt.Configuration)
    (path : BickfordRefinement.replay (BickfordRefinement.tapeStep table) k a = some f)
    (targetView : view f = some v) :
    ∃ u, view a = some u ∧
      Common.run (Pitt.sourceStep (toPittTable table)) k u = some v := by
  induction k generalizing a with
  | zero =>
    have same : a = f := Option.some.inj path
    subst a
    exact ⟨v,targetView,rfl⟩
  | succ k ih =>
    cases h : BickfordRefinement.tapeStep table a with
    | none => simp [BickfordRefinement.replay,h] at path
    | some b =>
      have tail : BickfordRefinement.replay (BickfordRefinement.tapeStep table) k b = some f := by
        simpa [BickfordRefinement.replay,h] using path
      obtain ⟨u,ub,p⟩ := ih b tail
      obtain ⟨s,sa,next⟩ := step_commutes table a b u h ub
      exact ⟨s,sa,by simp [Common.run,next,p]⟩

theorem view_fits (a : BickfordRefinement.Tape n width)
    (v : Pitt.Configuration) (h : view a = some v) :
    v.state < n ∧ v.head < width := by
  rcases a with ⟨control,tape⟩
  cases control with
  | running i q =>
    simp [view] at h
    subst v
    exact ⟨q.isLt,i.isLt⟩
  | halted i => simp [view] at h
  | exhausted i d => simp [view] at h

/-- Turn a checked ordinary step into Pitt's native inductive path
    constructor, retaining explicit bounds for this instruction. -/
theorem prepend_pitt (m : Pitt.Machine) (rows cells k : Nat)
    (u v f : Pitt.Configuration)
    (uf : u.state < rows ∧ u.head < cells)
    (vf : v.state < rows ∧ v.head < cells)
    (step : Pitt.sourceStep m u = some v)
    (tail : Pitt.SourcePath m rows cells k v f) :
    Pitt.SourcePath m rows cells (k+1) u f := by
  cases h : m u.state (u.tape u.head) with
  | none => simp [Pitt.sourceStep,h] at step
  | some instr =>
    cases e : Pitt.neighbor u.head instr.direction with
    | none => simp [Pitt.sourceStep,h,e] at step
    | some dest =>
      have same : (⟨instr.next,dest,Pitt.sourceTapeWrite u.tape u.head instr.symbol⟩ : Pitt.Configuration) = v := by
        apply Option.some.inj
        simpa [Pitt.sourceStep,h,e] using step
      subst v
      exact .cons u instr dest k f uf.1 uf.2 vf.1 vf.2 h e tail

/-- This is the stronger bridge: the exact same finite source execution
    belongs to Pitt's native inductive path at the same state/cell bounds. -/
theorem prefix_native (table : BTable n) (k : Nat)
    (a f : BickfordRefinement.Tape n width) (v : Pitt.Configuration)
    (path : BickfordRefinement.replay (BickfordRefinement.tapeStep table) k a = some f)
    (targetView : view f = some v) :
    ∃ u, view a = some u ∧
      Pitt.SourcePath (toPittTable table) n width k u v := by
  induction k generalizing a with
  | zero =>
    have same : a = f := Option.some.inj path
    subst a
    exact ⟨v,targetView,.nil v⟩
  | succ k ih =>
    cases h : BickfordRefinement.tapeStep table a with
    | none => simp [BickfordRefinement.replay,h] at path
    | some b =>
      have tail : BickfordRefinement.replay (BickfordRefinement.tapeStep table) k b = some f := by
        simpa [BickfordRefinement.replay,h] using path
      obtain ⟨u,ub,p⟩ := ih b tail
      obtain ⟨s,sa,next⟩ := step_commutes table a b u h ub
      exact ⟨s,sa, prepend_pitt _ _ _ _ s u v
        (view_fits a s sa) (view_fits b u ub) next p⟩

/-- The first cross-construction theorem: a successfully executed Bickford
    board prefix that ends running also has a Pitt native phase execution
    of the same source prefix, for the same finite table and tape width.
    Bickford's count is completed cell transactions; Pitt's is protocol
    phases, with two releases per transaction. Neither is a joule measure. -/
theorem board_prefix_transfer (table : BTable n) (k : Nat)
    (a f : BickfordRefinement.Tape n width) (b : BickfordRefinement.Board n width)
    (path : BickfordRefinement.replay (BickfordRefinement.boardStep table) k
        (BickfordRefinement.compile a) = some b)
    (sourcePath : BickfordRefinement.replay (BickfordRefinement.tapeStep table) k a = some f)
    (v : Pitt.Configuration) (targetView : view f = some v) (remaining : Nat) :
    ∃ u, view a = some u ∧ BickfordRefinement.Related f b ∧
      Common.run (PittRefinement.advance (Pitt.compileTable (toPittTable table) n) n width)
        (5*k) ⟨.readyQuery,Pitt.encode u,.reservoir (2*k+remaining)⟩ =
          some ⟨.readyQuery,Pitt.encode v,.reservoir remaining⟩ := by
  obtain ⟨actual,exactPath,rel⟩ :=
    BickfordRefinement.board_prefix_reflect table k a (BickfordRefinement.compile a) b
      (BickfordRefinement.compile_related a) path
  have same : actual = f := Option.some.inj (exactPath.symm.trans sourcePath)
  subst actual
  obtain ⟨u,hu,p⟩ := prefix_native table k a f v sourcePath targetView
  exact ⟨u,hu,rel,PittRefinement.finite_reservoir_replay _ _ _ _ _ _ p remaining⟩

theorem native_run_eq (step : Common.Step A) (k : Nat) (a : A) :
    BickfordRefinement.replay step k a = Common.run step k a := by
  induction k generalizing a with
  | zero => rfl
  | succ k ih =>
    cases h : step a with
    | none => simp [BickfordRefinement.replay,Common.run,h]
    | some b => simpa [BickfordRefinement.replay,Common.run,h] using ih b

/-- Same source, two different concrete execution protocols. For each
    successful ordinary source prefix ending with a running control,
    Bickford's individual primitive/wiring trace and Pitt's distinct
    hopper-phase trace are both generated by their native proofs.
    The readout of each retained tape agrees under zero extension.
    This is not equality of cost units or qualification of physics. -/
theorem two_carriers_same_prefix (table : BTable n) (k : Nat)
    (a f : BickfordRefinement.Tape n width) (v : Pitt.Configuration)
    (sourcePath : Common.run (BickfordRefinement.tapeStep table) k a = some f)
    (targetView : view f = some v) (remaining : Nat) :
    ∃ u visits b, view a = some u ∧ k ≤ visits ∧
      visits ≤ (2*BickfordRefinement.tau n+4)*k ∧
      Common.run (BickfordSchema.boardAdvance table) visits
        (.ready (BickfordRefinement.compile a)) = some (.ready b) ∧
      BickfordRefinement.Related f b ∧
      Common.run (PittRefinement.advance (Pitt.compileTable (toPittTable table) n) n width)
        (5*k) ⟨.readyQuery,Pitt.encode u,.reservoir (2*k+remaining)⟩ =
          some ⟨.readyQuery,Pitt.encode v,.reservoir remaining⟩ := by
  have sourceNative : BickfordRefinement.replay (BickfordRefinement.tapeStep table) k a = some f :=
    (native_run_eq _ _ _).trans sourcePath
  obtain ⟨u,hu,p⟩ := prefix_native table k a f v sourceNative targetView
  obtain ⟨visits,b,lower,upper,trace,rel⟩ :=
    BickfordSchema.board_primitive_prefix table a f k sourcePath
  exact ⟨u,visits,b,hu,lower,upper,trace,rel,
    PittRefinement.finite_reservoir_replay _ _ _ _ _ _ p remaining⟩

#print axioms two_carriers_same_prefix
#print axioms prefix_native
#print axioms board_prefix_transfer
#print axioms step_commutes
#print axioms prefix_commutes
#print axioms extend_write
#print axioms left_commutes
#print axioms right_commutes
#print axioms halt_tape
end PriorArt.CompareSources
