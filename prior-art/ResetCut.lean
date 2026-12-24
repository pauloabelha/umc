import LabelCutForward
import ResetTable

/-!
# Directed label cuts with a constant completed crossing function

A label can be an ordinary input or have a separate control input. Only
ordinary inputs receive feedback. The mask is unrestricted on both kinds.

For each ordered pair of distinct labels the table contains a copy of the
graph compressed along those two labels. Each vertex scans a fixed cycle
of candidate (label, head) pairs, even when some are absent. An absent
candidate has no take row. This padding avoids any assumption about how
the graph's outgoing edges are ordered.
-/
namespace PriorArt.ResetCut
open ResetTable LabelCutForward

structure Graph (V C : Type) where
  edge : V → C → V → Prop
  source : V
  target : V
  distinct : source ≠ target
  vertices : List V
  colours : List C
  vertices_all : ∀ u, u ∈ vertices
  colours_all : ∀ p, p ∈ colours
  vertices_unique : vertices.Nodup
  colours_unique : colours.Nodup

variable {V C : Type} (g : Graph V C)

abbrev Input (C : Type) := C ⊕ C

def restrict (W : Input C → Bool) (p : C) := W (.inl p)

def live (M : C → Bool) (u v : V) : Prop :=
  ∃ r, g.edge u r v ∧ M r = false

def Cut (M : C → Bool) : Prop := ¬ Reach (live g M) g.source g.target

/-- The two chosen colours become free, keeping every other colour. -/
def painted (p q : C) (u : V) (tag : Option C) (v : V) : Prop :=
  match tag with
  | none => g.edge u p v ∨ g.edge u q v
  | some r => r ≠ p ∧ r ≠ q ∧ g.edge u r v

def connects (p q : C) : Prop := free (painted g p q) g.source g.target

theorem free_survives (M : C → Bool) {p q : C}
    (hp : M p = false) (hq : M q = false) (h : connects g p q) :
    Reach (live g M) g.source g.target := by
  refine reach_mono ?_ h
  intro u v he
  change g.edge u p v ∨ g.edge u q v at he
  exact he.elim (fun a => ⟨p,a,hp⟩) (fun b => ⟨q,b,hq⟩)

theorem allowed_survives (M : C → Bool) {p q : C}
    (hp : M p = false) (hq : M q = false) :
    ∀ u v, permitted (painted g p q) M u v → live g M u v := by
  rintro u v ⟨tag,h,op⟩
  cases tag with
  | none =>
    change g.edge u p v ∨ g.edge u q v at h
    exact h.elim (fun a => ⟨p,a,hp⟩) (fun b => ⟨q,b,hq⟩)
  | some r =>
    change r ≠ p ∧ r ≠ q ∧ g.edge u r v at h
    exact ⟨r,h.2.2,op⟩

theorem take_survives (M : C → Bool) {p q r : C} {u v : V}
    (hp : M p = false) (hq : M q = false) (hr : M r = false)
    (atU : Reach (live g M) g.source u)
    (e : compressed (painted g p q) u r v) :
    Reach (live g M) g.source v := by
  have edge : Reach (cutEdge (painted g p q) M) u v :=
    ⟨1,.cons ⟨r,e,hr⟩ (.nil _)⟩
  exact reach_append atU (reach_mono (allowed_survives g M hp hq)
    (compression_expands _ _ edge))

theorem surviving_compresses (M : C → Bool) {p q : C}
    (notFree : ¬ connects g p q)
    (path : Reach (live g M) g.source g.target) :
    Reach (cutEdge (painted g p q) M) g.source g.target := by
  classical
  apply (compression_iff (painted g p q) M notFree).mp
  refine reach_mono ?_ path
  rintro u v ⟨r,e,hr⟩
  by_cases a : r = p
  · subst r
    exact ⟨none,Or.inl e,trivial⟩
  by_cases b : r = q
  · subst r
    exact ⟨none,Or.inr e,trivial⟩
  exact ⟨some r,⟨a,b,e⟩,hr⟩

