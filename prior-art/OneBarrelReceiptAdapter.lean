import TypedElaboration
import OneBarrelNetwork

/-! The finite certificate circuit is lowered to the existing native
one-barrel network, one native cell (one leaf bank) per certificate site.
The return stages are never reconstructed from logical bits. The model is
conditional on the existing abstract barrel/component laws, not stock physics. -/
namespace PriorArt.OneBarrelReceiptAdapter
open Certificate HierarchicalReceipt
open FixedNeighbor
abbrev Native := MarbleRelay.OneBarrel.State Nat (Option Nat)
abbrev Schedule := MarbleRelay.OneBarrel.Delay Nat MarbleRelay.Order

def position : Position → Pos Nat (Option Nat)
  | .inlet i p => .inlet i p
  | .exit p => .terminal (some p)

/-- Invalid addresses are mapped to a distinguished fault terminal.
Every accepted primitive receipt supplies an actual successful lookup. -/
def wire (c : Circuit) : Wire Nat (Option Nat) :=
  fun i j o => if j = 0 then
    match c.sites[i]?.bind (fun s => s.wires[o]?) with
    | none => .terminal none
    | some p => position p
  else .terminal none

def Shared (c : Circuit) : Prop :=
  ∀ (i : Nat) (s : Site), c.sites[i]? = some s → s.component = ScopedHierarchy.sl

def sharedCheck (c : Circuit) : Bool :=
  c.sites.all (fun q => decide (q.component = ScopedHierarchy.sl))

theorem sharedCheck_sound {c : Circuit} (h : sharedCheck c = true) : Shared c := by
  intro i s hi
  have mem := List.mem_of_getElem? hi
  exact of_decide_eq_true ((List.all_eq_true.mp h) s mem)

def Matches (s : Config) (x : Native) : Prop :=
  x.pos = position s.pos ∧ ∀ i old, s.state[i]? = some old →
    old < 2 ∧ x.bits i = Tree.leaf (old == 1)

private theorem row_shape {p old : Nat} {r : Row}
    (h : ScopedHierarchy.sl.rows.find? (fun q => q.inlet == p && q.old == old) = some r) :
    p < 2 ∧ old < 2 ∧ r.outlet = MarbleRelay.answer (p == 1) (old == 1) ∧
      r.new = (if old == 1 then 0 else 1) := by
  have hit := List.find?_some h
  have m := List.mem_of_find?_eq_some h
  simp [ScopedHierarchy.sl] at m
  rcases m with rfl | rfl | rfl | rfl <;>
    simp at hit <;>
    obtain ⟨hp,ho⟩ := hit <;> subst p <;> subst old <;> decide

private theorem unpack {c : Circuit} {s t : Config} {e : Event}
    (h : eventStep c s = some (e,t)) :
    ∃ site r, s.pos = .inlet e.site e.inlet ∧
      c.sites[e.site]? = some site ∧ s.state[e.site]? = some e.old ∧
      site.component.rows.find? (fun q => q.inlet == e.inlet && q.old == e.old) = some r ∧
      site.wires[r.outlet]? = some e.next ∧
      r.outlet = e.outlet ∧ r.new = e.new ∧
      t = ⟨e.next,s.state.set e.site e.new⟩ := by
  rcases s with ⟨p, bits⟩
  cases p with
  | exit p => simp [eventStep] at h
  | inlet i p =>
    simp only [eventStep] at h
    cases hs : c.sites[i]? with
    | none => simp [hs] at h
    | some site =>
      cases hb : bits[i]? with
      | none => simp [hs,hb] at h
      | some b =>
        cases hr : site.component.rows.find? (fun q => q.inlet == p && q.old == b) with
        | none => simp [hs,hb,hr] at h
        | some r =>
          cases hw : site.wires[r.outlet]? with
          | none => simp [hs,hb,hr,hw] at h
          | some z =>
            simp [hs,hb,hr,hw] at h
            obtain ⟨rfl,rfl⟩ := h
            exact ⟨site,r,rfl,hs,hb,hr,hw,rfl,rfl,rfl⟩

abbrev debt := MarbleRelay.OneBarrel.debt
abbrev cost := MarbleRelay.OneBarrel.cost
abbrev rest := MarbleRelay.OneBarrel.rest

