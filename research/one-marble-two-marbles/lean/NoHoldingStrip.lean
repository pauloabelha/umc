import NoHolding
import Decide

/-!
Concrete solo solver for a finite stock with no holding. For each identity
the periodic wiring may differ. The vertex firing count is shared by all
identities. Load is one throughout. The finite archive records previous
firings, including any finite initial phase inscription.

Only compare cuts beyond the archive and the solo launch point. The archive
does not describe a legal solo run: earlier movers could have other colours.
We therefore derive the projected tail invariant directly from conservation
beyond this horizon, and never assume the global mixed prefix was unary.
-/
namespace NoHoldingStrip
open NoHolding Strip BatchCuts
open Strip.Projection
variable {I : Type} [DecidableEq I] {w : Nat}

structure Line (I : Type) (w : Nat) where
  spec : I → Board w
  unit : ∀ i v, (dev (spec i) v).load = 1

def graph (B : Line I w) : Graph I (Site w) where
  route i := dest (B.spec i)
  repeats := by
    intro i u n m
    let D := dev (B.spec i) u
    have pos : 0 < D.period := Nat.succ_pos _
    refine ⟨n + D.period * m, Nat.le_trans (Nat.le_mul_of_pos_left m pos) (Nat.le_add_left _ _), ?_⟩
    change land u.1 (D.out _) = land u.1 (D.out n)
    simp only [Device.out,Nat.add_mul_mod_self_left]

variable (B : Line I w) (s : State I (Site w)) (i : I)
abbrev snap (t : Nat) := solo (graph B) s i t
abbrev trace (t : Nat) := (snap B s i t).archive

def horizon (s : State I (Site w)) (i : I) : Nat :=
  (s.archive.map (fun v => v.1+1)).sum + ((s.pos i).map Prod.fst).getD 0

omit [DecidableEq I] in
theorem phase (s : State I (Site w)) (v : Site w) :
    s.count v = count s.archive v := s.agrees v

theorem initial_zero (b : Board w) (xs : List (Site w)) (v : Site w)
    (h : (xs.map (fun x => x.1+1)).sum < v.1) :
    count xs v = 0 ∧ incoming (net b) (count xs) v = 0 := by
  induction xs with
  | nil =>
    have zero (l : List (Site w)) : fromSites (net b) (count []) v l = 0 := by
      induction l with
      | nil => rfl
      | cons u us ih => simp [fromSites,count,sent,ih]
    exact ⟨rfl,zero _⟩
  | cons u xs ih =>
    simp only [List.map_cons,List.sum_cons] at h
    obtain ⟨c,f⟩ := ih (by omega)
    have ne : u ≠ v := by intro eq; subst u; omega
    have no : dest b u (count xs u) ≠ some v := fun e => by have := near e; omega
    constructor
    · simp [count,ne] at c ⊢; exact c
    · rw [inc_step,f]; simp [net,no]

/-- Conservation for all untouched-downstream vertices, including interactions
    at the first row of every eligible projected tail. -/
theorem balance (t : Nat) (v : Site w) (h : horizon s i < v.1) :
    count (trace B s i t) v + (if (snap B s i t).pos i = some v then 1 else 0) =
      incoming (net (B.spec i)) (count (trace B s i t)) v := by
  induction t with
  | zero =>
    unfold horizon at h
    obtain ⟨cnt,inc⟩ := initial_zero (B.spec i) s.archive v (by omega)
    change count s.archive v + (if s.pos i = some v then 1 else 0) = _
    have no : s.pos i ≠ some v := by
      intro e
      rw [e] at h
      simp at h; omega
    rw [cnt, if_neg no]
    exact inc.symm
  | succ t ih =>
    change count (solo _ _ _ (t+1)).archive v + (if (solo _ _ _ (t+1)).pos i = some v then 1 else 0) = _
    unfold trace snap at *
    rw [solo_next]
    generalize solo (graph B) s i t = z at ih ⊢
    cases e : z.pos i with
    | none => simpa [move,e] using ih
    | some u =>
      simp only [move,e,if_true,inc_step,phase z u,graph]
      change count (u :: z.archive) v + (if dest (B.spec i) u (count z.archive u) = some v then 1 else 0) = _
      rw [e] at ih
      have delta : count (u::z.archive) v = count z.archive v + if u = v then 1 else 0 := by
        by_cases eq : u = v <;> simp [count,eq]
      rw [delta]
      change _ = _ + (if dest (B.spec i) u (count z.archive u) = some v then
        (dev (B.spec i) u).load else 0)
      rw [B.unit]
      simp only [Option.some.injEq] at ih
      omega