theorem compressed_other {p q r : C} {u v : V}
    (e : compressed (painted g p q) u r v) : r ≠ p ∧ r ≠ q := by
  obtain ⟨x,y,_,h,_⟩ := e
  change r ≠ p ∧ r ≠ q ∧ g.edge x r y at h
  exact ⟨h.1,h.2.1⟩

/-- The extra slot always names the free colour p, so no take is enabled
there. The resulting cycle is nonempty even if there are no colours. -/
def candidates := g.colours.flatMap (fun r => g.vertices.map (fun v => (r,v)))

abbrev Index := Fin ((candidates g).length + 1)

def slot (p : C) (u : V) (i : Index g) : C × V :=
  ((candidates g)[i.val]?).getD (p,u)

theorem has_slot (p r : C) (u v : V) : ∃ i, slot g p u i = (r,v) := by
  have mem : (r,v) ∈ candidates g :=
    List.mem_flatMap.mpr ⟨r,g.colours_all r,List.mem_map.mpr ⟨v,g.vertices_all v,rfl⟩⟩
  obtain ⟨k,hk,he⟩ := List.mem_iff_getElem.mp mem
  refine ⟨⟨k,Nat.lt_succ_of_lt hk⟩,?_⟩
  simp [slot,List.getElem?_eq_getElem hk,he]

def advanceIndex (i : Index g) : Index g :=
  if h : i.val + 1 < (candidates g).length + 1 then ⟨i.val + 1,h⟩ else 0

inductive State (G : Graph V C) where
  | root
  | dead
  | select (p : C)
  | ready (p q : C) (u : V) (i : Index G)
  | between (p q : C) (u : V) (i : Index G)

abbrev Result := Loc (Input C) × State g

def reset : Result g := (.inr (),.root)
def ret (p : C) (s : State g) : Result g := (.inl (.inl p),s)

/-- Ordinary inputs only permit same-input returns. Control inputs
only permit cross-input returns. The latter are immediately forbidden.
All other rows exit and reset, including the row after any feedback. -/
noncomputable def row (input : Input C) (s : State g) : Result g := by
  classical
  exact match s,input with
  | .root,.inl p => ret g p (.select p)
  | .root,.inr p => if connects g p p then ret g p .dead else reset g
  | .select p,.inl q =>
    if q ≠ p ∧ ¬ connects g p q then ret g q (.ready p q g.source 0) else reset g
  | .select p,.inr q =>
    if q ≠ p ∧ connects g p q then ret g q .dead else reset g
  | .ready p q u i,.inl r =>
    if r = q then reset g
    else if r = p then ret g r (.between p q u (advanceIndex g i))
    else
      let v := (slot g p u i).2
      if (slot g p u i).1 = r ∧ compressed (painted g p q) u r v ∧ v ≠ g.target then
        ret g r (.between p q v 0)
      else reset g
  | .ready p q u i,.inr r =>
    if slot g p u i = (r,g.target) ∧ compressed (painted g p q) u r g.target then
      ret g r .dead
    else reset g
  | .between p q u i,.inl r =>
    if r = q then ret g r (.ready p q u i) else reset g
  | _,_ => reset g

theorem row_resets (input : Input C) (s : State g) :
    complete (row g) input s = (.inr (),.root) := by
  classical
  unfold complete
  cases h : row g input s with
  | mk loc t =>
    cases s <;> cases input <;> simp only [row] at h
    all_goals repeat' split at h
    all_goals
      simp only [ret,reset,Prod.mk.injEq] at h
      obtain ⟨rfl,rfl⟩ := h
      first | rfl | simp_all [row,reset]

noncomputable def table : Table (Input C) where
  State := State g
  root := .root
  row := row g
  resets := row_resets g

/-- Reaching the copy for p,q certifies that both are unprotected.
At a cursor above u the graph can reach u using only open colours. -/
def Inv (W : Input C → Bool) : State g → Prop
  | .root | .dead => True
  | .select p => W (.inl p) = false
  | .ready p q u _ | .between p q u _ =>
    W (.inl p) = false ∧ W (.inl q) = false ∧ Reach (live g (restrict W)) g.source u