/-- Idle return is not a reset: it is zero, one or two actual helper
contacts along the fixed return path. Extra elapsed ticks do no work. -/
def idleContacts (p : MarbleRelay.OneBarrel.ReturnStage) (elapsed : Nat) : Nat :=
  min elapsed (debt p)

theorem idle_balance (p : MarbleRelay.OneBarrel.ReturnStage) (elapsed : Nat) :
    idleContacts p elapsed + debt (rest p elapsed) = debt p := by
  cases p <;> cases elapsed with
  | zero => decide
  | succ n =>
    cases n with
    | zero => decide
    | succ n => simp [idleContacts,debt,rest,MarbleRelay.OneBarrel.debt,
      MarbleRelay.OneBarrel.rest,MarbleRelay.OneBarrel.idle] <;> omega

def stepContacts (e : Event) (x : Native) (d : Schedule) (n i : Nat) : Nat :=
  idleContacts (x.stages i 0) (d.elapsed i 0) + (if i = e.site then n else 0)

/-- Record the actual room execution, including its first-exit tick budget.
The local n excludes idle helper work before the call; stepContacts includes it. -/
def Meter (e : Event) (x : Native) (d : Schedule) (y : Native) (n : Nat) : Prop :=
  n ≤ 14 ∧
  (∀ j, MarbleRelay.OneBarrel.follow d.localOrder j
    (MarbleRelay.OneBarrel.start (e.inlet == 1) (e.old == 1)
      (rest (x.stages e.site 0) (d.elapsed e.site 0))) =
      if n ≤ j then some ⟨e.outlet, (e.new == 1), y.stages e.site 0⟩ else none) ∧
  (∀ i, stepContacts e x d n i + debt (y.stages i 0) =
    (if i = e.site then cost (e.inlet == 1) else 0) + debt (x.stages i 0))

/-- Each checked ideal event is executed by the *native* one-barrel pass,
with the real returned helper stage retained. For every local priority
stream and each inactive helper's permitted elapsed return count, the
position and retained bits agree after the actual first exit. -/
theorem event_refines_meter {c : Circuit} (shared : Shared c)
    {e : Event} {s t : Config} {x : Native}
    (checked : eventStep c s = some (e,t))
    (same : Matches s x) (d : Schedule) :
    ∃ y n, MarbleRelay.OneBarrel.pass MarbleRelay.OneBarrel.pair (wire c) x d = some y ∧ Matches t y ∧ Meter e x d y n := by
  obtain ⟨site,r,ps,cs,bs,row,w,ro,rn,ts⟩ := unpack checked
  have shape := row_shape (by rw [← shared _ _ cs]; exact row)
  obtain ⟨pin,ob,chan,nb⟩ := shape
  have xb := (same.2 _ _ bs).2
  have xp : x.pos = .inlet e.site e.inlet := by rw [same.1,ps]; rfl
  have div : e.inlet / 2 = 0 := by omega
  have mod : (e.inlet % 2 == 1) = (e.inlet == 1) := by congr 1; omega
  have nextwire : wire c e.site 0 (MarbleRelay.answer (e.inlet == 1) (e.old == 1)) = position e.next := by
    simp [wire, ← chan, cs,w]
  obtain ⟨n,p,within,balance,_log,run⟩ := MarbleRelay.OneBarrel.meetings (e.inlet == 1) (e.old == 1)
    (MarbleRelay.OneBarrel.rest (x.stages e.site 0) (d.elapsed e.site 0)) d.localOrder
  have hp := (run 14).trans (if_pos within)
  let y : Native :=
    ⟨position e.next,
      replace x.bits e.site (Tree.leaf (!(e.old == 1))),
      fun a j => if a = e.site ∧ j = 0 then p else MarbleRelay.OneBarrel.rest (x.stages a j) (d.elapsed a j)⟩
  refine ⟨y,n,?_,⟨?_,?_⟩,?_⟩
  · simp only [MarbleRelay.OneBarrel.pass,xp,div,mod,xb,Tree.read,MarbleRelay.OneBarrel.pair,hp,
      Option.map_some,Tree.put,nextwire,y]
  · rw [ts]
  · intro i old h
    rw [ts] at h
    dsimp only at h
    by_cases hi : i = e.site
    · subst i
      have hl := (List.getElem?_eq_some_iff.mp bs).choose
      rw [List.getElem?_set_self hl] at h
      have he : e.new = old := Option.some.inj h
      rw [← rn,nb] at he
      subst old
      simp [y,replace]
      cases eo : e.old with
      | zero => decide
      | succ n =>
        have : n = 0 := by omega
        subst n
        decide
    · rw [List.getElem?_set_ne (Ne.symm hi)] at h
      exact ⟨(same.2 _ _ h).1,by simp [y,replace,hi,(same.2 _ _ h).2]⟩


  · refine ⟨within,?_,?_⟩
    · intro j
      have hn : (e.new == 1) = !(e.old == 1) := by
        rw [← rn,nb]
        cases h : e.old == 1 <;> rfl
      rw [hn,← ro,chan]
      simpa [y] using run j
    · intro i
      have idle := idle_balance (x.stages i 0) (d.elapsed i 0)
      by_cases hi : i = e.site
      · subst i
        simp only [stepContacts,y,true_and,if_true,eq_self] at *
        change n + debt p = cost (e.inlet == 1) + debt (rest (x.stages e.site 0) (d.elapsed e.site 0)) at balance
        omega
      · simp [stepContacts,y,hi,idle]

