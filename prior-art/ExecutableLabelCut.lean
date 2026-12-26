import LabelCutQuotient

/-! A terminating finite decision procedure for an explicit transition table.
No semantic reachability oracle is used by the executable functions. -/
namespace PriorArt.ExecutableLabelCut
open SelectiveResidual LabelCutForward

variable {V S A J : Type}

/-- Backward dynamic programming. Each round examines the previous
    frontier, rather than recursively exploring each path. -/
def backward [DecidableEq V] (vertices : List V) (adj : V → V → Bool)
    (target : V) : Nat → List V
  | 0 => [target]
  | n+1 =>
    let prev := backward vertices adj target n
    vertices.filter (fun u => prev.contains u || prev.any (adj u))

theorem backward_iff [DecidableEq V] (vertices : List V) (all : ∀ u, u ∈ vertices)
    (adj : V → V → Bool) (target : V) (n : Nat) (u : V) :
    u ∈ backward vertices adj target n ↔
      ∃ k, k ≤ n ∧ Walk (fun x y => adj x y = true) u k target := by
  induction n generalizing u with
  | zero =>
    constructor
    · intro h
      have eq : u = target := by simpa [backward] using h
      subst u
      exact ⟨0,Nat.le_refl _,.nil _⟩
    · rintro ⟨k,bound,path⟩
      have eq : k = 0 := by omega
      subst k
      cases path
      simp [backward]
  | succ n ih =>
    simp only [backward,List.mem_filter,all, true_and, Bool.or_eq_true,
      List.contains_iff_mem,List.any_eq_true]
    constructor
    · rintro (h | ⟨v,hv,e⟩)
      · obtain ⟨k,bound,path⟩ := (ih u).mp h
        exact ⟨k,by omega,path⟩
      · obtain ⟨k,bound,path⟩ := (ih v).mp hv
        exact ⟨k+1,by omega,.cons e path⟩
    · rintro ⟨k,bound,path⟩
      cases path with
      | nil => exact Or.inl ((ih _).mpr ⟨0,by omega,.nil _⟩)
      | @cons u v w k head tail =>
        exact Or.inr ⟨v,(ih v).mpr ⟨_,Nat.le_of_succ_le_succ bound,tail⟩,head⟩

/-- Explicit table: strict transitions use a partial function; each
    interruption entry has a Boolean relation. -/
structure Table (S A J : Type) where
  strictNext : S → A → Option S
  interruption : J → S → A → S → Bool

def Table.strict (t : Table S A J) (s : S) (a : A) (u : S) : Prop :=
  t.strictNext s a = some u

def Table.extra (t : Table S A J) (j : J) (s : S) (a : A) (u : S) : Prop :=
  t.interruption j s a u = true

theorem Table.functional (t : Table S A J) : Functional t.strict :=
  fun _ _ _ _ h g => Option.some.inj (h.symm.trans g)

/-- Build precisely the permitted product adjacency, using explicit
    enumeration of letters, stores and interruption labels. -/
def adjacency [DecidableEq S] (t : Table S A J) (states : List S)
    (letters : List A) (entries : List J) (protect : J → Bool) :
    Node S → Node S → Bool
  | none, _ => false
  | some (s,r), v =>
    letters.any fun a => states.any fun u =>
      ((t.strictNext s a == some u) ||
        entries.any (fun j => !protect j && t.interruption j s a u)) &&
      ((t.strictNext r a).map (fun r' => (u,r')) == v)