theorem invariant_stop (W : Input C → Bool) (cut : Cut g (restrict W))
    (s : State g) (i j : Input C) (t : State g)
    (hs : Inv g W s) (fb : row g i s = (.inl j,t)) (op : W j = false) :
    i = j ∧ Inv g W t := by
  classical
  cases s <;> cases i <;> simp only [row] at fb
  all_goals repeat' split at fb
  all_goals simp only [ret,reset,Prod.mk.injEq,Sum.inl.injEq,reduceCtorEq,false_and] at fb
  all_goals obtain ⟨rfl,rfl⟩ := fb
  · exact ⟨rfl,op⟩
  · rename_i p h
    exact False.elim (cut (free_survives g _ op op h))
  · exact ⟨rfl,hs,op,⟨0,.nil _⟩⟩
  · rename_i p q h
    exact False.elim (cut (free_survives g _ hs op h.2))
  · exact ⟨rfl,hs⟩
  · rename_i p q u i r _ _ h
    obtain ⟨hp,hq,hu⟩ := hs
    exact ⟨rfl,hp,hq,take_survives g _ hp hq op hu h.2.1⟩
  · rename_i p q u i r h
    obtain ⟨hp,hq,hu⟩ := hs
    exact False.elim (cut (take_survives g _ hp hq op hu h.2))
  · exact ⟨rfl,hs⟩

theorem cut_safe (W : Input C → Bool) (cut : Cut g (restrict W)) :
    Safe (table g) W State.root :=
  safe_of_invariant (table g) W (Inv g W) trivial (invariant_stop g W cut) _ trivial


theorem advance (W : Input C → Bool) {s t : State g} {p : C}
    (safe : Safe (table g) W s) (op : W (.inl p) = false)
    (fb : row g (.inl p) s = ret g p t) :
    Safe (table g) W t :=
  (safe_stop (table g) W safe fb op).2

theorem forbidden (W : Input C → Bool) {s : State g} {p : C}
    (safe : Safe (table g) W s) (op : W (.inl p) = false)
    (fb : row g (.inr p) s = ret g p .dead) : False := by
  have eq : (Sum.inr p : Input C) = .inl p :=
    (safe_stop (table g) W safe fb op).1
  cases eq

/-- Two stops, at p and then q, advance the cursor by one slot. -/
theorem skip (W : Input C → Bool) {p q : C} {u : V} {i : Index g}
    (hp : W (.inl p) = false) (hq : W (.inl q) = false) (ne : p ≠ q)
    (safe : Safe (table g) W (State.ready p q u i)) :
    Safe (table g) W (State.ready p q u (advanceIndex g i)) := by
  classical
  have b : Safe (table g) W (State.between p q u (advanceIndex g i)) :=
    advance g W safe hp (by simp [row,ne])
  exact advance g W b hq (by simp [row])

theorem every_slot (W : Input C → Bool) {p q : C} {u : V}
    (hp : W (.inl p) = false) (hq : W (.inl q) = false) (ne : p ≠ q)
    (safe : Safe (table g) W (State.ready p q u 0))
    (k : Nat) (hk : k < (candidates g).length + 1) :
    Safe (table g) W (State.ready p q u ⟨k,hk⟩) := by
  induction k with
  | zero => exact safe
  | succ k ih =>
    have less : k < (candidates g).length + 1 := by omega
    simpa [advanceIndex,hk] using skip g W hp hq ne (ih less)