theorem event_refines {c : Circuit} (shared : Shared c)
    {e : Event} {s t : Config} {x : Native}
    (checked : eventStep c s = some (e,t))
    (same : Matches s x) (d : Schedule) :
    ∃ y, MarbleRelay.OneBarrel.pass MarbleRelay.OneBarrel.pair (wire c) x d = some y ∧ Matches t y := by
  obtain ⟨y,_,h,m,_⟩ := event_refines_meter shared checked same d
  exact ⟨y,h,m⟩


/-- Preparation is a separate operation, not applied between traversals. -/
def prepare (s : Config) : Native :=
  MarbleRelay.OneBarrel.ready (position s.pos)
    (fun i => Tree.leaf ((s.state[i]?.getD 0) == 1))

theorem initialize_matches (s : Config)
    (boolean : ∀ (i old : Nat), s.state[i]? = some old → old < 2) :
    Matches s (prepare s) := by
  refine ⟨rfl,?_⟩
  intro i old h
  exact ⟨boolean i old h, by simp [prepare,MarbleRelay.OneBarrel.ready,h]⟩

/-- The native evaluator follows precisely the length of an accepted
untrusted receipt. Its schedule is arbitrary at every call. -/
theorem replay_refines {c : Circuit} (shared : Shared c)
    {es : List Event} {s f : Config} {x : Native}
    (checked : replay c es s = some f) (same : Matches s x)
    (d : Nat → Schedule) :
    ∃ y, MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) d es.length x = some y ∧
      Matches f y := by
  induction es generalizing s x d with
  | nil =>
    simp [replay] at checked
    subst f
    exact ⟨x,rfl,same⟩
  | cons e es ih =>
    simp only [replay] at checked
    cases h : checkEvent c e s with
    | none => simp [h] at checked
    | some t =>
      obtain ⟨u,hu,mu⟩ := event_refines shared (checkEvent_sound h).1 same (d 0)
      obtain ⟨v,hv,mv⟩ := ih (by simpa [h] using checked) mu (fun i => d (i+1))
      refine ⟨v,?_,mv⟩
      simpa [MarbleRelay.OneBarrel.run,FixedNeighbor.SignedReplay.Passage.iterate,hu] using hv

theorem hierarchy_refines {c : Circuit} (shared : Shared c)
    {hier : ScopedHierarchy.InstanceTree} {r : ScopedHierarchy.TreeReceipt}
    {s f : Config} {x : Native}
    (checked : ScopedHierarchy.checkTree c hier r s = some f)
    (same : Matches s x) (d : Nat → Schedule) :
    ∃ y, MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) d
      (expand (ScopedHierarchy.eraseCalls r)).length x = some y ∧ Matches f y := by
  apply replay_refines shared _ same d
  rw [← expand_exact]
  exact (ScopedHierarchy.checkTree_sound checked).2


