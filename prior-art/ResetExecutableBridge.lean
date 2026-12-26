import ResetCompiler
import ExecutableLabelCut

/-!
# Independent executable reductions commute on constant-reset circuits

The graph-to-table compiler and the circuit-to-product checker were developed
independently. This file checks their composition using the actual compiled
rows and primitive circuit. It also identifies the two backward searches
extensionally, without assuming an oracle for graph reachability.
-/
namespace PriorArt.ResetExecutableBridge
open ResetCut ResetCompiler LabelCutForward Network

variable {V C : Type} (g : Graph V C) (d : EdgeTest g)
variable [DecidableEq V] [DecidableEq C]

/- Both programs compute the same bounded reachability predicate. They
    need not return lists in the same order. -/
omit [DecidableEq C] in
theorem levels_membership (p q : C) (u v : V) (n : Nat) :
    u ∈ levels g d p q v n ↔
    u ∈ ExecutableLabelCut.backward g.vertices
      (fun a b => d.test a p b || d.test a q b) v n := by
  rw [levels_correct, ExecutableLabelCut.backward_iff _ g.vertices_all]
  constructor
  · rintro ⟨k,h,path⟩
    exact ⟨k,h,walk_mono (fun a b e => by
      simpa [painted,Bool.or_eq_true,d.correct] using e) path⟩
  · rintro ⟨k,h,path⟩
    exact ⟨k,h,walk_mono (fun a b e => by
      simpa [painted,Bool.or_eq_true,d.correct] using e) path⟩

/-- Direct executable decision of the input graph's cut predicate. -/
def graphSafe (mask : C → Bool) : Bool :=
  !(ExecutableLabelCut.backward g.vertices
    (fun u v => g.colours.any (fun c => !mask c && d.test u c v))
    g.target g.vertices.length).contains g.source

