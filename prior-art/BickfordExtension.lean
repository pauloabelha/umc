import BickfordObservable
import CompareSources

/-!
# Uniform finite capacity extension of the Bickford-basis reconstruction

The source is one-sided, with a distinct left boundary and right capacity
outcome. Appending cells changes neither 3n-mouth local ring construction
nor program wires inside the old interval. This is an ideal semantic
extension theorem, not a physical geometry, power or manufacturability
claim.
-/
namespace PriorArt.BickfordExtension

open PriorArt.Bickford
open PriorArt.BickfordRefinement
open PriorArt.BickfordSchema

def embed (h : w ≤ larger) (i : Fin w) : Fin larger :=
  ⟨i.val, Nat.lt_of_lt_of_le i.isLt h⟩

def extend (_h : w ≤ larger) (f : Fin w → A) (blank : A) : Fin larger → A :=
  fun i => if hi : i.val < w then f ⟨i.val,hi⟩ else blank

@[simp] theorem extend_embed (h : w ≤ larger) (f : Fin w → A) (blank : A)
    (i : Fin w) : extend h f blank (embed h i) = f i := by
  simp [extend,embed,i.isLt]

theorem extend_overwrite (h : w ≤ larger) (f : Fin w → A) (blank value : A)
    (i : Fin w) :
    extend h (overwrite f i value) blank =
    overwrite (extend h f blank) (embed h i) value := by
  funext j
  by_cases e : j = embed h i
  · subst j
    simp [overwrite]
  · by_cases within : j.val < w
    · have ne : (⟨j.val,within⟩ : Fin w) ≠ i := by
        intro same
        apply e
        exact Fin.ext (congrArg (fun x : Fin w => x.val) same)
      simp [overwrite,extend,within,ne,e]
    · simp [overwrite,extend,within,e]

def widenControl (h : w ≤ larger) : Control n w → Control n larger
  | .running i q => .running (embed h i) q
  | .halted i => .halted (embed h i)
  | .exhausted i d => .exhausted (embed h i) d

def ordinary (c : Control n w) : Prop :=
  match c with
  | .exhausted _ _ => False
  | _ => True

/-- Neighbor wires within the old capacity commute with adding blank
cells at the right. A prior capacity exit is deliberately excluded. -/
theorem widen_neighbor (h : w ≤ larger) (i : Fin w) (d : Destination n)
    (ok : ordinary (nextControl i d)) :
    widenControl h (nextControl i d) = nextControl (embed h i) d := by
  cases d with
  | halt => rfl
  | left q =>
    by_cases e : 0 < i.val
    · simp [nextControl,e,widenControl,embed]
    · simp [nextControl,e,ordinary] at ok
  | right q =>
    by_cases e : i.val+1 < w
    · have fit : i.val+1 < larger := by omega
      simp [nextControl,e,widenControl,embed,fit]
    · simp [nextControl,e,ordinary] at ok

def widenTape (h : w ≤ larger) (a : Tape n w) : Tape n larger :=
  ⟨widenControl h a.control,extend h a.tape false⟩

def blankRing (n : Nat) : List Station := (List.range (3*n)).map (clean false)

def widenBoard (h : w ≤ larger) (b : Board n w) : Board n larger :=
  ⟨widenControl h b.control,extend h b.rings (blankRing n)⟩

def widenPhase (h : w ≤ larger) : BoardPhase n w → BoardPhase n larger
  | .ready b => .ready (widenBoard h b)
  | .active i c other => .active (embed h i) c (extend h other (blankRing n))

def phaseOrdinary (p : BoardPhase n width) : Prop :=
  match p with
  | .ready b => ordinary b.control
  | .active _ _ _ => True

theorem widen_compile (h : w ≤ larger) (a : Tape n w) :
    widenBoard h (compile a) = compile (widenTape h a) := by
  rcases a with ⟨ctrl,tape⟩
  unfold widenBoard compile widenTape
  congr
  funext i
  by_cases hi : i.val < w <;> simp [extend,hi,blankRing]

theorem widen_related (h : w ≤ larger) (a : Tape n w) (b : Board n w)
    (rel : Related a b) : Related (widenTape h a) (widenBoard h b) := by
  constructor
  · exact congrArg (widenControl h) rel.1
  · intro j
    by_cases inside : j.val < w
    · obtain ⟨ids,valid,stored⟩ := rel.2 ⟨j.val,inside⟩
      exact ⟨ids,valid,by simpa [widenTape,widenBoard,extend,inside] using stored⟩
    · exact ⟨_,List.Perm.refl _,by simp [widenTape,widenBoard,extend,inside,blankRing]⟩