/-- A metered native history preserves the concrete intermediate states
and the actual pass relation. Costs are per real room, so inactive return
contacts and the active room cannot be double counted. -/
inductive Metered (c : Circuit) :
    List Event → (Nat → Schedule) → Native → Native → (Nat → Nat) → Prop
  | nil (d x) : Metered c [] d x x (fun _ => 0)
  | cons {e es d x y z n total}
      (h : MarbleRelay.OneBarrel.pass MarbleRelay.OneBarrel.pair (wire c) x (d 0) = some y)
      (m : Meter e x (d 0) y n)
      (tail : Metered c es (fun i => d (i+1)) y z total) :
      Metered c (e::es) d x z (fun i => stepContacts e x (d 0) n i + total i)

def budget (es : List Event) (i : Nat) : Nat :=
  (es.map (fun e => if i = e.site then cost (e.inlet == 1) else 0)).sum

/-- The potential telescopes without ever re-preparing a room. -/
theorem metered_balance {c : Circuit} {es d x y count}
    (history : Metered c es d x y count) :
    ∀ i, count i + debt (y.stages i 0) = budget es i + debt (x.stages i 0) := by
  induction history with
  | nil => intro i; simp [budget]
  | @cons e es d x y z n total h m tail ih =>
    intro i
    have one := m.2.2 i
    have more := ih i
    simp only [budget,List.map_cons,List.sum_cons]
    change stepContacts e x (d 0) n i + total i + debt (z.stages i 0) =
      (if i = e.site then cost (e.inlet == 1) else 0) + budget es i + debt (x.stages i 0)
    omega

theorem metered_run {c : Circuit} {es d x y count}
    (history : Metered c es d x y count) :
    MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) d es.length x = some y := by
  induction history with
  | nil => rfl
  | cons h _ _ ih =>
    simpa [MarbleRelay.OneBarrel.run,FixedNeighbor.SignedReplay.Passage.iterate,h] using ih

theorem replay_metered {c : Circuit} (shared : Shared c)
    {es : List Event} {s f : Config} {x : Native}
    (checked : replay c es s = some f) (same : Matches s x)
    (d : Nat → Schedule) :
    ∃ y count, Metered c es d x y count ∧ Matches f y := by
  induction es generalizing s x d with
  | nil =>
    simp [replay] at checked
    subst f
    exact ⟨x,_,.nil _ _,same⟩
  | cons e es ih =>
    simp only [replay] at checked
    cases h : checkEvent c e s with
    | none => simp [h] at checked
    | some t =>
      obtain ⟨u,n,hu,mu,m⟩ := event_refines_meter shared (checkEvent_sound h).1 same (d 0)
      obtain ⟨v,total,hv,mv⟩ := ih (by simpa [h] using checked) mu (fun i => d (i+1))
      exact ⟨v,_,.cons hu m hv,mv⟩

/-- Finite summation of the same per-room potential law. The supplied
enumeration is explicit; the theorem applies in particular to the actual
flat site's List.range, which counts every real room exactly once. -/
theorem sum_balance {c : Circuit} {es d x y count}
    (history : Metered c es d x y count) (rooms : List Nat) :
    (rooms.map count).sum + (rooms.map (fun i => debt (y.stages i 0))).sum =
      (rooms.map (budget es)).sum + (rooms.map (fun i => debt (x.stages i 0))).sum := by
  induction rooms with
  | nil => rfl
  | cons i rooms ih =>
    have one := metered_balance history i
    simp only [List.map_cons,List.sum_cons]
    omega

/-- The complete checked hierarchical receipt admits the native schedule,
retains all logical bits, and has exact per-room and board-level contact
potential. No lower-level transition is reconstructed from the expected
final answer. -/
theorem hierarchy_metered {c : Circuit} (shared : Shared c)
    {hier : ScopedHierarchy.InstanceTree} {r : ScopedHierarchy.TreeReceipt}
    {s f : Config} {x : Native}
    (checked : ScopedHierarchy.checkTree c hier r s = some f)
    (same : Matches s x) (d : Nat → Schedule) :
    let es := expand (ScopedHierarchy.eraseCalls r)
    ∃ y count, Metered c es d x y count ∧ Matches f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) d es.length x = some y ∧
      (∀ i, count i + debt (y.stages i 0) = budget es i + debt (x.stages i 0)) := by
  dsimp only
  have replayed : replay c (expand (ScopedHierarchy.eraseCalls r)) s = some f := by
    rw [← expand_exact]
    exact (ScopedHierarchy.checkTree_sound checked).2
  obtain ⟨y,count,history,matchy⟩ := replay_metered shared replayed same d
  exact ⟨y,count,history,matchy,metered_run history,metered_balance history⟩


