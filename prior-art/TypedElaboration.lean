import ScopedHierarchy

/-!
# Typed shared-switch composition and literal elaboration

Every node declares a finite input/output interface. A composite connects each
child output to a child input (including feedback), or to a parent output.
All port numbers are bounded by construction. Leaf identities are the
left-to-right traversal of the tree; distinct instances never share state.

There is no flat wiring table in a Blueprint. The flat table is generated
by routing through the interfaces. The hierarchical operational semantics
walks the same interfaces directly instead of consulting that table.
-/
namespace PriorArt.TypedElaboration
open Common Certificate HierarchicalReceipt ScopedHierarchy

abbrev ChildInput (li ri : Nat) := Fin li ⊕ Fin ri
abbrev Link (li ri o : Nat) := ChildInput li ri ⊕ Fin o

/-- The only primitive is the fixed S/L shared switch. Interconnection
is structural rather than another programmable transition. -/
inductive Blueprint : Nat → Nat → Type where
  | leaf : Blueprint 2 3
  | join {li lo ri ro i o : Nat}
      (left : Blueprint li lo) (right : Blueprint ri ro)
      (entry : Fin i → ChildInput li ri)
      (leftWire : Fin lo → Link li ri o)
      (rightWire : Fin ro → Link li ri o) : Blueprint i o
  /-- A boundary adapter does not allocate a physical instance. It allows
  any finite interface to close feedback, including a single leaf. -/
  | wrap {ci co i o : Nat}
      (child : Blueprint ci co)
      (entry : Fin i → Fin ci)
      (wire : Fin co → Fin ci ⊕ Fin o) : Blueprint i o

def count : Blueprint i o → Nat
  | .leaf => 1
  | .join l r _ _ _ => count l + count r
  | .wrap c _ _ => count c

abbrev Entry (n : Nat) := Fin n × Fin 2
abbrev Destination (n o : Nat) := Entry n ⊕ Fin o

def leftAddr {l r : Nat} (a : Entry l) : Entry (l+r) :=
  (⟨a.1.val, by have := a.1.isLt; omega⟩, a.2)

def rightAddr {l r : Nat} (a : Entry r) : Entry (l+r) :=
  (⟨l+a.1.val, by have := a.1.isLt; omega⟩, a.2)

/-- Descend from a public inlet to the unique leaf inlet it names. -/
def enter : (b : Blueprint i o) → Fin i → Entry (count b)
  | .leaf, p => (⟨0,by decide⟩,p)
  | .join l r e _ _, p =>
    match e p with
    | .inl q => leftAddr (r := count r) (enter l q)
    | .inr q => rightAddr (l := count l) (enter r q)
  | .wrap c e _, p => enter c (e p)

def route (l : Blueprint li lo) (r : Blueprint ri ro) (t : Link li ri o) :
    Destination (count l + count r) o :=
  match t with
  | .inl (.inl q) => .inl (leftAddr (r := count r) (enter l q))
  | .inl (.inr q) => .inl (rightAddr (l := count l) (enter r q))
  | .inr p => .inr p

/-- Ascend through child output mappings and descend through a child inlet
when a wire goes inward. Feedback is a destination, not a second crossing.
Only a leaf crossing changes retained state. -/
def destination : (b : Blueprint i o) → Fin (count b) → Fin 3 →
    Destination (count b) o
  | .leaf, _, p => .inr p
  | .join l r _ lw rw, s, p =>
    if h : s.val < count l then
      match destination l ⟨s.val,h⟩ p with
      | .inl a => .inl (leftAddr (r := count r) a)
      | .inr o => route l r (lw o)
    else
      match destination r ⟨s.val-count l, by
        have hs := s.isLt
        change s.val < count l + count r at hs
        omega⟩ p with
      | .inl a => .inl (rightAddr (l := count l) a)
      | .inr o => route l r (rw o)
  | .wrap c _ w, s, p =>
    match destination c s p with
    | .inl a => .inl a
    | .inr p => match w p with
      | .inl a => .inl (enter c a)
      | .inr e => .inr e

def encodeEntry (a : Entry n) : Position := .inlet a.1.val a.2.val
def encodeDest (a : Destination n o) : Position :=
  match a with
  | .inl q => encodeEntry q
  | .inr p => .exit p.val