theorem adjacency_iff [DecidableEq S] (t : Table S A J)
    (states : List S) (letters : List A) (entries : List J)
    (hs : ∀ s, s ∈ states) (ha : ∀ a, a ∈ letters) (hj : ∀ j, j ∈ entries)
    (protect : J → Bool) (u v : Node S) :
    adjacency t states letters entries protect u v = true ↔
      permitted (edge t.strict t.extra) protect u v := by
  cases u with
  | none => simp [adjacency,permitted,edge]
  | some p =>
    rcases p with ⟨s,r⟩
    have nextEq (a : A) : next t.strict r a = t.strictNext r a := by
      cases h : t.strictNext r a with
      | none =>
        apply (next_none_iff t.strict r a).mpr
        intro u hu
        simp [Table.strict,h] at hu
      | some u => exact (next_iff t.functional r a u).mpr h
    simp only [adjacency,List.any_eq_true,Bool.and_eq_true,Bool.or_eq_true,
      beq_iff_eq,hs,ha,hj,true_and]
    constructor
    · rintro ⟨a,z,h,d⟩
      have w : WithExtra t.strict t.extra protect s a z := by
        rcases h with h | ⟨j,p,q⟩
        · exact Or.inl h
        · exact Or.inr ⟨j,by simpa using p,q⟩
      obtain ⟨tag,loc,ok⟩ := (permitted_local_iff t.strict t.extra protect s a z).mpr w
      exact ⟨tag,⟨a,z,loc,by simpa [destination,nextEq] using d⟩,ok⟩
    · rintro ⟨tag,⟨a,z,loc,d⟩,ok⟩
      refine ⟨a,z,?_,by simpa [destination,nextEq] using d⟩
      rcases (permitted_local_iff t.strict t.extra protect s a z).mp ⟨tag,loc,ok⟩ with h | ⟨j,p,q⟩
      · exact Or.inl h
      · exact Or.inr ⟨j,by simpa using p,q⟩

def vertices (states : List S) : List (Node S) := none :: pairList states

theorem vertices_all (states : List S) (hs : ∀ s, s ∈ states)
    (v : Node S) : v ∈ vertices states := by
  cases v with
  | none => simp [vertices]
  | some p =>
    rcases p with ⟨s,r⟩
    exact List.mem_cons_of_mem _ (List.mem_flatMap.mpr
      ⟨s,hs s,List.mem_map.mpr ⟨r,hs r,rfl⟩⟩)

/-- True means no reachable rejecting sink. Bound is N² rounds, not
    enumeration of all words up to length N². -/
def safe [DecidableEq S] (t : Table S A J) (states : List S)
    (letters : List A) (entries : List J) (protect : J → Bool) (s : S) : Bool :=
  !(backward (vertices states) (adjacency t states letters entries protect)
      none (states.length * states.length)).contains (start s)

