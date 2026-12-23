import ResourceComparison
import Design

/-!
# Parametric comparison along certified local instruction paths

Compare the independent Bickford cyclic-ring completion and UMC Direct.
Normalize only the literal primitive basis; do not identify transport
events with switch crossings or compare alternative implementations
that have not been optimized. The source convention below permits a
halt instruction only when it preserves the scanned bit, as UMC Direct's
absent instruction does.
-/
namespace PriorArt.ResourceBounds
open PriorArt.BickfordRefinement
open FixedNeighbor FixedNeighbor.SignedReplay

/-- Translate the source table, not its native switch implementation. -/
def directTable (table : Fin n → Bool → Rule n) : Cocke.Machine n :=
  fun q b =>
    let r := table q b
    match r.next with
    | .halt => none
    | .left next => some ⟨r.write,true,next⟩
    | .right next => some ⟨r.write,false,next⟩

def HaltPreserving (table : Fin n → Bool → Rule n) : Prop :=
  ∀ q b, (table q b).next = .halt → (table q b).write = b

theorem desired_agrees (table : Fin n → Bool → Rule n)
    (compatible : HaltPreserving table) (q : Fin n) (b : Bool) :
    Direct.desired b (directTable table q b) = (table q b).write := by
  cases e : (table q b).next with
  | halt =>
    simp [directTable,e,Direct.desired]
    exact (compatible q b e).symm
  | left next => simp [directTable,e,Direct.desired]
  | right next => simp [directTable,e,Direct.desired]

/-- Cost argument records the binary write outcome, independently of
whether the instruction leaves via a neighboring cell or halt. -/
def changes (table : Fin n → Bool → Rule n) (q : Fin n) (b : Bool) : Bool :=
  (table q b).write == !b

/-- Native Bickford double-switch crossings. -/
def bickDouble (n : Nat) (changed : Bool) : Nat :=
  if changed then 9*n+8 else 18*n+16

/-- Exact crossing count of the literal two-S/L-per-double replacement. -/
def bickSL (n : Nat) (changed : Bool) : Nat := 2*bickDouble n changed

/-- UMC native S/L crossings. Its merge translation to double switches
also uses one crossing per S/L crossing, under the declared ideal basis
conversion. -/
def umcSL (q : Nat) (changed : Bool) : Nat :=
  if changed then 25+20*q else 60+40*q

theorem bickSL_formula (n : Nat) (changed : Bool) :
    bickSL n changed = if changed then 18*n+16 else 36*n+32 := by
  cases changed <;> simp [bickSL,bickDouble] <;> omega

/-- Exact cost on the native ring evaluator, not just an upper estimate.
cell_correct proves both the actual result and restored station state. -/
theorem bick_local_exact (table : Fin n → Bool → Rule n) (q : Fin n) (b : Bool) :
    ∃ result, execute table (initial (List.range (3*n)) (.read q) b) = some result ∧
      result.outlet = (table q b).next ∧
      result.stations.Perm ((List.range (3*n)).map
        (PriorArt.Bickford.clean (table q b).write)) ∧
      result.visits = bickDouble n (changes table q b) := by
  obtain ⟨res,path,out,store,cost⟩ := cell_correct table q b
  refine ⟨res,path,out,store,?_⟩
  simp only [cost,bickDouble,changes,tau]
  split <;> simp_all <;> omega

/-- Direct's existing cost expression agrees with the same write-change
condition for a compatible source table. -/
theorem umc_cost_exact (table : Fin n → Bool → Rule n)
    (compatible : HaltPreserving table) (q : Fin n) (b : Bool) :
    Direct.visits (directTable table) q b = umcSL q.val (changes table q b) := by
  unfold Direct.visits umcSL changes
  rw [desired_agrees table compatible]
  simp