omit [DecidableEq V] [DecidableEq C] in
theorem live_correct (mask : C → Bool) (u v : V) :
    (g.colours.any (fun c => !mask c && d.test u c v)) = true ↔
      live g mask u v := by
  simp only [List.any_eq_true,g.colours_all,true_and,Bool.and_eq_true,
    Bool.not_eq_true',d.correct,live]
  constructor <;> rintro ⟨r,a,b⟩ <;> exact ⟨r,b,a⟩

omit [DecidableEq C] in
theorem graphSafe_correct (mask : C → Bool) :
    graphSafe g d mask = true ↔ Cut g mask := by
  simp only [graphSafe,Bool.not_eq_true',Bool.eq_false_iff,Cut]
  change (¬ _ = true) ↔ _
  rw [List.contains_iff_mem,ExecutableLabelCut.backward_iff _ g.vertices_all]
  apply not_congr
  constructor
  · rintro ⟨k,_,p⟩
    exact ⟨k,walk_mono (fun u v => (live_correct g d mask u v).mp) p⟩
  · intro p
    obtain ⟨k,bound,short⟩ := bounded_reach _ g.vertices
      (fun u _ _ => g.vertices_all u) p
    exact ⟨k,bound,walk_mono (fun u v => (live_correct g d mask u v).mpr) short⟩

-- Equality on the finite state enumeration is a computational operation.
-- Derive the finite state equality; keep function/configuration instances
-- local to this module. No noncomputable equality oracle is used.
deriving instance DecidableEq for ResetCut.State

local instance : DecidableEq (Unit → State g) := fun s t =>
  if h : s () = t () then isTrue (by funext u; cases u; exact h)
  else isFalse fun e => h (congrFun e ())

local instance : DecidableEq (Position Unit (Input C) Unit) := fun a b => by
  cases a <;> cases b
  · rename_i u i v j
    exact if h : i = j then isTrue (by cases u; cases v; cases h; rfl)
      else isFalse fun e => h (Position.inlet.inj e).2
  · exact isFalse (by intro e; cases e)
  · exact isFalse (by intro e; cases e)
  · rename_i u v; cases u; cases v; exact isTrue rfl

local instance : DecidableEq (Config Unit (Input C) Unit (State g)) := fun a b =>
  if h : a.position = b.position then
    if k : a.retained = b.retained then isTrue (by cases a; cases b; cases h; cases k; rfl)
    else isFalse fun e => k (congrArg Config.retained e)
  else isFalse fun e => h (congrArg Config.position e)

def stores : List (Unit → State g) :=
    (states g).map (fun s _ => s)
def ports : List (ResetTable.Loc (Input C)) :=
    .inr () :: (inputs g).map Sum.inl
def letters : List (ResetTable.Letter (Input C)) :=
    (ports g).flatMap fun p => (ports g).map fun q => (p,q)
def pos : ResetTable.Loc (Input C) → Position Unit (Input C) Unit
  | .inl i => .inlet () i
  | .inr e => .exit e
def configs : List (Config Unit (Input C) Unit (State g)) :=
    (ports g).flatMap fun p => (stores g).map fun s => ⟨pos p,s⟩

omit [DecidableEq V] [DecidableEq C] in
theorem stores_all (s : Unit → State g) : s ∈ stores g := by
  exact List.mem_map.mpr ⟨s (),states_all g _,by funext u; cases u; rfl⟩

omit [DecidableEq V] [DecidableEq C] in
theorem ports_all (p : ResetTable.Loc (Input C)) : p ∈ ports g := by
  cases p with
  | inl i =>
    exact List.mem_cons_of_mem _ (List.mem_map.mpr ⟨i,inputs_all g i,rfl⟩)
  | inr e => cases e; simp [ports]

omit [DecidableEq V] [DecidableEq C] in
theorem letters_all (a : ResetTable.Letter (Input C)) : a ∈ letters g := by
  rcases a with ⟨x,y⟩
  exact List.mem_flatMap.mpr ⟨x,ports_all g x,List.mem_map.mpr ⟨y,ports_all g y,rfl⟩⟩

omit [DecidableEq V] [DecidableEq C] in
theorem configs_all (q : Config Unit (Input C) Unit (State g)) : q ∈ configs g := by
  rcases q with ⟨p,s⟩
  cases p with
  | inlet u i =>
    cases u
    exact List.mem_flatMap.mpr ⟨.inl i,ports_all g _,List.mem_map.mpr ⟨s,stores_all g s,rfl⟩⟩
  | exit e =>
    exact List.mem_flatMap.mpr ⟨.inr e,ports_all g _,List.mem_map.mpr ⟨s,stores_all g s,rfl⟩⟩

/-- The actual reset compiler, followed by the general circuit checker.
    No reachability oracle and no asserted transition table. This is an exact
    reference checker, not a recommended efficient path for graph cuts. -/
def resetSafe (W : Input C → Bool) : Bool :=
  let c : Circuit Unit (Input C) (ResetTable.Loc (Input C)) Unit (State g) :=
    ResetTable.circuit (ResetCompiler.compile g d)
  ExecutableLabelCut.safe
    (ExecutableLabelCut.compile c
      ResetTable.entry (configs g) (stores g))
    (stores g) (letters g) (inputs g) W (fun _ => State.root)

open OperationalQuotient IOLanguage BoundaryInsulation in
theorem resetSafe_correct (W : Input C → Bool) :
    resetSafe g d W = true ↔ Cut g (restrict W) := by
  unfold resetSafe
  have ce : (ResetTable.circuit (ResetCompiler.compile g d) :
      Circuit Unit (Input C) (ResetTable.Loc (Input C)) Unit (State g)) =
      ResetTable.circuit (ResetCut.table g) := by
    simp [ResetTable.circuit, ResetTable.step, ResetCompiler.compile,
      ResetCut.table, ResetCompiler.compileRow_correct]
  rw [ce]
  exact (ExecutableLabelCut.quotient_correct (S := State g) (ResetTable.circuit (ResetCut.table g) : Circuit Unit (Input C) (ResetTable.Loc (Input C)) Unit (State g)) ResetTable.entry
    ResetTable.entry_inj (ResetTable.terminal_rep (ResetCut.table g))
    (configs g) (configs_all g) (stores g) (stores_all g)
    (letters g) (letters_all g) (inputs g) (inputs_all g)
    W (fun _ => State.root) (fun _ => State.root)).trans
      (ResetCut.quotient_iff_cut g W (fun _ => State.root))

/-- Semantic equivalence is strengthened to equality of executable decisions.
    The full finite circuit may be much larger than its source graph. -/
theorem compiler_checker_commutes (W : Input C → Bool) :
    resetSafe g d W = graphSafe g d (restrict W) := by
  apply Bool.eq_iff_iff.mpr
  exact (resetSafe_correct g d W).trans (graphSafe_correct g d _).symm

section Example

/-- Small graph used to test both answers of the direct decision.
    The second checker agrees by the universal commutation theorem. -/
def oneEdge : Graph Bool Unit where
  edge := fun a _ b => a = false ∧ b = true
  source := false
  target := true
  distinct := by decide
  vertices := [false,true]
  colours := [()]
  vertices_all := by intro u; cases u <;> decide
  colours_all := by intro c; cases c; decide
  vertices_unique := by decide
  colours_unique := by decide

def oneEdgeTest : EdgeTest oneEdge where
  test := fun a _ b => !a && b
  correct := by intro u c v; cases c; cases u <;> cases v <;> simp [oneEdge]

theorem oneEdge_direct :
    graphSafe oneEdge oneEdgeTest (fun _ => false) = false ∧
    graphSafe oneEdge oneEdgeTest (fun _ => true) = true := by decide

theorem oneEdge_compiled :
    resetSafe oneEdge oneEdgeTest (extend (fun _ => false)) = false ∧
    resetSafe oneEdge oneEdgeTest (extend (fun _ => true)) = true := by
  rw [compiler_checker_commutes,compiler_checker_commutes,restrict_extend,restrict_extend]
  exact oneEdge_direct
end Example

#print axioms compiler_checker_commutes
#print axioms oneEdge_compiled
end PriorArt.ResetExecutableBridge
