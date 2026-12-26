import HierarchicalReceipt

/-! A finite instance-containment tree and recursively scoped receipt checker.
    The underlying flat circuit is still supplied explicitly. This validates
    ownership and scoped calls; it does not yet synthesize flat wiring from
    hierarchical connection declarations. -/
namespace PriorArt.ScopedHierarchy
open Common Certificate HierarchicalReceipt

inductive InstanceTree where
  | leaf (site : Nat)
  | branch (left right : InstanceTree)
  deriving Repr

abbrev Path := List Bool

def leaves : InstanceTree → List Nat
  | .leaf i => [i]
  | .branch l r => leaves l ++ leaves r

def atPath : InstanceTree → Path → Option InstanceTree
  | t, [] => some t
  | .leaf _, _::_ => none
  | .branch l r, b::bs => atPath (if b then r else l) bs

/-- Exactly one owner for every actual site and no invented sites. -/
def valid (c : Circuit) (t : InstanceTree) : Bool :=
  decide ((leaves t).Nodup ∧
    (∀ i ∈ leaves t, i < c.sites.length)) &&
  (List.range c.sites.length).all (fun i => (leaves t).contains i)

theorem valid_ownership {c : Circuit} {t : InstanceTree} (h : valid c t = true) :
    (leaves t).Nodup ∧ ∀ i, i ∈ leaves t ↔ i < c.sites.length := by
  simp only [valid,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true] at h
  refine ⟨h.1.1,fun i => ⟨h.1.2 i,?_⟩⟩
  intro hi
  have k := h.2 i (List.mem_range.mpr hi)
  exact List.contains_iff_mem.mp k

theorem path_subset {t sub : InstanceTree} {p : Path}
    (h : atPath t p = some sub) : ∀ i ∈ leaves sub, i ∈ leaves t := by
  induction p generalizing t with
  | nil =>
    simp [atPath] at h; subst t; exact fun _ hi => hi
  | cons b bs ih =>
    cases t with
    | leaf i => simp [atPath] at h
    | branch l r =>
      cases b
      · simp [atPath] at h
        intro i hi; exact List.mem_append_left _ (ih h i hi)
      · simp [atPath] at h
        intro i hi; exact List.mem_append_right _ (ih h i hi)

inductive TreeReceipt where
  | leaf (event : Event)
  | seq (first second : TreeReceipt)
  | call (component : Path) (body : TreeReceipt)
  deriving Repr

def eraseCalls : TreeReceipt → Receipt
  | .leaf e => .leaf e
  | .seq l r => .seq (eraseCalls l) (eraseCalls r)
  | .call _ body => eraseCalls body

/-- Every call node is checked at its actual scope in the ownership tree.
    A child call cannot claim completion before reaching its first exit. -/
def checkTree (c : Circuit) (hier : InstanceTree) : TreeReceipt → Config → Option Config
  | .leaf e, s => checkEvent c e s
  | .seq l r, s => (checkTree c hier l s).bind (checkTree c hier r)
  | .call path body, s => do
    let sub ← atPath hier path
    let f ← checkTree c hier body s
    let actual ← scopedReplay c (leaves sub) (expand (eraseCalls body)) s
    if f = actual then some f else none

/-- The proof object records each nested call's first-exit theorem. -/
inductive Checked (c : Circuit) (hier : InstanceTree) :
    TreeReceipt → Config → Config → Prop where
  | leaf (h : eventStep c s = some (e,f)) : Checked c hier (.leaf e) s f
  | seq (l : Checked c hier a s mid) (r : Checked c hier b mid f) :
      Checked c hier (.seq a b) s f
  | call (scope : atPath hier p = some sub)
      (body : Checked c hier b s f)
      (first : FirstExit (advance c) (fun z => inside (leaves sub) z = false)
        s f (expand (eraseCalls b)).length) :
      Checked c hier (.call p b) s f

theorem checkTree_sound {c : Circuit} {hier : InstanceTree} {r : TreeReceipt}
    {s f : Config} (h : checkTree c hier r s = some f) :
    Checked c hier r s f ∧ checkReceipt c (eraseCalls r) s = some f := by
  induction r generalizing s f with
  | leaf e =>
    unfold checkTree at h
    exact ⟨.leaf (checkEvent_sound h).1,h⟩
  | seq a b ia ib =>
    simp only [checkTree] at h
    cases z : checkTree c hier a s with
    | none => simp [z] at h
    | some mid =>
      obtain ⟨l,hl⟩ := ia z
      obtain ⟨r,hr⟩ := ib (by simpa [z] using h)
      exact ⟨.seq l r,by simp [eraseCalls,checkReceipt,hl,hr]⟩
  | call p b ih =>
    simp only [checkTree] at h
    cases q : atPath hier p with
    | none => simp [q] at h
    | some sub =>
      cases z : checkTree c hier b s with
      | none => simp [q,z] at h
      | some u =>
        cases x : scopedReplay c (leaves sub) (expand (eraseCalls b)) s with
        | none => simp [q,z,x] at h
        | some v =>
          simp [q,z,x] at h
          obtain ⟨rfl,rfl⟩ := h
          obtain ⟨body,flat⟩ := ih z
          exact ⟨.call q body (scoped_first x).1,flat⟩