/-- Following a compressed edge either fails on arrival at the target
or preserves safety at the next vertex. -/
theorem follow (W : Input C → Bool) {p q : C} {u v : V}
    (hp : W (.inl p) = false) (hq : W (.inl q) = false) (ne : p ≠ q)
    (safe : Safe (table g) W (State.ready p q u 0))
    (edge : cutEdge (painted g p q) (restrict W) u v) :
    v ≠ g.target ∧ Safe (table g) W (State.ready p q v 0) := by
  classical
  obtain ⟨r,e,hr⟩ := edge
  obtain ⟨i,hi⟩ := has_slot g p r u v
  have atEdge := every_slot g W hp hq ne safe i.val i.isLt
  by_cases vt : v = g.target
  · subst v
    exact False.elim (forbidden g W (p := r) atEdge hr (by simp [row,hi,e]))
  obtain ⟨rp,rq⟩ := compressed_other g e
  have b : Safe (table g) W (State.between p q v 0) :=
    advance g W (p := r) atEdge hr (by simp [row,rq,rp,hi,e,vt])
  exact ⟨vt,advance g W b hq (by simp [row])⟩

theorem no_walk (W : Input C → Bool) {p q : C}
    (hp : W (.inl p) = false) (hq : W (.inl q) = false) (ne : p ≠ q)
    {u v : V} {n : Nat}
    (path : Walk (cutEdge (painted g p q) (restrict W)) u n v)
    (nu : u ≠ g.target) (safe : Safe (table g) W (State.ready p q u 0)) :
    v ≠ g.target := by
  induction path with
  | nil => exact nu
  | cons e _ ih =>
    obtain ⟨nv,hs⟩ := follow g W hp hq ne safe e
    exact ih nv hs

theorem first_colour (M : C → Bool) (path : Reach (live g M) g.source g.target) :
    ∃ p, M p = false := by
  obtain ⟨n,h⟩ := path
  generalize hu : g.source = u at h
  generalize hv : g.target = v at h
  cases h with
  | nil => exact False.elim (g.distinct (hu.trans hv.symm))
  | cons he _ =>
    obtain ⟨p,_,hp⟩ := he
    exact ⟨p,hp⟩

theorem safe_cut (W : Input C → Bool) (safe : Safe (table g) W State.root) :
    Cut g (restrict W) := by
  classical
  intro path
  obtain ⟨p,hp⟩ := first_colour g _ path
  change W (.inl p) = false at hp
  by_cases more : ∃ q, q ≠ p ∧ W (.inl q) = false
  · obtain ⟨q,ne,hq⟩ := more
    have selected : Safe (table g) W (State.select p) :=
      advance g W safe hp (by simp [row])
    by_cases direct : connects g p q
    · exact forbidden g W selected hq (by simp [row,ne,direct])
    have init : Safe (table g) W (State.ready p q g.source 0) :=
      advance g W selected hq (by simp [row,ne,direct])
    obtain ⟨_,walk⟩ := surviving_compresses g _ direct path
    exact no_walk g W hp hq ne.symm walk g.distinct init rfl
  · have mono : connects g p p := by
      refine reach_mono ?_ path
      rintro u v ⟨r,er,hr⟩
      have eq : r = p := Classical.byContradiction (fun ne => more ⟨r,ne,hr⟩)
      subst r
      exact Or.inl er
    exact forbidden g W safe hp (by simp [row,mono])

theorem safe_iff_cut (W : Input C → Bool) :
    Safe (table g) W State.root ↔ Cut g (restrict W) :=
  ⟨safe_cut g W,cut_safe g W⟩

open OperationalQuotient IOLanguage BoundaryInsulation in
theorem quotient_iff_cut [DecidableEq C] (W : Input C → Bool) (a : Input C → State g) :
    (∀ h, wrappedQuotient (circuit (table g)) entry W a (constStore (table g) State.root) h ↔
      ∃ calls, Decorated h calls ∧
        accepts (DirectedWiring.hidden (circuit (table g)) entry)
          (constStore (table g) State.root) calls) ↔
    Cut g (restrict W) :=
  (safe_quotient_iff (table g) W a State.root).trans (safe_iff_cut g W)

theorem reset_every_call (i : Input C) (s : Unit → State g) :
    (DirectedWiring.hidden (circuit (table g)) entry).cross i s =
      some ((),constStore (table g) State.root) ∧
    ∃ n, 0 < n ∧ n ≤ 2 ∧
      Common.run (Network.advance (circuit (table g))) n (DirectedWiring.entryState entry i s) =
        some ⟨.exit (),constStore (table g) State.root⟩ :=
  ⟨hidden_constant _ _ _,network_reset_in_two _ _ _⟩