theorem mono (a b : Nat) (le : a ≤ b) (v : Site w) :
    count (trace B s i a) v ≤ count (trace B s i b) v := by
  have eq := NoHolding.mono (graph B) s i v le
  rw [phase,phase] at eq
  exact eq

variable {k : Nat}

theorem projection_empty (b : Board w) (l : List (Site w))
    (h : (l.map (fun v => v.1+1)).sum ≤ k) : (region b k).project l = [] := by
  induction l with
  | nil => rfl
  | cons u us ih =>
    simp only [List.map_cons,List.sum_cons] at h
    have zero : (region b k).down u = none := by
      simp [region,lower,show ¬ k < u.1 from by omega]
    unfold Region.project
    rw [List.filterMap_cons,zero]
    exact ih (by omega)

theorem project_enabled (hk : horizon s i ≤ k) (t : Nat) (v : Site w) :
    Enabled (net (tail (B.spec i))) ((region (B.spec i) k).preload (trace B s i t))
      (count ((region (B.spec i) k).project (trace B s i t))) v ↔
       (snap B s i t).pos i = some ((region (B.spec i) k).up v) := by
  let R := region (B.spec i) k
  have e := balance B s i t (R.up v) (by change _ < k+1+v.1; omega)
  rw [R.split] at e
  have load : (net (tail (B.spec i))).load v = 1 := by
    rw [← R.load]
    exact B.unit i _
  unfold Enabled
  rw [load,Nat.mul_one,R.count_project]
  change count (trace B s i t) (R.up v) + 1 ≤ R.preload (trace B s i t) v +
    incoming _ (count (R.project (trace B s i t))) v ↔ (snap B s i t).pos i = some (R.up v)
  by_cases yes : (snap B s i t).pos i = some (R.up v)
  · rw [if_pos yes] at e
    exact iff_of_true (by omega) yes
  · rw [if_neg yes] at e
    exact iff_of_false (by omega) yes