/-- A nested call must descend strictly in the static containment tree.
    Repeated calls to the same instance are allowed as siblings, not as
    artificial recursion through a duplicate instance. -/
def childOf (parent child : Path) : Bool :=
  parent.length < child.length && child.take parent.length == parent

def nesting : Option Path → TreeReceipt → Bool
  | _, .leaf _ => true
  | parent, .seq l r => nesting parent l && nesting parent r
  | parent, .call p body =>
    (match parent with | none => true | some q => childOf q p) &&
      nesting (some p) body

def checkDocument (c : Circuit) (hier : InstanceTree) (r : TreeReceipt)
    (s f : Config) : Bool :=
  valid c hier && nesting none r && circuitValid c && validPos c s.pos && validState c s.state &&
  decide (checkTree c hier r s = some f) &&
  checkFirst c (eraseCalls r) s f

theorem document_sound {c : Circuit} {hier : InstanceTree} {r : TreeReceipt}
    {s f : Config} (h : checkDocument c hier r s f = true) :
    nesting none r = true ∧ Checked c hier r s f ∧
    FirstExit (advance c) (fun z => ready z = true) s f
      (expand (eraseCalls r)).length ∧
    replay c (expand (eraseCalls r)) s = some f := by
  simp only [checkDocument,Bool.and_eq_true,decide_eq_true_eq] at h
  exact ⟨h.1.1.1.1.1.2,(checkTree_sound h.1.2).1,(first_sound h.2).1,(first_sound h.2).2⟩

def exHierarchy : InstanceTree := .branch (.leaf 0) (.leaf 1)
def treeExample : TreeReceipt := .call [] (.seq (.call [false] (.leaf e0))
  (.seq (.call [true] (.leaf e1)) (.call [false] (.leaf e2))))

example : checkDocument exampleCircuit exHierarchy treeExample exStart exFinish = true := by decide
example : nesting none (.call [] (.call [] (.leaf e0))) = false := by decide
example : nesting none (.call [false] (.call [true] (.leaf e0))) = false := by decide
example : valid exampleCircuit (.branch (.leaf 0) (.leaf 0)) = false := by decide
example : valid exampleCircuit (.branch (.leaf 0) (.leaf 2)) = false := by decide
example : checkTree exampleCircuit exHierarchy (.call [true] (.leaf e0)) exStart = none := by decide
example : checkTree exampleCircuit exHierarchy (.call [false] (.seq (.leaf e0) (.leaf e1))) exStart = none := by decide
example : checkTree exampleCircuit exHierarchy (.call [false,false] (.leaf e0)) exStart = none := by decide

/-! The actual UMC shared-switch basis: sense old bit and toggle, or
    blindly toggle on the independent line entrance. -/
def sl : Component :=
  ⟨2,3,2,[⟨0,0,0,1⟩,⟨0,1,1,0⟩,⟨1,0,2,1⟩,⟨1,1,2,0⟩]⟩

def ripple : Circuit := ⟨
  [⟨sl,[.exit 0,.inlet 1 0,.exit 2]⟩,
   ⟨sl,[.exit 0,.exit 1,.exit 2]⟩],3⟩

def rippleHierarchy : InstanceTree := .branch (.leaf 0) (.leaf 1)
def rippleStart (a b : Nat) : Config := ⟨.inlet 0 0,[a,b]⟩
def rippleReceipt (a b : Nat) : TreeReceipt :=
  if a = 0 then .call [] (.call [false] (.leaf ⟨0,0,0,0,1,.exit 0⟩))
  else .call [] (.seq (.call [false] (.leaf ⟨0,0,1,1,0,.inlet 1 0⟩))
              (.call [true] (.leaf ⟨1,0,b,b,1-b,.exit b⟩)))

example : checkDocument ripple rippleHierarchy (rippleReceipt 0 0)
    (rippleStart 0 0) ⟨.exit 0,[1,0]⟩ = true := by decide
example : checkDocument ripple rippleHierarchy (rippleReceipt 1 0)
    (rippleStart 1 0) ⟨.exit 0,[0,1]⟩ = true := by decide
example : checkDocument ripple rippleHierarchy (rippleReceipt 0 1)
    (rippleStart 0 1) ⟨.exit 0,[1,1]⟩ = true := by decide
example : checkDocument ripple rippleHierarchy (rippleReceipt 1 1)
    (rippleStart 1 1) ⟨.exit 1,[0,0]⟩ = true := by decide
example : checkDocument ripple rippleHierarchy (rippleReceipt 1 0)
    (rippleStart 1 0) ⟨.exit 0,[0,0]⟩ = false := by decide

/-- Delete the carry connection: the original supposedly correct receipt
    must now fail rather than silently compute the intended increment. -/
def brokenRipple : Circuit := ⟨
  [⟨sl,[.exit 0,.exit 1,.exit 2]⟩,
   ⟨sl,[.exit 0,.exit 1,.exit 2]⟩],3⟩
example : checkDocument brokenRipple rippleHierarchy (rippleReceipt 1 0)
    (rippleStart 1 0) ⟨.exit 0,[0,1]⟩ = false := by decide

#print axioms valid_ownership
#print axioms path_subset
#print axioms checkTree_sound
#print axioms document_sound
end PriorArt.ScopedHierarchy