/-- Equality refers to all and only actual rooms, never to the fictitious
extra cells in the native model's Nat-indexed total store. -/
def FullMatches (c : Circuit) (s : Config) (x : Native) : Prop :=
  Matches s x ∧ s.state.length = c.sites.length

theorem all_actual_rooms {c : Circuit} {s : Config} {x : Native}
    (h : FullMatches c s x) (i : Fin c.sites.length) :
    ∃ old < 2, s.state[i.val]? = some old ∧ x.bits i.val = Tree.leaf (old == 1) := by
  have hi : i.val < s.state.length := by rw [h.2]; exact i.isLt
  have look := List.getElem?_eq_getElem hi
  have b := h.1.2 i.val s.state[i.val] look
  exact ⟨_,b.1,look,b.2⟩

theorem event_length {c : Circuit} {s f : Config} {e : Event}
    (checked : eventStep c s = some (e,f)) :
    f.state.length = s.state.length := by
  obtain ⟨_,_,_,_,_,_,_,_,_,rfl⟩ := unpack checked
  exact List.length_set

theorem replay_length {c : Circuit} {s f : Config} {es : List Event}
    (checked : replay c es s = some f) :
    f.state.length = s.state.length := by
  induction es generalizing s with
  | nil => simp [replay] at checked; subst f; rfl
  | cons e es ih =>
    simp only [replay] at checked
    cases h : checkEvent c e s with
    | none => simp [h] at checked
    | some t =>
      exact (ih (by simpa [h] using checked)).trans (event_length (checkEvent_sound h).1)

theorem flatten_shared (b : TypedElaboration.Blueprint i o) :
    Shared (TypedElaboration.flatten b) := by
  intro k site hk
  have hlt := (List.getElem?_eq_some_iff.mp hk).choose
  rw [TypedElaboration.flatten_count] at hlt
  have got := TypedElaboration.flat_site b ⟨k,hlt⟩
  have e := Option.some.inj (hk.symm.trans got)
  subst site
  rfl

def initialCheck (c : Circuit) (s : Config) : Bool :=
  decide (s.state.length = c.sites.length) && s.state.all (fun b => b < 2)

theorem initialCheck_sound {c : Circuit} {s : Config} (h : initialCheck c s = true) :
    FullMatches c s (prepare s) := by
  simp only [initialCheck,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true] at h
  refine ⟨initialize_matches s ?_,h.1⟩
  intro i old look
  exact h.2 old (List.mem_of_getElem? look)


theorem replay_sites {c : Circuit} {s f : Config} {es : List Event}
    (checked : replay c es s = some f) :
    ∀ e ∈ es, e.site < c.sites.length := by
  induction es generalizing s with
  | nil => simp
  | cons e es ih =>
    simp only [replay] at checked
    cases h : checkEvent c e s with
    | none => simp [h] at checked
    | some t =>
      obtain ⟨_,_,_,hs,_,_,_,_,_,_⟩ := unpack (checkEvent_sound h).1
      intro ev he
      rcases List.mem_cons.mp he with rfl | he
      · exact (List.getElem?_eq_some_iff.mp hs).choose
      · exact ih (by simpa [h] using checked) ev he

private theorem sum_add (xs : List Nat) (f g : Nat → Nat) :
    (xs.map (fun i => f i + g i)).sum = (xs.map f).sum + (xs.map g).sum := by
  induction xs with
  | nil => rfl
  | cons i xs ih => simp only [List.map_cons,List.sum_cons,ih]; omega

private theorem sum_absent (xs : List Nat) (site k : Nat) (h : site ∉ xs) :
    (xs.map (fun i => if i = site then k else 0)).sum = 0 := by
  induction xs with
  | nil => rfl
  | cons i xs ih =>
    simp only [List.mem_cons,not_or] at h
    simp [Ne.symm h.1,ih h.2]