/-- One actual primitive/wire event agrees in the larger tape whenever
the old resulting phase is not capacity exhausted. In an active ring
the native transition is literally unchanged; the added cells are
untouched. -/
theorem widen_advance (table : Fin n → Bool → Rule n)
    (h : w ≤ larger) (s t : BoardPhase n w)
    (path : boardAdvance table s = some t) (ok : phaseOrdinary t) :
    boardAdvance table (widenPhase h s) = some (widenPhase h t) := by
  cases s with
  | ready b =>
    rcases b with ⟨control,rings⟩
    cases control with
    | halted i => simp [boardAdvance] at path
    | exhausted i d => simp [boardAdvance] at path
    | running i q =>
      have eq : t = .active i (.active (enterFrom (.read q) (rings i)))
          (overwrite rings i []) := (Option.some.inj path).symm
      subst t
      simp [boardAdvance,widenPhase,widenBoard,widenControl,
        extend_embed,extend_overwrite]
  | active i cell other =>
    cases cell with
    | active c =>
      cases e : advance table (.active c) with
      | none => simp [boardAdvance,e] at path
      | some c' =>
        have eq : t = .active i c' other := by
          exact (Option.some.inj (by simpa [boardAdvance,e] using path)).symm
        subst t
        simp [boardAdvance,widenPhase,e]
    | completed out stations =>
      have eq : t = .ready ⟨nextControl i out,overwrite other i stations⟩ :=
        (Option.some.inj path).symm
      subst t
      have fit : ordinary (nextControl i out) := ok
      simp [boardAdvance,widenPhase,widenBoard,widen_neighbor h i out fit,
        extend_overwrite]

/-- Any phase with a successor cannot have already exhausted capacity. -/
theorem predecessor_ordinary (table : Fin n → Bool → Rule n)
    (s t : BoardPhase n w) (path : boardAdvance table s = some t) :
    phaseOrdinary s := by
  cases s with
  | active i c other => trivial
  | ready b =>
    rcases b with ⟨control,rings⟩
    cases control with
    | running i q => trivial
    | halted i => trivial
    | exhausted i d => simp [boardAdvance] at path

/-- Literal primitive-prefix extension: identical event count and
widened target phase, not merely re-simulation with a different trace
length. Extending into already exhausted capacity is outside the
hypothesis. -/
theorem widen_primitive_prefix (table : Fin n → Bool → Rule n)
    (h : w ≤ larger) (k : Nat) (s t : BoardPhase n w)
    (path : Common.run (boardAdvance table) k s = some t)
    (ok : phaseOrdinary t) :
    Common.run (boardAdvance table) k (widenPhase h s) =
      some (widenPhase h t) := by
  induction k generalizing s with
  | zero =>
    have eq : s = t := Option.some.inj path
    subst s
    rfl
  | succ k ih =>
    cases e : boardAdvance table s with
    | none => simp [Common.run,e] at path
    | some next =>
      have tail : Common.run (boardAdvance table) k next = some t := by
        simpa [Common.run,e] using path
      have nextOK : phaseOrdinary next := by
        cases k with
        | zero =>
          have eq : next = t := Option.some.inj tail
          exact eq ▸ ok
        | succ k =>
          cases hh : boardAdvance table next with
          | none => simp [Common.run,hh] at tail
          | some z => exact predecessor_ordinary table next z hh
      have first := widen_advance table h s next e nextOK
      simp [Common.run,first,ih next tail]

/-- A bounded initialized trace can be replayed byte-for-byte at the
primitive event level on a larger board (same event count), and all
new cells remain initialized while old addresses are preserved. -/
theorem widen_initialized_prefix (table : Fin n → Bool → Rule n)
    (h : w ≤ larger) (k : Nat) (a : Tape n w) (b : Board n w)
    (path : Common.run (boardAdvance table) k (.ready (compile a)) = some (.ready b))
    (ok : ordinary b.control) :
    Common.run (boardAdvance table) k (.ready (compile (widenTape h a))) =
      some (.ready (widenBoard h b)) := by
  have p := widen_primitive_prefix table h k (.ready (compile a)) (.ready b) path ok
  simpa [widenPhase,widen_compile] using p

/-- Finite nonblank support is necessary to initialize a finite physical
tape with exactly the same infinite source tape by blank extension. -/
def supported (c : Pitt.Configuration) (width : Nat) : Prop :=
  ∀ j, width ≤ j → c.tape j = false