theorem project_legal (hk : horizon s i ≤ k) (t : Nat) {a : Site w → Nat}
    (cap : ∀ u, (region (B.spec i) k).preload (trace B s i t) u ≤ a u) :
    Legal (net (tail (B.spec i))) a ((region (B.spec i) k).project (trace B s i t)) := by
  let R := region (B.spec i) k
  induction t with
  | zero =>
    have eq : R.project s.archive = [] := projection_empty _ _ (by unfold horizon at hk; omega)
    change Legal _ _ (R.project s.archive)
    rw [eq]; exact .nil
  | succ t ih =>
    have cap' (v) := Nat.le_trans (R.preload_mono (mono B s i t (t+1) (by omega)) v) (cap v)
    have prev := ih cap'
    change Legal _ _ (R.project (solo _ _ _ (t+1)).archive)
    rw [solo_next]
    cases e : (solo (graph B) s i t).pos i with
    | none => simp only [move,e]; exact prev
    | some u =>
      simp only [move,e]
      unfold Region.project
      rw [List.filterMap_cons]
      cases f : R.down u with
      | none => exact prev
      | some v =>
        refine .fire prev ?_
        have en := (project_enabled B s i hk t v).mpr (e.trans
          (congrArg some ((R.down_iff u v).mp f)))
        exact Nat.le_trans en (Nat.add_le_add_right (cap' v) _)

theorem obstruct {t z l : Nat} (hk : horizon s i ≤ k) (lt : k < l) (tz : t ≤ z)
    (used : ∃ v ∈ trace B s i t, k < v.1)
    (cmp : ∀ j, flux (B.spec i) (trace B s i t) k j ≤ flux (B.spec i) (trace B s i t) l j)
    (halt : Exit i (snap B s i z)) : False := by
  obtain ⟨d,rfl⟩ : ∃ d, l=k+1+d := ⟨l-(k+1),by omega⟩
  let R := region (B.spec i) k
  have quiet : Quiet (net (tail (B.spec i))) (R.preload (trace B s i z))
      (count (R.project (trace B s i z))) := by
    intro v en
    have p := (project_enabled B s i hk z v).mp en
    unfold Exit at halt
    rw [halt] at p; contradiction
  have law := project_legal B s i hk t (fun _ => Nat.le_refl _)
  refine nested (cone (B.spec i) d) law (used_tail _ k _ used) ?_
    (R.preload_mono (mono B s i t z tz)) ⟨_,quiet⟩
  rintro ⟨n,j⟩
  cases n with
  | zero => rw [preload_head,nested_head]; exact cmp j
  | succ n => simp [Region.preload,region,outside,fromSites]

def crossing (t : Nat) : Bool :=
  let W := trace B s i t
  (List.range (t+1)).any fun k =>
    (List.range (t+1)).any fun l =>
      decide (horizon s i ≤ k) && decide (k < l) && (W.any fun v => decide (k < v.1)) &&
        ((List.finRange w).all fun j => decide (flux (B.spec i) W k j ≤ flux (B.spec i) W l j))

theorem crossing_iff (t : Nat) :
    crossing B s i t = true ↔
    ∃ k, k ≤ t ∧ ∃ l, l ≤ t ∧
      ((horizon s i ≤ k ∧ k < l) ∧ ∃ v ∈ trace B s i t, k < v.1) ∧
      ∀ j, flux (B.spec i) (trace B s i t) k j ≤ flux (B.spec i) (trace B s i t) l j := by
  simp only [crossing, List.any_eq_true,List.mem_range,Nat.lt_succ_iff,
    Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true,lane_all,forall_const]

def finished (t : Nat) : Bool :=
  match (snap B s i t).pos i with
  | none => true
  | some v => dead (B.spec i) v || crossing B s i t

theorem dead_later (v : Site w) (bad : dead (B.spec i) v = true) (t : Nat)
    (pos : (snap B s i t).pos i = some v) (z : Nat) (le : t ≤ z) :
    ∃ u, (snap B s i z).pos i = some u ∧ dead (B.spec i) u = true := by
  induction le with
  | refl => exact ⟨v,pos,bad⟩
  | @step z _ ih =>
    obtain ⟨u,p,d⟩ := ih
    obtain ⟨P,hu,cl⟩ := dead_iff.mp d
    obtain ⟨y,eq,m⟩ := cl _ hu ((snap B s i z).count u)
    refine ⟨y,?_,dead_iff.mpr ⟨P,m,cl⟩⟩
    unfold snap at *
    rw [solo_next]
    simp only [move,p,if_true]
    exact eq

theorem valid (t : Nat) (done : finished B s i t = true)
    (n : Nat) (halt : Exit i (snap B s i n)) : Exit i (snap B s i t) := by
  unfold finished at done
  cases pos : (snap B s i t).pos i with
  | none => exact pos
  | some v =>
    rw [pos] at done
    have later : Exit i (snap B s i (n+t)) := by
      have q := stays (graph B) halt (List.replicate t i)
      unfold snap solo
      rw [rep_add,append]
      exact q
    rcases Bool.or_eq_true_iff.mp done with d|c
    · obtain ⟨u,p,_⟩ := dead_later B s i v d t pos (n+t) (by omega)
      unfold Exit at later
      rw [later] at p
      contradiction
    · obtain ⟨k,_,l,_,⟨⟨lo,lt⟩,used⟩,cmp⟩ := (crossing_iff B s i t).mp c
      exact (obstruct B s i lo lt (by omega) used cmp later).elim

theorem total : ∃ t, finished B s i t = true := by
  apply Classical.byContradiction
  intro no
  have freely (t : Nat) : ∃ v, (snap B s i t).pos i = some v ∧
      dead (B.spec i) v = false ∧ crossing B s i t = false := by
    have e : finished B s i t = false := Bool.eq_false_iff.mpr (fun h => no ⟨t,h⟩)
    unfold finished at e
    cases h : (snap B s i t).pos i with
    | none => simp [h] at e
    | some v => exact ⟨v,rfl,by simpa [h] using e⟩
  have long (t : Nat) : (trace B s i t).length = s.archive.length + t := by
    induction t with
    | zero => rfl
    | succ t ih =>
      obtain ⟨v,e,_,_⟩ := freely t
      unfold trace snap at *
      rw [solo_next]
      simp [move,e,ih,Nat.add_assoc]
  have fin (v : Site w) : ∃ m, ∀ t, count (trace B s i t) v ≤ m := by
    have last : ∃ k, ∀ t, k ≤ t → (snap B s i t).pos i ≠ some v := by
      apply Classical.byContradiction
      intro never
      have recur : Recurrent (graph B) s i v := by
        intro k
        apply Classical.byContradiction
        intro h
        exact never ⟨k,fun t le e => h ⟨t,le,e⟩⟩
      have d : dead (B.spec i) v = true :=
        dead_iff.mpr ⟨Recurrent (graph B) s i,recur,closed (graph B) s i⟩
      obtain ⟨t,_,atv⟩ := recur 0
      obtain ⟨u,p,bad,_⟩ := freely t
      have eq : u = v := Option.some.inj (p.symm.trans atv)
      subst u
      rw [bad] at d; contradiction
    obtain ⟨k,hk⟩ := last
    refine ⟨count (trace B s i k) v,?_⟩
    intro t
    by_cases early : t ≤ k
    · exact mono B s i _ _ early _
    have late : k ≤ t := by omega
    clear early
    induction late with
    | refl => exact Nat.le_refl _
    | @step u le ih =>
      obtain ⟨y,hy,_,_⟩ := freely u
      have ne : y ≠ v := fun e => hk u le (hy.trans (congrArg some e))
      unfold trace snap at *
      rw [solo_next]
      simpa [move,hy,count,ne] using ih
  let h := Escape.freeze (trace B s i) (mono B s i) fin
  let last := fun k => Classical.choose (h k)
  have frozen (k t : Nat) (ht : last k ≤ t) :
      ∀ v, v.1 ≤ k → count (trace B s i t) v = count (trace B s i (last k)) v :=
    Classical.choose_spec (h k) t ht
  let f := fun k => flux (B.spec i) (trace B s i (last k)) k
  let r := horizon s i
  obtain ⟨a,b,lt,cmp⟩ := Cuts.dickson (List.finRange w) (fun k => f (r+k))
  let t := max (r+b) (max (last (r+a)+1) (last (r+b)))
  have ks : last (r+a) < t := by unfold t; omega
  have ls : last (r+b) ≤ t := by unfold t; omega
  have ht : r+b ≤ t := Nat.le_max_left _ _
  have used := Escape.longer (frozen (r+a) t (Nat.le_of_lt ks)) (by rw [long,long]; omega)
  have yes : crossing B s i t = true := by
    refine (crossing_iff B s i t).mpr ⟨r+a,by omega,r+b,ht,
      ⟨⟨Nat.le_add_right _ _,by omega⟩,used⟩,?_⟩
    intro j
    rw [Escape.flux_eq _ (frozen (r+a) t (Nat.le_of_lt ks)),
      Escape.flux_eq _ (frozen (r+b) t ls)]
    exact cmp j (lane_all j)
  obtain ⟨_,_,_,e⟩ := freely t
  rw [yes] at e
  contradiction

/-- The stopping proof supplies termination only. At runtime the algorithm
    tests successive times from zero. -/
def stopTime := Strip.search (finished B s i) (total B s i) 0 (by omega)

def solveOne : Option Nat :=
  let n := (stopTime B s i).val
  if (snap B s i n).pos i = none then some n else none

def solver : Solver (graph B) where
  answer := solveOne B
  yes := by
    intro z j n e
    unfold solveOne at e
    dsimp only at e
    split at e
    · cases e; assumption
    · contradiction
  no := by
    intro z j e n h
    have ok := valid B z j _ (stopTime B z j).property n h
    unfold Exit at ok
    simp only [solveOne,ok,if_true] at e
    contradiction

/-- Decide complete absorption given the promise of fair schedule independence. -/
def solveAll (ids : List I) : Bool := serial (graph B) (solver B) s ids

theorem solveAll_iff (ids : List I) (cover : Covers ids) (p : Promise (graph B) All s) :
    solveAll B s ids = true ↔ Must (graph B) All s :=
  serial_iff (graph B) s (solver B) ids cover p

theorem solveDesignated_iff (ids : List I) (cover : Covers ids)
    (p : Promise (graph B) (Exit i) s) :
    (solveOne B s i).isSome = true ↔ Must (graph B) (Exit i) s := by
  change ((solver B).answer s i).isSome = true ↔ _
  constructor
  · intro yes
    obtain ⟨m,e⟩ := Option.isSome_iff_exists.mp yes
    exact p ⟨List.replicate m i,(solver B).yes s i m e⟩
  · intro yes
    obtain ⟨m,e⟩ := solo_necessary (graph B) s i ids cover yes
    cases eq : (solver B).answer s i with
    | some => rfl
    | none => exact ((solver B).no s i eq m e).elim

#print axioms total
#print axioms solveAll_iff
#print axioms solveDesignated_iff
end NoHoldingStrip