def flatSite (b : Blueprint i o) (s : Fin (count b)) : Site :=
  ⟨sl,List.ofFn (fun p : Fin 3 => encodeDest (destination b s p))⟩

def flatten (b : Blueprint i o) : Circuit :=
  ⟨List.ofFn (flatSite b),o⟩

@[simp] theorem flatten_count (b : Blueprint i o) :
    (flatten b).sites.length = count b := by simp [flatten]

theorem flat_site (b : Blueprint i o) (s : Fin (count b)) :
    (flatten b).sites[s.val]? = some (flatSite b s) := by
  simp [flatten,s.isLt]

theorem flat_wire (b : Blueprint i o) (s : Fin (count b)) (p : Fin 3) :
    (flatSite b s).wires[p.val]? = some (encodeDest (destination b s p)) := by
  change (List.ofFn (fun q : Fin 3 => encodeDest (destination b s q)))[p.val]? = _
  rw [List.getElem?_ofFn, dif_pos p.isLt]

theorem flatten_validDest (b : Blueprint i o) (d : Destination (count b) o) :
    validPos (flatten b) (encodeDest d) = true := by
  cases d with
  | inl a =>
    have h := flat_site b a.1
    simp only [encodeDest,encodeEntry,validPos,h,flatSite,sl]
    exact decide_eq_true a.2.isLt
  | inr p => simp [encodeDest,validPos,flatten,p.isLt]

theorem enter_valid (b : Blueprint i o) (p : Fin i) :
    validPos (flatten b) (encodeEntry (enter b p)) = true :=
  flatten_validDest b (.inl (enter b p))

theorem flatten_valid (b : Blueprint i o) : circuitValid (flatten b) = true := by
  unfold circuitValid
  apply List.all_eq_true.mpr
  intro s hs
  change s ∈ List.ofFn (flatSite b) at hs
  obtain ⟨idx,rfl⟩ := List.mem_ofFn.mp hs
  change (decide (0 < sl.stateCount) && sl.rows.all (rowValid sl) &&
    rowUnique sl.rows && (List.ofFn (fun p : Fin 3 =>
      encodeDest (destination b idx p))).length == sl.outputCount &&
    (List.ofFn (fun p : Fin 3 => encodeDest (destination b idx p))).all
      (validPos (flatten b))) = true
  have a : 0 < sl.stateCount := by decide
  have br : sl.rows.all (rowValid sl) = true := by decide
  have un : rowUnique sl.rows = true := by decide
  have len : (List.ofFn (fun p : Fin 3 =>
      encodeDest (destination b idx p))).length = sl.outputCount := by simp [sl]
  simp only [a,decide_true,br,un,len,beq_self_eq_true,Bool.true_and]
  apply List.all_eq_true.mpr
  intro d hd
  obtain ⟨p,rfl⟩ := List.mem_ofFn.mp hd
  exact flatten_validDest b _

/-- Every actual leaf receives its own contiguous integer name. -/
def hierarchyAt : Blueprint i o → Nat → InstanceTree
  | .leaf, k => .leaf k
  | .join l r _ _ _, k => .branch (hierarchyAt l k) (hierarchyAt r (k+count l))
  | .wrap c _ _, k => hierarchyAt c k

def hierarchy (b : Blueprint i o) : InstanceTree := hierarchyAt b 0

theorem hierarchy_range (b : Blueprint i o) (k : Nat) :
    leaves (hierarchyAt b k) = List.range' k (count b) := by
  induction b generalizing k with
  | leaf => rfl
  | join l r _ _ _ il ir =>
    simp only [hierarchyAt,leaves,count,il,ir]
    simp
  | wrap c _ _ ih => exact ih k