theorem safe_correct [DecidableEq S] (t : Table S A J)
    (states : List S) (letters : List A) (entries : List J)
    (hs : ∀ s, s ∈ states) (ha : ∀ a, a ∈ letters) (hj : ∀ j, j ∈ entries)
    (protect : J → Bool) (s : S) :
    safe t states letters entries protect s = true ↔
      ∀ h, Legal (WithExtra t.strict t.extra protect) s h ↔ Legal t.strict s h := by
  rw [safe_iff_disconnect t.functional protect s]
  simp only [safe, Bool.not_eq_true', Bool.eq_false_iff]
  change (¬ _ = true) ↔ _
  rw [List.contains_iff_mem]
  rw [backward_iff _ (vertices_all states hs)]
  apply not_congr
  constructor
  · rintro ⟨k,_,p⟩
    exact ⟨k,walk_mono (fun u v => (adjacency_iff t states letters entries hs ha hj protect u v).mp) p⟩
  · intro p
    have cover (u v : Node S) : permitted (edge t.strict t.extra) protect u v → u ∈ pairList states := by
      intro h
      cases u with
      | none =>
        obtain ⟨tag,he,_⟩ := h
        exact he.elim
      | some p =>
        rcases p with ⟨u,v⟩
        exact List.mem_flatMap.mpr ⟨u,hs u,List.mem_map.mpr ⟨v,hs v,rfl⟩⟩
    obtain ⟨k,bound,short⟩ := bounded_reach _ (pairList states) cover p
    exact ⟨k,by simpa [pairList_length] using bound,
      walk_mono (fun u v => (adjacency_iff t states letters entries hs ha hj protect u v).mpr) short⟩

#print axioms safe_correct
section Compilation
open Common Network SelectiveOperational OperationalQuotient BoundaryInsulation IOLanguage

theorem run_walk (step : V → Option V) (n : Nat) (s t : V) :
    run step n s = some t ↔ Walk (fun a b => step a = some b) s n t := by
  induction n generalizing s with
  | zero =>
    constructor
    · intro h
      have eq : s = t := Option.some.inj h
      subst t
      exact .nil _
    · intro h; cases h; rfl
  | succ n ih =>
    constructor
    · intro h
      cases e : step s with
      | none => simp [run,e] at h
      | some u =>
        exact .cons e ((ih u).mp (by simpa [run,e] using h))
    · intro h
      cases h with
      | cons e tail => simp [run,e,(ih _).mpr tail]

/-- Require a positive first move, even when start equals target. -/
def positive [DecidableEq V] (step : V → Option V) (vs : List V)
    (s t : V) : Bool :=
  match step s with
  | none => false
  | some u => (backward vs (fun a b => step a == some b) t vs.length).contains u

theorem positive_iff [DecidableEq V] (step : V → Option V) (vs : List V)
    (all : ∀ v, v ∈ vs) (s t : V) :
    positive step vs s t = true ↔ ∃ n, 0 < n ∧ run step n s = some t := by
  cases e : step s with
  | none =>
    simp only [positive,e,Bool.false_eq_true,false_iff]
    rintro ⟨n,h,p⟩
    cases n with
    | zero => omega
    | succ n => simp [run,e] at p
  | some u =>
    simp only [positive,e,List.contains_iff_mem,backward_iff vs all]
    constructor
    · rintro ⟨k,_,walk⟩
      have p := walk_mono (fun a b h => (beq_iff_eq.mp h)) walk
      exact ⟨k+1,by omega, by simp [run,e,(run_walk step k u t).mpr p]⟩
    · rintro ⟨n,hn,p⟩
      cases n with
      | zero => omega
      | succ n =>
        have path := (run_walk step n u t).mp (by simpa [run,e] using p)
        obtain ⟨k,bound,w⟩ := bounded_reach (fun a b => step a = some b)
          vs (fun a _ _ => all a) ⟨n,path⟩
        exact ⟨k,bound,walk_mono (fun a b h => beq_iff_eq.mpr h) w⟩

variable {Site I O E J S : Type} [DecidableEq Site] [DecidableEq J]
  [DecidableEq (Site → S)] [DecidableEq (Config Site I E S)] [DecidableEq (J ⊕ E)]

def movedBool (c : Circuit Site I O E S) (entry : J → Site × I)
    (vs : List (Config Site I E S)) (s : Site → S)
    (a : (J ⊕ E) × (J ⊕ E)) (t : Site → S) : Bool :=
  positive (advance c) vs ⟨publicPos entry a.1,s⟩ ⟨publicPos entry a.2,t⟩

omit [DecidableEq J] [DecidableEq (Site → S)] [DecidableEq (J ⊕ E)] in
theorem movedBool_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (vs : List (Config Site I E S)) (all : ∀ q, q ∈ vs)
    (s : Site → S) (a : (J ⊕ E) × (J ⊕ E)) (t : Site → S) :
    movedBool c entry vs s a t = true ↔ moved c entry s a t :=
  positive_iff _ vs all _ _

def strictBool (c : Circuit Site I O E S) (entry : J → Site × I)
    (vs : List (Config Site I E S)) (s : Site → S)
    (a : (J ⊕ E) × (J ⊕ E)) (t : Site → S) : Bool :=
  (a.1 == a.2 && s == t) ||
    match a.2 with
    | .inr _ => movedBool c entry vs s a t
    | .inl _ => false

omit [DecidableEq J] in
theorem strictBool_iff (c : Circuit Site I O E S) (entry : J → Site × I)
    (vs : List (Config Site I E S)) (all : ∀ q, q ∈ vs)
    (s : Site → S) (a : (J ⊕ E) × (J ⊕ E)) (t : Site → S) :
    strictBool c entry vs s a t = true ↔ SelectiveOperational.strict c entry s a t := by
  rcases a with ⟨a,b⟩
  cases b <;> simp [strictBool,SelectiveOperational.strict,idle,movedBool_iff c entry vs all]

def compile (c : Circuit Site I O E S) (entry : J → Site × I)
    (vs : List (Config Site I E S)) (stores : List (Site → S)) :
    Table (Site → S) ((J ⊕ E) × (J ⊕ E)) J :=
  ⟨fun s a => stores.find? (strictBool c entry vs s a),
    fun j s a t => (a.2 == .inl j) && movedBool c entry vs s a t⟩

omit [DecidableEq J] in
theorem compile_strict (c : Circuit Site I O E S) (entry : J → Site × I)
    (vs : List (Config Site I E S)) (all : ∀ q, q ∈ vs)
    (stores : List (Site → S)) (hs : ∀ s, s ∈ stores) :
    (compile c entry vs stores).strict = SelectiveOperational.strict c entry := by
  funext s a t
  apply propext
  change stores.find? (strictBool c entry vs s a) = some t ↔ _
  constructor
  · intro h
    exact (strictBool_iff c entry vs all s a t).mp (List.find?_some h)
  · intro h
    cases e : stores.find? (strictBool c entry vs s a) with
    | none => exact False.elim ((List.find?_eq_none.mp e t (hs t))
        ((strictBool_iff c entry vs all s a t).mpr h))
    | some u =>
      have good := (strictBool_iff c entry vs all s a u).mp (List.find?_some e)
      exact congrArg some (LabelCutQuotient.strict_functional c entry s a u t good h)

omit [DecidableEq J] in
theorem compile_extra (c : Circuit Site I O E S) (entry : J → Site × I)
    (vs : List (Config Site I E S)) (all : ∀ q, q ∈ vs)
    (stores : List (Site → S)) :
    (compile c entry vs stores).extra = SelectiveOperational.extra c entry := by
  funext j s a t
  apply propext
  simp [compile,Table.extra,SelectiveOperational.extra,movedBool_iff c entry vs all]

/-- End-to-end decision from the finite primitive circuit, not a
    user-asserted transition table. The only enumeration premises are
    that the supplied finite covers really contain all values. -/
theorem quotient_correct (c : Circuit Site I O E S) (entry : J → Site × I)
    (inject : Function.Injective entry)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (vs : List (Config Site I E S)) (all : ∀ q, q ∈ vs)
    (stores : List (Site → S)) (hs : ∀ s, s ∈ stores)
    (letters : List ((J ⊕ E) × (J ⊕ E))) (ha : ∀ a, a ∈ letters)
    (entries : List J) (hj : ∀ j, j ∈ entries)
    (protect : J → Bool) (r : J → S) (s : Site → S) :
    safe (compile c entry vs stores) stores letters entries protect s = true ↔
      ∀ h, wrappedQuotient c entry protect r s h ↔
        ∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden c entry) s calls := by
  rw [safe_correct _ stores letters entries hs ha hj]
  rw [compile_strict c entry vs all stores hs,compile_extra c entry vs all stores]
  rw [LabelCutQuotient.quotient_iff_label_cut c entry inject outlet protect r s]
  exact safe_iff_label_cut (LabelCutQuotient.strict_functional c entry) protect s