def crop (c : Pitt.Configuration) (qfits : c.state < n) (hfits : c.head < width) :
    Tape n width :=
  ⟨.running ⟨c.head,hfits⟩ ⟨c.state,qfits⟩, fun i => c.tape i.val⟩

theorem crop_view (c : Pitt.Configuration) (qfits : c.state < n) (hfits : c.head < width)
    (support : supported c width) :
    CompareSources.view (crop c qfits hfits) = some c := by
  rcases c with ⟨state,head,tape⟩
  simp only [crop,CompareSources.view,Option.some.injEq]
  congr
  funext j
  by_cases hj : j < width
  · simp [CompareSources.extendTape,hj]
  · simp only [CompareSources.extendTape,dif_neg hj]
    exact (support j (by omega)).symm

theorem transition_fits (table : CompareSources.BTable n) (q : Nat) (b : Bool)
    (act : Pitt.Instruction) (edge : CompareSources.toPittTable table q b = some act) :
    q < n ∧ act.next < n := by
  by_cases qfits : q < n
  · refine ⟨qfits,?_⟩
    unfold CompareSources.toPittTable at edge
    rw [dif_pos qfits] at edge
    rcases h : table ⟨q,qfits⟩ b with ⟨written,out⟩
    rw [h] at edge
    cases out with
    | halt => simp at edge
    | left next => cases edge; exact next.isLt
    | right next => cases edge; exact next.isLt
  · simp [CompareSources.toPittTable,qfits] at edge

/-- Pitt's finite-path bound can use the actual fixed n-state table;
there is no need to grow finite control when growing tape. -/
theorem refit_rows (table : CompareSources.BTable n) (rows width k : Nat)
    (a f : Pitt.Configuration)
    (path : Pitt.SourcePath (CompareSources.toPittTable table) rows width k a f) :
    Pitt.SourcePath (CompareSources.toPittTable table) n width k a f := by
  induction path with
  | nil c => exact .nil c
  | cons c action dest steps last qfits hfits nextfits destfits edge move tail ih =>
    have fit := transition_fits table c.state (c.tape c.head) action edge
    exact .cons c action dest steps last fit.1 hfits fit.2 destfits edge move ih

theorem crop_write (t : Nat → Bool) (i : Fin width) (b : Bool) :
    (fun (j : Fin width) => Pitt.sourceTapeWrite t i.val b j.val) =
      overwrite (fun j => t j.val) i b := by
  funext j
  by_cases eq : j = i
  · subst j; simp [Pitt.sourceTapeWrite,overwrite]
  · have ne : j.val ≠ i.val := fun h => eq (Fin.ext h)
    simp [Pitt.sourceTapeWrite,overwrite,eq,ne]

/-- Each actual shared unbounded-source move commutes with cropping to a
large enough finite interval. No assumption about a final tape value is
used to compile the starting tape. -/
theorem crop_step (table : CompareSources.BTable n) (c : Pitt.Configuration)
    (action : Pitt.Instruction) (dest : Nat)
    (qfits : c.state < n) (hfits : c.head < width)
    (nextfits : action.next < n) (destfits : dest < width)
    (edge : CompareSources.toPittTable table c.state (c.tape c.head) = some action)
    (move : Pitt.neighbor c.head action.direction = some dest) :
    tapeStep table (crop c qfits hfits) =
      some (crop ⟨action.next,dest,
        Pitt.sourceTapeWrite c.tape c.head action.symbol⟩ nextfits destfits) := by
  unfold CompareSources.toPittTable at edge
  rw [dif_pos qfits] at edge
  rcases h : table ⟨c.state,qfits⟩ (c.tape c.head) with ⟨written,out⟩
  rw [h] at edge
  cases out with
  | halt => simp at edge
  | left next =>
    have same : action = ⟨next.val,written,.left⟩ := (Option.some.inj edge).symm
    subst action
    have fits : 0 < c.head := by
      cases hh : c.head
      · simp [Pitt.neighbor,hh] at move
      · omega
    have hd : c.head-1 = dest := by
      cases hh : c.head
      · omega
      · simpa [Pitt.neighbor,hh] using move
    simp only [crop,tapeStep,h,nextControl,fits,dif_pos]
    rw [crop_write c.tape ⟨c.head,hfits⟩ written]
    cases hd
    rfl
  | right next =>
    have same : action = ⟨next.val,written,.right⟩ := (Option.some.inj edge).symm
    subst action
    have hd : c.head+1 = dest := by simpa [Pitt.neighbor] using move
    have fit : c.head+1 < width := by omega
    simp only [crop,tapeStep,h,nextControl,fit,dif_pos]
    rw [crop_write c.tape ⟨c.head,hfits⟩ written]
    cases hd
    rfl