/-! ## Enumeration and costs -/

def inputs : List (Input C) :=
  g.colours.map Sum.inl ++ g.colours.map Sum.inr

theorem inputs_all (i : Input C) : i ∈ inputs g := by
  cases i <;> simp [inputs,g.colours_all]

theorem inputs_unique : (inputs g).Nodup := by
  apply List.nodup_append.mpr
  constructor
  · apply List.pairwise_map.mpr
    exact List.Pairwise.imp (fun h eq => h (Sum.inl.inj eq)) g.colours_unique
  constructor
  · apply List.pairwise_map.mpr
    exact List.Pairwise.imp (fun h eq => h (Sum.inr.inj eq)) g.colours_unique
  · intro a ha b hb eq
    obtain ⟨_,_,rfl⟩ := List.mem_map.mp ha
    obtain ⟨_,_,rfl⟩ := List.mem_map.mp hb
    cases eq

theorem inputs_length : (inputs g).length = g.colours.length + g.colours.length := by
  simp [inputs]

def states : List (State g) :=
  .root :: .dead :: ((g.colours.map State.select) ++
    g.colours.flatMap (fun p => g.colours.flatMap (fun q =>
      g.vertices.flatMap (fun u => (List.finRange ((candidates g).length + 1)).flatMap
        (fun i => [State.ready p q u i, State.between p q u i])))))

theorem states_all (s : State g) : s ∈ states g := by
  have allIdx : ∀ i : Index g, i ∈ List.finRange ((candidates g).length + 1) := by
    intro i
    cases i using Fin.cases with
    | zero => simp [List.finRange]
    | succ j => simp [List.finRange]
  cases s <;> simp only [states,List.mem_cons,List.mem_append,List.mem_map,List.mem_flatMap,
    List.not_mem_nil,allIdx,g.colours_all,g.vertices_all,true_and,or_false]
  · exact Or.inl trivial
  · exact Or.inr (Or.inl trivial)
  · exact Or.inr (Or.inr (Or.inl ⟨_,rfl⟩))
  · exact Or.inr (Or.inr (Or.inr ⟨_,_,_,_,Or.inl rfl⟩))
  · exact Or.inr (Or.inr (Or.inr ⟨_,_,_,_,Or.inr rfl⟩))

theorem unique_fin_range (n : Nat) : (List.finRange n).Nodup := by
  induction n with
  | zero => simp
  | succ n ih =>
    rw [List.finRange_succ,List.nodup_cons]
    constructor
    · simp [Fin.succ_ne_zero]
    · apply List.pairwise_map.mpr
      exact List.Pairwise.imp (fun h eq => h (Fin.succ_inj.mp eq)) ih

theorem unique_blocks {A B : Type} {xs : List A} {f : A → List B}
    (unique : xs.Nodup) (each : ∀ a, (f a).Nodup)
    (sep : ∀ a b x, x ∈ f a → x ∈ f b → a = b) :
    (xs.flatMap f).Nodup := by
  apply List.pairwise_flatMap.mpr
  refine ⟨fun a _ => each a,?_⟩
  apply List.Pairwise.imp _ unique
  intro a b h x hx y hy eq
  subst y
  exact h (sep _ _ x hx hy)

theorem states_unique : (states g).Nodup := by
  unfold states
  rw [List.nodup_cons,List.nodup_cons,List.nodup_append]
  refine ⟨by simp,by simp,?_,?_,?_⟩
  · apply List.pairwise_map.mpr
    exact List.Pairwise.imp (fun h eq => h (State.select.inj eq)) g.colours_unique
  · apply unique_blocks g.colours_unique
    · intro p
      apply unique_blocks g.colours_unique
      · intro q
        apply unique_blocks g.vertices_unique
        · intro u
          apply unique_blocks (unique_fin_range _)
          · intro i
            simp
          · intro i j x hx hy
            simp only [List.mem_cons,List.not_mem_nil,or_false] at hx hy
            grind
        · intro a b x hx hy
          simp only [List.mem_flatMap,List.mem_cons,List.not_mem_nil,or_false] at hx hy
          grind
      · intro a b x hx hy
        simp only [List.mem_flatMap,List.mem_cons,List.not_mem_nil,or_false] at hx hy
        grind
    · intro a b x hx hy
      simp only [List.mem_flatMap,List.mem_cons,List.not_mem_nil,or_false] at hx hy
      grind
  · intro x hx y hy eq
    obtain ⟨p,_,rfl⟩ := List.mem_map.mp hx
    subst y
    simp at hy