/-- Ground the arithmetic in UMC's actual primitive Steps theorem. -/
theorem umc_local_exact (table : Fin n → Bool → Rule n)
    (compatible : HaltPreserving table) (q : Fin n) (x : Int) (t : Int → Bool) :
    Steps (Direct.board (directTable table)) (umcSL q.val (changes table q (t x)))
      (Direct.entry x (Direct.slot q false)) (Direct.memory t)
      (Direct.destination x q (directTable table q (t x)))
      (Direct.memory (Direct.update t x (table q (t x)).write)) := by
  have path := Direct.instruction_exact (directTable table) x q t
  rw [umc_cost_exact table compatible q (t x),desired_agrees table compatible q (t x)] at path
  exact path

/-- Halts share the same unchanged-bit branch; same-bit ordinary
moves and halts have the same local crossing formulas. -/
theorem halt_costs (table : Fin n → Bool → Rule n)
    (compatible : HaltPreserving table) (q : Fin n) (b : Bool)
    (halt : (table q b).next = .halt) :
    bickDouble n (changes table q b) = 18*n+16 ∧
    bickSL n (changes table q b) = 36*n+32 ∧
    Direct.visits (directTable table) q b = 60+40*q.val := by
  have write := compatible q b halt
  have unchanged : changes table q b = false := by
    cases b <;> simp_all [changes]
  simp [unchanged,bickDouble,bickSL,umc_cost_exact table compatible,umcSL]
  omega

/-! ## Pointwise inequalities, in the same S/L basis -/

theorem changed_lt_iff (n q : Nat) :
    umcSL q true < bickSL n true ↔ 20*q+9 < 18*n := by
  simp [umcSL,bickSL,bickDouble]
  omega

theorem changed_ne (n q : Nat) : umcSL q true ≠ bickSL n true := by
  simp [umcSL,bickSL,bickDouble]
  omega

theorem unchanged_lt_iff (n q : Nat) :
    umcSL q false < bickSL n false ↔ 10*q+7 < 9*n := by
  simp [umcSL,bickSL,bickDouble]
  omega

theorem unchanged_eq_iff (n q : Nat) :
    umcSL q false = bickSL n false ↔ 10*q+7 = 9*n := by
  simp [umcSL,bickSL,bickDouble]
  omega

/-- For changed-bit instructions all n state indices favor Direct
strictly exactly when 1 ≤ n ≤ 5. Beyond that, high-numbered states
give genuine counterexamples to pointwise dominance. -/
theorem changed_all_strict (n : Nat) (positive : 0 < n) :
    (∀ q : Fin n, umcSL q.val true < bickSL n true) ↔ n ≤ 5 := by
  constructor
  · intro all
    let q : Fin n := ⟨n-1,by omega⟩
    have inequality := (changed_lt_iff n q.val).mp (all q)
    dsimp [q] at inequality
    omega
  · intro small q
    apply (changed_lt_iff n q.val).mpr
    have fit := q.isLt
    omega

theorem unchanged_all_strict (n : Nat) (positive : 0 < n) :
    (∀ q : Fin n, umcSL q.val false < bickSL n false) ↔ n ≤ 2 := by
  constructor
  · intro all
    let q : Fin n := ⟨n-1,by omega⟩
    have inequality := (unchanged_lt_iff n q.val).mp (all q)
    dsimp [q] at inequality
    omega
  · intro small q
    apply (unchanged_lt_iff n q.val).mpr
    have fit := q.isLt
    omega

theorem unchanged_all_weak (n : Nat) (positive : 0 < n) :
    (∀ q : Fin n, umcSL q.val false ≤ bickSL n false) ↔ n ≤ 3 := by
  constructor
  · intro all
    let q : Fin n := ⟨n-1,by omega⟩
    have inequality := all q
    simp [q,umcSL,bickSL,bickDouble] at inequality
    omega
  · intro small q
    have fit := q.isLt
    simp [umcSL,bickSL,bickDouble]
    omega

/-- Concrete counterexamples in the common S/L basis. -/
theorem changed_counterexamples :
    umcSL 0 true < bickSL 1 true ∧ bickSL 6 true < umcSL 5 true := by decide