/-- Finite nonblank support is preserved by every move inside the
chosen width. -/
theorem support_path (m : Pitt.Machine) (rows width k : Nat)
    (a f : Pitt.Configuration) (path : Pitt.SourcePath m rows width k a f)
    (support : supported a width) : supported f width := by
  induction path with
  | nil c => exact support
  | cons c action dest steps last qfits hfits nextfits destfits edge move tail ih =>
    apply ih
    intro j outside
    have ne : j ≠ c.head := by omega
    simpa [Pitt.sourceTapeWrite,ne] using support j outside

/-- Crop and execute every finite ordinary path in the shared source. -/
theorem crop_prefix (table : CompareSources.BTable n) (width k : Nat)
    (a f : Pitt.Configuration)
    (path : Pitt.SourcePath (CompareSources.toPittTable table) n width k a f)
    (qfits : a.state < n) (hfits : a.head < width) :
    ∃ (lastQ : f.state < n) (lastH : f.head < width),
      Common.run (tapeStep table) k (crop a qfits hfits) =
        some (crop f lastQ lastH) := by
  induction path with
  | nil c => exact ⟨qfits,hfits,rfl⟩
  | cons c action dest steps last qf hf nf df edge move tail ih =>
    obtain ⟨lastQ,lastH,rest⟩ := ih nf df
    refine ⟨lastQ,lastH,?_⟩
    simp [Common.run,crop_step table c action dest qfits hfits nf df edge move,rest]

/-- Any finite successful path of the shared one-sided unbounded source,
starting from finite nonblank support and a valid state, has a sufficiently
large finite Bickford board of the *same* n-state program. Decode its
entire final tape by reading built cells and zero-extending the suffix.
The construction does not need to precompute the path in order to encode
the input; this existence theorem determines a sufficient capacity. -/
theorem every_finite_shared (table : CompareSources.BTable n) (k : Nat)
    (a f : Pitt.Configuration)
    (path : Pitt.UnboundedPath (CompareSources.toPittTable table) k a f)
    (startQ : a.state < n) (finiteSupport : ∃ w, supported a w) :
    ∃ (width : Nat) (initialH : a.head < width)
      (lastQ : f.state < n) (lastH : f.head < width) (visits : Nat) (board : Board n width),
      k ≤ visits ∧ visits ≤ (2*tau n+4)*k ∧
      Common.run (boardAdvance table) visits
        (.ready (compile (crop a startQ initialH))) = some (.ready board) ∧
      Related (crop f lastQ lastH) board ∧
      supported f width ∧
      CompareSources.view (crop f lastQ lastH) = some f := by
  obtain ⟨supportWidth,support⟩ := finiteSupport
  obtain ⟨rows,cells,bounded⟩ := Pitt.finite_capacity _ k a f path
  let width := max cells (max supportWidth (a.head+1))
  have initialH : a.head < width := by dsimp [width]; omega
  have cp : cells ≤ width := by dsimp [width]; omega
  have support' : supported a width := by
    intro j outside
    exact support j (by dsimp [width] at outside; omega)
  have bounded' := Pitt.sourcePath_extend _ a f bounded (Nat.le_refl _) cp
  have native := refit_rows table rows width k a f bounded'
  obtain ⟨lastQ,lastH,source⟩ := crop_prefix table width k a f native startQ initialH
  obtain ⟨visits,b,lo,hi,trace,rel⟩ :=
    board_primitive_prefix table (crop a startQ initialH) (crop f lastQ lastH) k source
  have finalSupport := support_path _ n width k a f native support'
  exact ⟨width,initialH,lastQ,lastH,visits,b,lo,hi,trace,rel,
    finalSupport,crop_view f lastQ lastH finalSupport⟩

#print axioms extend_overwrite
#print axioms widen_neighbor
#print axioms widen_compile
#print axioms widen_related
#print axioms widen_advance
#print axioms widen_primitive_prefix
#print axioms widen_initialized_prefix
#print axioms crop_view
#print axioms transition_fits
#print axioms crop_step
#print axioms crop_prefix
#print axioms every_finite_shared

end PriorArt.BickfordExtension