#print axioms quotient_correct
end Compilation
end PriorArt.ExecutableLabelCut

namespace PriorArt.ExecutableLabelCut.Regression
open Network ChungSeparation ChungTerminatingSeparation

local instance : DecidableEq (Unit → Bool) := fun s t =>
  if h : s () = t () then isTrue (by funext u; cases u; exact h)
  else isFalse fun e => h (congrFun e ())

local instance : DecidableEq (Position Unit Bool Bool) := fun a b => by
  cases a <;> cases b
  · rename_i u i v j
    exact if h : i = j then isTrue (by cases u; cases v; cases h; rfl)
      else isFalse fun e => h (Position.inlet.inj e).2
  · exact isFalse (by intro e; cases e)
  · exact isFalse (by intro e; cases e)
  · rename_i i j
    exact if h : i = j then isTrue (congrArg Position.exit h)
      else isFalse fun e => h (Position.exit.inj e)

local instance : DecidableEq (Config Unit Bool Bool Bool) := fun a b =>
  if h : a.position = b.position then
    if k : a.retained = b.retained then isTrue (by cases a; cases b; cases h; cases k; rfl)
    else isFalse fun e => k (congrArg Config.retained e)
  else isFalse fun e => h (congrArg Config.position e)

def bits : List Bool := [false,true]
def stores : List (Unit → Bool) := bits.map fun b _ => b
def ports : List (Bool ⊕ Bool) := [.inl false,.inl true,.inr false,.inr true]
def letters : List ((Bool ⊕ Bool) × (Bool ⊕ Bool)) :=
  ports.flatMap fun a => ports.map fun b => (a,b)