theorem unchanged_counterexamples :
    umcSL 0 false < bickSL 1 false ∧
    umcSL 2 false = bickSL 3 false ∧
    bickSL 4 false < umcSL 3 false := by decide

/-! ## Literal double-switch basis using the S/L output-merge translation -/

theorem double_changed_lt_iff (n q : Nat) :
    umcSL q true < bickDouble n true ↔ 20*q+17 < 9*n := by
  simp [umcSL,bickDouble]
  omega

theorem double_unchanged_lt_iff (n q : Nat) :
    umcSL q false < bickDouble n false ↔ 40*q+44 < 18*n := by
  simp [umcSL,bickDouble]
  omega

theorem double_counterexamples :
    bickDouble 1 true < umcSL 0 true ∧ umcSL 0 true < bickDouble 2 true ∧
    bickDouble 2 false < umcSL 0 false ∧ umcSL 0 false < bickDouble 3 false := by decide

/-! ## Aggregate instruction-path formulas -/

/-- A profile contains the counts of changed and unchanged writes, and
the sums of zero-based state indices in those two groups. It is only
an accounting summary of observed source rows, not a machine controller. -/
structure Profile where
  changedCount : Nat := 0
  sameCount : Nat := 0
  changedRanks : Nat := 0
  sameRanks : Nat := 0
  deriving Repr

def profile (table : Fin n → Bool → Rule n) : List (Fin n × Bool) → Profile
  | [] => {}
  | (q,b)::rest =>
    let p := profile table rest
    if changes table q b then
      {p with changedCount := p.changedCount+1, changedRanks := p.changedRanks+q.val}
    else
      {p with sameCount := p.sameCount+1, sameRanks := p.sameRanks+q.val}

def totalBickSL (table : Fin n → Bool → Rule n) (rows : List (Fin n × Bool)) : Nat :=
  (rows.map (fun (q,b) => bickSL n (changes table q b))).sum

def totalUMC (table : Fin n → Bool → Rule n) (rows : List (Fin n × Bool)) : Nat :=
  (rows.map (fun (q,b) => umcSL q.val (changes table q b))).sum

/-- Bickford literal crossing count depends on the changed/unchanged
counts, not the order or numbering of states in those classes. -/
theorem bick_path_formula (table : Fin n → Bool → Rule n)
    (rows : List (Fin n × Bool)) :
    let p := profile table rows
    totalBickSL table rows = p.changedCount*(18*n+16) + p.sameCount*(36*n+32) := by
  induction rows with
  | nil => simp [profile,totalBickSL]
  | cons row rest ih =>
    rcases row with ⟨q,b⟩
    have shape : totalBickSL table ((q,b)::rest) =
      bickSL n (changes table q b) + totalBickSL table rest := rfl
    rw [shape,ih]
    cases c : changes table q b <;> simp [profile,c,bickSL_formula,Nat.add_mul] <;> omega

/-- Direct's count also depends on the sum of state indices in each
write group. A semantics-preserving renumbering of states can therefore
alter its native crossing count, unlike this Bickford ring's count. -/
theorem direct_path_formula (table : Fin n → Bool → Rule n)
    (rows : List (Fin n × Bool)) :
    let p := profile table rows
    totalUMC table rows = 25*p.changedCount+60*p.sameCount+
      20*p.changedRanks+40*p.sameRanks := by
  induction rows with
  | nil => simp [profile,totalUMC]
  | cons row rest ih =>
    rcases row with ⟨q,b⟩
    have shape : totalUMC table ((q,b)::rest) =
      umcSL q.val (changes table q b) + totalUMC table rest := rfl
    rw [shape,ih]
    cases c : changes table q b <;> simp [profile,c,umcSL,Nat.mul_add] <;> omega