private theorem sum_one (xs : List Nat) (site k : Nat)
    (distinct : xs.Nodup) (h : site ∈ xs) :
    (xs.map (fun i => if i = site then k else 0)).sum = k := by
  induction xs with
  | nil => simp at h
  | cons i xs ih =>
    have nd := List.nodup_cons.mp distinct
    rcases List.mem_cons.mp h with rfl | mem
    · simp [sum_absent xs site k nd.1]
    · have ne : i ≠ site := by intro e; subst i; exact nd.1 mem
      simp [ne,ih nd.2 mem]

/-- Every accepted event is at an actual room, counted exactly once.
Thus summing room budgets over the finite board is the simple S/T
formula (2 for S, 12 for T), not a function of the schedule. -/
theorem sum_budget (xs : List Nat) (es : List Event)
    (distinct : xs.Nodup) (cover : ∀ e ∈ es, e.site ∈ xs) :
    (xs.map (budget es)).sum = (es.map (fun e => cost (e.inlet == 1))).sum := by
  induction es with
  | nil =>
    simp only [List.map_nil,List.sum_nil]
    induction xs with
    | nil => rfl
    | cons i xs ih => simp only [List.map_cons,List.sum_cons,budget,List.map_nil,List.sum_nil,Nat.zero_add]; exact ih distinct.tail (by simp)
  | cons e es ih =>
    have h1 := cover e (List.mem_cons_self)
    have h2 : ∀ f ∈ es, f.site ∈ xs := fun f hf => cover f (List.mem_cons_of_mem e hf)
    change (xs.map (fun i => (if i = e.site then cost (e.inlet == 1) else 0) + budget es i)).sum = _
    rw [sum_add,sum_one xs _ _ distinct h1,ih h2]
    rfl

theorem actual_budget {c : Circuit} {s f : Config} {es : List Event}
    (checked : replay c es s = some f) :
    ((List.range c.sites.length).map (budget es)).sum =
      (es.map (fun e => cost (e.inlet == 1))).sum :=
  sum_budget _ _ List.nodup_range (fun e h => List.mem_range.mpr (replay_sites checked e h))

/-- End-to-end from an actual typed hierarchical blueprint, not a separate
hand-built flat network. Every admitted scheduling stream keeps all real
rooms' bits and the observable position, with an explicit contact
balance. The same predicate applies from an arbitrary matched boundary
state, so helper debt survives successive calls. -/
theorem blueprint_metered {b : TypedElaboration.Blueprint i o}
    {r : ScopedHierarchy.TreeReceipt} {s f : Config} {x : Native}
    (checked : TypedElaboration.checkBlueprint b r s f = true)
    (same : FullMatches (TypedElaboration.flatten b) s x)
    (d : Nat → Schedule) :
    let c := TypedElaboration.flatten b
    let es := expand (ScopedHierarchy.eraseCalls r)
    Common.FirstExit (advance c) (fun z => ready z = true) s f es.length ∧
    TypedElaboration.hierarchyReplay b es s = some f ∧
    ∃ y count, Metered c es d x y count ∧ FullMatches c f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) d es.length x = some y ∧
      (∀ i, count i + debt (y.stages i 0) = budget es i + debt (x.stages i 0)) ∧
      ((List.range c.sites.length).map count).sum +
          ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =
        (es.map (fun e => cost (e.inlet == 1))).sum +
          ((List.range c.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  have doc := ScopedHierarchy.document_sound checked
  have result := TypedElaboration.blueprint_first checked
  obtain ⟨y,count,mhist,m⟩ := replay_metered (flatten_shared b) doc.2.2.2 same.1 d
  have len := (replay_length doc.2.2.2).trans same.2
  have total := sum_balance mhist (List.range (TypedElaboration.flatten b).sites.length)
  rw [actual_budget doc.2.2.2] at total
  exact ⟨result.2.1,result.2.2,y,count,mhist,⟨m,len⟩,metered_run mhist,
    metered_balance mhist,total⟩

#print axioms blueprint_metered
#print axioms initialCheck_sound
#print axioms flatten_shared
#print axioms all_actual_rooms
#print axioms sharedCheck_sound
#print axioms idle_balance
#print axioms event_refines_meter
#print axioms metered_balance
#print axioms replay_metered
#print axioms sum_balance
#print axioms hierarchy_metered
#print axioms initialize_matches
#print axioms event_refines
#print axioms replay_refines
#print axioms hierarchy_refines
end PriorArt.OneBarrelReceiptAdapter