theorem uniform_flat_length {A B : Type} (xs : List A) (f : A → List B)
    (k : Nat) (h : ∀ x, (f x).length = k) :
    (xs.flatMap f).length = xs.length * k := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    rw [List.flatMap_cons,List.length_append,h,ih,List.length_cons,Nat.succ_mul,Nat.add_comm]

theorem candidates_length :
    (candidates g).length = g.colours.length * g.vertices.length :=
  uniform_flat_length _ _ _ (by intro r; simp)

theorem states_length :
    (states g).length = g.colours.length +
      g.colours.length * (g.colours.length * (g.vertices.length *
        ((g.colours.length * g.vertices.length + 1) * 2))) + 2 := by
  simp only [states,List.length_cons,List.length_append,List.length_map]
  rw [Nat.add_assoc]
  apply congrArg (fun x => g.colours.length + x + 2)
  apply uniform_flat_length
  intro p
  apply uniform_flat_length
  intro q
  apply uniform_flat_length
  intro u
  rw [uniform_flat_length _ _ 2 (by intro; rfl),List.length_finRange,candidates_length]

def graphCost (M : C → Bool) := (g.colours.filter M).length
def tableCost (W : Input C → Bool) := ((inputs g).filter W).length

def extend (M : C → Bool) : Input C → Bool
  | .inl p => M p
  | .inr _ => false

theorem restrict_extend (M : C → Bool) : restrict (extend M) = M := rfl

theorem projection_cost (W : Input C → Bool) :
    graphCost g (restrict W) ≤ tableCost g W := by
  simp only [graphCost,tableCost,inputs,List.filter_append,List.length_append,
    List.filter_map,List.length_map]
  exact Nat.le_add_right _ _

theorem extension_cost (M : C → Bool) : tableCost g (extend M) = graphCost g M := by
  have eq1 : extend M ∘ Sum.inl = M := rfl
  have eq2 : extend M ∘ Sum.inr = (fun _ => false) := rfl
  simp [graphCost,tableCost,inputs,List.filter_map,eq1,eq2]

open OperationalQuotient IOLanguage BoundaryInsulation in
def QuotientSafe [DecidableEq C] (W : Input C → Bool) (a : Input C → State g) : Prop :=
  ∀ h, wrappedQuotient (circuit (table g)) entry W a (constStore (table g) State.root) h ↔
      ∃ calls, Decorated h calls ∧
        accepts (DirectedWiring.hidden (circuit (table g)) entry)
          (constStore (table g) State.root) calls

/-- The same budgets are feasible, even when all auxiliary inputs count. -/
theorem quotient_budget_iff [DecidableEq C] (a : Input C → State g) (k : Nat) :
    (∃ W, QuotientSafe g W a ∧ tableCost g W ≤ k) ↔
    (∃ M, Cut g M ∧ graphCost g M ≤ k) := by
  constructor
  · rintro ⟨W,h,le⟩
    exact ⟨restrict W,(quotient_iff_cut g W a).mp h,Nat.le_trans (projection_cost g W) le⟩
  · rintro ⟨M,h,le⟩
    exact ⟨extend M,(quotient_iff_cut g (extend M) a).mpr h,
      by rw [extension_cost]; exact le⟩

#print axioms safe_iff_cut
#print axioms quotient_iff_cut
#print axioms reset_every_call
#print axioms quotient_budget_iff
#print axioms states_all
#print axioms states_unique
#print axioms states_length
end PriorArt.ResetCut