/-- For a nonempty actual sequence of source rows, summing the local
exact contracts establishes the common-basis total comparison. The
profile itself does not assert that an arbitrary row sequence is
a legal source execution. -/
theorem path_comparison (table : Fin n → Bool → Rule n)
    (rows : List (Fin n × Bool)) :
    let p := profile table rows
    totalUMC table rows < totalBickSL table rows ↔
      25*p.changedCount+60*p.sameCount+20*p.changedRanks+40*p.sameRanks <
      p.changedCount*(18*n+16)+p.sameCount*(36*n+32) := by
  rw [bick_path_formula,direct_path_formula]

/-- Every n≥4 admits state-level examples favoring opposite directions
in the unchanged-bit comparison; the universal advantage claim fails
for a full infinite family, not just one number. -/
theorem unchanged_mixed_every (n : Nat) (large : 4 ≤ n) :
    (∃ q : Fin n, umcSL q.val false < bickSL n false) ∧
    (∃ q : Fin n, bickSL n false < umcSL q.val false) := by
  refine ⟨⟨⟨0,by omega⟩,?_⟩,⟨⟨n-1,by omega⟩,?_⟩⟩
  · simp [umcSL,bickSL,bickDouble]; omega
  · simp [umcSL,bickSL,bickDouble]; omega

theorem changed_mixed_every (n : Nat) (large : 6 ≤ n) :
    (∃ q : Fin n, umcSL q.val true < bickSL n true) ∧
    (∃ q : Fin n, bickSL n true < umcSL q.val true) := by
  refine ⟨⟨⟨0,by omega⟩,?_⟩,⟨⟨n-1,by omega⟩,?_⟩⟩
  · simp [umcSL,bickSL,bickDouble]; omega
  · simp [umcSL,bickSL,bickDouble]; omega

/-- Real source-table witnesses, rather than treating arithmetic state
indices as an assumption about realizability. Each instruction goes
right and keeps its source state; the target neighbor can be installed. -/
def alwaysChange (q : Fin n) (b : Bool) : Rule n := ⟨!b,.right q⟩
def alwaysKeep (q : Fin n) (b : Bool) : Rule n := ⟨b,.right q⟩

theorem alwaysChange_compatible : HaltPreserving (alwaysChange (n := n)) := by
  intro q b halt
  cases halt

theorem alwaysKeep_compatible : HaltPreserving (alwaysKeep (n := n)) := by
  intro q b _
  rfl

/-- At n=6, q=5 the concrete Bickford traversal crosses 62 doubles,
so its literal S/L replacement crosses 124; the corresponding Direct
instruction crosses 125. The exact result comes from the native
certified local execution, not a hypothetical cost assignment. -/
theorem changed_witness :
    ∃ res : Complete 6,
      execute alwaysChange (initial (List.range (3*6)) (.read (5 : Fin 6)) false) = some res ∧
      res.visits = 62 ∧ Direct.visits (directTable alwaysChange) (5 : Fin 6) false = 125 := by
  obtain ⟨res,path,_,_,count⟩ := bick_local_exact alwaysChange (5 : Fin 6) false
  exact ⟨res,path,count,rfl⟩

theorem unchanged_witness :
    ∃ res : Complete 4,
      execute alwaysKeep (initial (List.range (3*4)) (.read (3 : Fin 4)) false) = some res ∧
      res.visits = 88 ∧ Direct.visits (directTable alwaysKeep) (3 : Fin 4) false = 180 := by
  obtain ⟨res,path,_,_,count⟩ := bick_local_exact alwaysKeep (3 : Fin 4) false
  exact ⟨res,path,count,rfl⟩

#print axioms desired_agrees
#print axioms bick_local_exact
#print axioms umc_cost_exact
#print axioms umc_local_exact
#print axioms halt_costs
#print axioms changed_all_strict
#print axioms unchanged_all_strict
#print axioms unchanged_all_weak
#print axioms changed_counterexamples
#print axioms unchanged_counterexamples
#print axioms double_counterexamples
#print axioms bick_path_formula
#print axioms direct_path_formula
#print axioms path_comparison
#print axioms unchanged_mixed_every
#print axioms changed_mixed_every
#print axioms changed_witness
#print axioms unchanged_witness
end PriorArt.ResourceBounds