def configs : List (Config Unit Bool Bool Bool) :=
  ports.flatMap fun p => stores.map fun s => ⟨dest p,s⟩

theorem stores_all (s : Unit → Bool) : s ∈ stores := by
  apply List.mem_map.mpr
  refine ⟨s (),?_,?_⟩
  · cases s () <;> simp [bits]
  · funext u; cases u; rfl
theorem ports_all (p : Bool ⊕ Bool) : p ∈ ports := by
  cases p <;> rename_i b <;> cases b <;> simp [ports]
theorem letters_all (a : (Bool ⊕ Bool) × (Bool ⊕ Bool)) : a ∈ letters := by
  rcases a with ⟨x,y⟩
  exact List.mem_flatMap.mpr ⟨x,ports_all x,List.mem_map.mpr ⟨y,ports_all y,rfl⟩⟩
theorem configs_all (q : Config Unit Bool Bool Bool) : q ∈ configs := by
  rcases q with ⟨p,s⟩
  cases p with
  | inlet u b =>
    cases u
    exact List.mem_flatMap.mpr ⟨.inl b,ports_all _,List.mem_map.mpr ⟨s,stores_all s,rfl⟩⟩
  | exit b =>
    exact List.mem_flatMap.mpr ⟨.inr b,ports_all _,List.mem_map.mpr ⟨s,stores_all s,rfl⟩⟩

def test (c : Local) (p : Bool → Bool) : Bool :=
  safe (compile (circuit c) entry configs stores) stores letters bits p reset

-- Deliberately check the original A/B example, its repaired interface,
-- and the insufficient protection of the wrong entrance.
#eval [test aDone (fun _ => false),test bDone (fun _ => false),
  test aDone (fun b => !b),test aDone id]

set_option maxHeartbeats 2000000 in
theorem original_repair_regression :
    test aDone (fun _ => false) = false ∧
    test bDone (fun _ => false) = true ∧
    test aDone (fun b => !b) = true ∧
    test aDone id = false := by
  decide

open OperationalQuotient BoundaryInsulation IOLanguage

theorem entry_inj : Function.Injective entry := by
  intro a b h
  exact congrArg Prod.snd h

theorem exit_cover (c : Local) (o : Bool) : ∃ i p, (circuit c).wire i p = .exit o :=
  ⟨(),some o,rfl⟩

theorem test_contract (c : Local) (p : Bool → Bool) :
    test c p = true ↔ ∀ h,
      wrappedQuotient (circuit c) entry p (fun _ => false) reset h ↔
      ∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden (circuit c) entry) reset calls :=
  quotient_correct (circuit c) entry entry_inj (exit_cover c) configs configs_all
    stores stores_all letters letters_all bits (by intro j; cases j <;> simp [bits])
    p (fun _ => false) reset

theorem repaired_ordinary_language :
    ∀ h, wrappedQuotient (circuit aDone) entry (fun b => !b) (fun _ => false) reset h ↔
      ∃ calls, Decorated h calls ∧ accepts (DirectedWiring.hidden (circuit aDone) entry) reset calls :=
  (test_contract aDone (fun b => !b)).mp original_repair_regression.2.2.1

#print axioms repaired_ordinary_language
end PriorArt.ExecutableLabelCut.Regression
