import ResetCut

/-!
# Computing the constant-reset table

The compiler takes an explicit edge test. Its reachability subroutine
builds a bounded sequence of lists of vertices. At each stage it stores
the preceding list once and scans the finite vertex set. The proof below
identifies every row of the resulting table with the semantic construction.
-/
namespace PriorArt.ResetCompiler
open ResetTable ResetCut LabelCutForward

variable {V C : Type} (g : Graph V C)

/-- An executable test for a graph supplied in the mathematical interface. -/
structure EdgeTest (G : Graph V C) where
  test : V → C → V → Bool
  correct : ∀ u p v, test u p v = true ↔ G.edge u p v

variable (d : EdgeTest g) [DecidableEq V]

/-- Vertices that can reach v in at most the given number of p/q steps. -/
def levels (p q : C) (v : V) : Nat → List V
  | 0 => [v]
  | n+1 =>
    let prev := levels p q v n
    g.vertices.filter fun u =>
      u == v || g.vertices.any fun w =>
        (d.test u p w || d.test u q w) && prev.contains w

theorem levels_correct (p q : C) (v : V) (n : Nat) (u : V) :
    u ∈ levels g d p q v n ↔
    ∃ k, k ≤ n ∧ Walk (fun x y => painted g p q x none y) u k v := by
  induction n generalizing u with
  | zero =>
    constructor
    · intro h
      have e : u = v := by simpa [levels] using h
      subst u
      exact ⟨0,Nat.le_refl _,.nil _⟩
    · rintro ⟨k,le,path⟩
      have z : k = 0 := by omega
      subst k
      cases path
      simp [levels]
  | succ n ih =>
    rw [levels]
    simp only [List.mem_filter,g.vertices_all,true_and,Bool.or_eq_true,beq_iff_eq,
      List.any_eq_true,Bool.and_eq_true,d.correct,List.contains_iff_mem,ih]
    constructor
    · rintro (rfl | ⟨w,edge,k,le,path⟩)
      · exact ⟨0,Nat.zero_le _,.nil _⟩
      · exact ⟨k+1,Nat.succ_le_succ le,.cons edge path⟩
    · rintro ⟨k,le,path⟩
      cases path with
      | nil => exact Or.inl rfl
      | cons edge tail =>
        exact Or.inr ⟨_,edge,_,Nat.le_of_succ_le_succ le,tail⟩

def pairReach (p q : C) (u v : V) : Bool :=
  (levels g d p q v g.vertices.length).contains u

theorem pairReach_correct (p q : C) (u v : V) :
    pairReach g d p q u v = true ↔ free (painted g p q) u v := by
  rw [pairReach,List.contains_iff_mem,levels_correct]
  constructor
  · rintro ⟨k,_,path⟩
    exact ⟨k,path⟩
  · exact bounded_reach _ _ (fun x _ _ => g.vertices_all x)

variable [DecidableEq C]

def hasEdge (p q : C) (u : V) (r : C) (v : V) : Bool :=
  g.vertices.any fun x => g.vertices.any fun y =>
    pairReach g d p q u x &&
      ((decide (r ≠ p) && decide (r ≠ q) && d.test x r y) &&
        pairReach g d p q y v)

theorem hasEdge_correct (p q : C) (u : V) (r : C) (v : V) :
    hasEdge g d p q u r v = true ↔ compressed (painted g p q) u r v := by
  simp only [hasEdge,List.any_eq_true,g.vertices_all,true_and,Bool.and_eq_true,
    decide_eq_true_eq,d.correct,pairReach_correct,compressed,painted,and_assoc]

/-- Data rows of the compiler. No closure or reachability oracle is used. -/
def compileRow (input : Input C) (s : State g) : Result g :=
  match s,input with
  | .root,.inl p => ret g p (.select p)
  | .root,.inr p =>
    if pairReach g d p p g.source g.target then ret g p .dead else reset g
  | .select p,.inl q =>
    if q ≠ p ∧ ¬ pairReach g d p q g.source g.target then
      ret g q (.ready p q g.source 0)
    else reset g
  | .select p,.inr q =>
    if q ≠ p ∧ pairReach g d p q g.source g.target then ret g q .dead else reset g
  | .ready p q u i,.inl r =>
    if r = q then reset g
    else if r = p then ret g r (.between p q u (advanceIndex g i))
    else
      let v := (slot g p u i).2
      if (slot g p u i).1 = r ∧ hasEdge g d p q u r v ∧ v ≠ g.target then
        ret g r (.between p q v 0)
      else reset g
  | .ready p q u i,.inr r =>
    if slot g p u i = (r,g.target) ∧ hasEdge g d p q u r g.target then
      ret g r .dead
    else reset g
  | .between p q u i,.inl r =>
    if r = q then ret g r (.ready p q u i) else reset g
  | _,_ => reset g

theorem compileRow_correct (input : Input C) (s : State g) :
    compileRow g d input s = row g input s := by
  classical
  cases s <;> cases input <;>
    simp [compileRow,row,connects,pairReach_correct,hasEdge_correct]
  repeat' first | rfl | (apply Subsingleton.elim) | congr 1

def compile : Table (Input C) where
  State := State g
  root := .root
  row := compileRow g d
  resets := by
    have eq : compileRow g d = row g := funext fun i => funext (compileRow_correct g d i)
    rw [eq]
    exact row_resets g

theorem compile_correct : compile g d = table g := by
  have eq : compileRow g d = row g := funext fun i => funext (compileRow_correct g d i)
  unfold compile table
  congr


/-- A flat table that can be evaluated without consulting any proof. -/
def materialize : List (State g × Input C × Result g) :=
  (states g).flatMap (fun s =>
    (inputs g).map (fun i => (s,i,compileRow g d i s)))

theorem materialize_correct (s : State g) (i : Input C) (v : Result g) :
    (s,i,v) ∈ materialize g d ↔ row g i s = v := by
  simp [materialize,states_all,inputs_all,compileRow_correct]

theorem materialize_unique : (materialize g d).Nodup := by
  apply unique_blocks (states_unique g)
  · intro s
    apply List.pairwise_map.mpr
    apply List.Pairwise.imp _ (inputs_unique g)
    intro a b h eq
    exact h (congrArg (fun t => t.2.1) eq)
  · intro a b x hx hy
    obtain ⟨_,_,rfl⟩ := List.mem_map.mp hx
    obtain ⟨_,_,eq⟩ := List.mem_map.mp hy
    exact congrArg Prod.fst eq.symm

theorem materialize_length :
    (materialize g d).length =
      (g.colours.length +
        g.colours.length * (g.colours.length * (g.vertices.length *
          ((g.colours.length * g.vertices.length + 1) * 2))) + 2) *
          (g.colours.length + g.colours.length) := by
  unfold materialize
  rw [uniform_flat_length _ _ (inputs g).length (by intro; simp),states_length,inputs_length]

#print axioms levels_correct
#print axioms compileRow_correct
#print axioms compile_correct
#print axioms materialize_correct
#print axioms materialize_unique
#print axioms materialize_length
end PriorArt.ResetCompiler