theorem hierarchy_valid (b : Blueprint i o) : valid (flatten b) (hierarchy b) = true := by
  simp only [valid,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true,
    hierarchy,hierarchy_range,←List.range_eq_range',flatten_count]
  refine ⟨⟨List.nodup_range,fun _ h => List.mem_range.mp h⟩,?_⟩
  intro a h
  exact List.contains_iff_mem.mpr h

/-- Execute directly on the typed hierarchy. The transition table is the
original shared switch, and the downstream location is resolved from its
parents. The finite flat list of wires is never consulted. -/
def hierarchyStep (b : Blueprint i o) : Config → Option (Event × Config)
  | ⟨.exit _,_⟩ => none
  | ⟨.inlet s p, store⟩ => do
    if hs : s < count b then
      let old ← store[s]?
      let row ← sl.rows.find? (fun r => r.inlet == p && r.old == old)
      if ho : row.outlet < 3 then
        let next := encodeDest (destination b ⟨s,hs⟩ ⟨row.outlet,ho⟩)
        return (⟨s,p,old,row.outlet,row.new,next⟩,
          ⟨next,store.set s row.new⟩)
      else none
    else none

/-- The independent hierarchy resolver and the generated finite wire
table yield the identical primitive event, including the next port and
all retained data. This holds even for out-of-range configurations. -/
theorem flatten_event (b : Blueprint i o) (s : Config) :
    eventStep (flatten b) s = hierarchyStep b s := by
  rcases s with ⟨pos,store⟩
  cases pos with
  | exit p => rfl
  | inlet j p =>
    by_cases hj : j < count b
    · have he := flat_site b ⟨j,hj⟩
      simp only [eventStep,hierarchyStep,dif_pos hj,he,bind,Option.bind,flatSite]
      cases h : store[j]? with
      | none => rfl
      | some old =>
        cases hrow : sl.rows.find? (fun r => r.inlet == p && r.old == old) with
        | none => simp only [hrow]
        | some row =>
          simp only [hrow]
          rw [List.getElem?_ofFn]
          by_cases ho : row.outlet < 3 <;> simp only [ho,dif_pos] <;> rfl
    · have he : (flatten b).sites[j]? = none :=
        List.getElem?_eq_none_iff.mpr (by rw [flatten_count]; omega)
      simp only [eventStep,hierarchyStep,dif_neg hj,he]
      rfl

def hierarchyCheck (b : Blueprint i o) (e : Event) (s : Config) : Option Config := do
  let (actual,t) ← hierarchyStep b s
  if actual = e then some t else none

def hierarchyReplay (b : Blueprint i o) : List Event → Config → Option Config
  | [], s => some s
  | e::es, s => (hierarchyCheck b e s).bind (hierarchyReplay b es)

theorem checkEvent_flatten (b : Blueprint i o) (e : Event) (s : Config) :
    checkEvent (flatten b) e s = hierarchyCheck b e s := by
  simp [checkEvent,hierarchyCheck,flatten_event]

theorem replay_flatten (b : Blueprint i o) (events : List Event) (s : Config) :
    replay (flatten b) events s = hierarchyReplay b events s := by
  induction events generalizing s with
  | nil => rfl
  | cons e es ih =>
    simp only [replay,hierarchyReplay,checkEvent_flatten]
    cases h : hierarchyCheck b e s <;> simp [ih]

/-- The ordered expansion of a hierarchical receipt is literally the flat
event sequence; the hierarchy's direct execution agrees with the table.
No macro-step, guessed endpoint or state reset is involved. -/
theorem flatten_sound (b : Blueprint i o) (r : TreeReceipt) (s : Config) :
    checkReceipt (flatten b) (eraseCalls r) s =
      hierarchyReplay b (expand (eraseCalls r)) s := by
  rw [expand_exact,replay_flatten]

/-- Validate the recursively scoped receipt on the generated flat
network, then expose its first-exit witness and direct replay. -/
def checkBlueprint (b : Blueprint i o) (r : TreeReceipt) (s f : Config) : Bool :=
  ScopedHierarchy.checkDocument (flatten b) (hierarchy b) r s f

theorem blueprint_first {b : Blueprint i o} {r : TreeReceipt} {s f : Config}
    (h : checkBlueprint b r s f = true) :
    Checked (flatten b) (hierarchy b) r s f ∧
    FirstExit (advance (flatten b)) (fun z => ready z = true)
      s f (expand (eraseCalls r)).length ∧
    hierarchyReplay b (expand (eraseCalls r)) s = some f := by
  have doc := ScopedHierarchy.document_sound h
  exact ⟨doc.2.1,doc.2.2.1,by rw [←replay_flatten]; exact doc.2.2.2⟩

#print axioms flatten_event
#print axioms flatten_valid
#print axioms hierarchy_valid
#print axioms flatten_sound
#print axioms blueprint_first

end PriorArt.TypedElaboration
