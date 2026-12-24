import Dispatch

/-!
# From bounded local tables to shared-bit switch/line visits

An input is compiled to a decision tree. Read each field bit with the UMC
destructive test and flip it once more exactly if its value must be restored.
A static dispatcher captures each continuation. The final proof produces
literal primitive Steps, with clear flags, a frame on all other bits and
an arbitrary prewired leaf destination. Internal ports must be kept private
when using these traces to implement an observed table.
-/

namespace PriorArt.BoundarySwitch
open FixedNeighbor FixedNeighbor.SignedReplay

abbrev Bits := Int → Bool

/-- A branch reads the old value and flips it. A toggle ignores the old
    value but uses the same physical instruction on its two return lanes. -/
inductive Tree (m : Nat)
  | done (exit : Direct.Site m)
  | branch (x : Int) (cont : Bool → Tree m)
  | toggle (x : Int) (rest : Tree m)

variable {m : Nat}
open Tree

def eval : Tree m → Bits → Direct.Site m × Bits
  | .done q, t => (q,t)
  | .branch x k, t => eval (k (t x)) (Direct.flip t x)
  | .toggle x k, t => eval k (Direct.flip t x)

def calls : Tree m → Bits → Nat
  | .done _, _ => 0
  | .branch x k, t => 1 + calls (k (t x)) (Direct.flip t x)
  | .toggle x k, t => 1 + calls k (Direct.flip t x)

/-- A wiring witness is independent of the tape. Reusing codes at
    different addresses and sharing identical continuations are allowed. -/
def Wired (next : Direct.Return m) : Tree m → Direct.Site m → Prop
  | .done q, p => p = q
  | .branch x k, p => ∃ i : Fin m, p = Direct.entry x i ∧
      ∀ b, Wired next (k b) (next x i b)
  | .toggle x k, p => ∃ i : Fin m, p = Direct.entry x i ∧
      ∀ b, Wired next k (next x i b)

/-- The number of primitive visits is the sum of 25 + 10i over the caller
    indices on the chosen route. The statement bounds this sum without
    needing a certificate that indexes the calls in a particular order. -/
theorem trace {next : Direct.Return m} {tree : Tree m} {p : Direct.Site m}
    (wired : Wired next tree p) (t : Bits) :
    ∃ n, 25 * calls tree t ≤ n ∧ n ≤ (15 + 10*m) * calls tree t ∧
      Steps (Direct.circuit next) n p (Direct.memory t)
        (eval tree t).1 (Direct.memory (eval tree t).2) := by
  induction tree generalizing t p with
  | done q =>
    rw [Wired] at wired
    subst p
    exact ⟨0,by simp [calls],by simp [calls],Steps.nil _ _⟩
  | branch x k ih =>
    rw [Wired] at wired
    obtain ⟨i,rfl,follow⟩ := wired
    obtain ⟨n,lo,hi,path⟩ := ih (t x) (follow (t x)) (Direct.flip t x)
    rw [calls,eval,Nat.mul_add,Nat.mul_add]
    exact ⟨25 + 10*i.val + n,by omega,by omega,(Direct.call_exact next x i t).append path⟩
  | toggle x k ih =>
    rw [Wired] at wired
    obtain ⟨i,rfl,follow⟩ := wired
    obtain ⟨n,lo,hi,path⟩ := ih (follow (t x)) (Direct.flip t x)
    rw [calls,eval,Nat.mul_add,Nat.mul_add]
    exact ⟨25 + 10*i.val + n,by omega,by omega,(Direct.call_exact next x i t).append path⟩

/-- Read a list into a snapshot in the branching structure. The snapshot
    is compile-time information attached to the path, not a live register. -/
def inspect : List Int → Bits → (Bits → Tree m) → Tree m
  | [], seen, k => k seen
  | x :: xs, seen, k => branch x (fun b => inspect xs (fun y => if y=x then b else seen y) k)

def invert (xs : List Int) (t : Bits) : Bits := fun x => if x ∈ xs then !(t x) else t x

def overlay (xs : List Int) (base vals : Bits) : Bits :=
  fun x => if x ∈ xs then vals x else base x

private theorem inspect_laws (x : Int) (xs : List Int) (fresh : x ∉ xs)
    (seen t : Bits) :
    overlay xs (fun y => if y=x then t x else seen y) (Direct.flip t x) =
      overlay (x :: xs) seen t ∧
    invert xs (Direct.flip t x) = invert (x :: xs) t := by
  constructor <;> funext y <;> by_cases e : y=x
  all_goals first | (subst y; simp [fresh,overlay,invert,Direct.flip]) |
    simp [e,overlay,invert,Direct.flip]

theorem inspect_eval (xs : List Int) (distinct : xs.Nodup) (seen t : Bits)
    (k : Bits → Tree m) :
    eval (inspect xs seen k) t = eval (k (overlay xs seen t)) (invert xs t) ∧
    calls (inspect xs seen k) t = xs.length + calls (k (overlay xs seen t)) (invert xs t) := by
  induction xs generalizing seen t with
  | nil =>
    have a : overlay [] seen t = seen := by funext x; simp [overlay]
    have b : invert [] t = t := by funext x; simp [invert]
    simp [inspect,a,b]
  | cons x xs ih =>
    obtain ⟨fresh,tail⟩ := List.nodup_cons.mp distinct
    obtain ⟨a,b⟩ := inspect_laws x xs fresh seen t
    obtain ⟨e,c⟩ := ih tail (fun y => if y=x then t x else seen y) (Direct.flip t x)
    rw [inspect,eval,calls,e,c,a,b,List.length_cons]
    exact ⟨rfl,by omega⟩

/-- At a leaf we know every old field bit. An equality test here is a
    compiler decision. Only branches and unconditional toggles are run. -/
def repair : List Int → Bits → Bits → Direct.Site m → Tree m
  | [], _, _, q => done q
  | x :: xs, old, target, q =>
    let tail := repair xs old target q
    if old x = target x then toggle x tail else tail

theorem repair_eval (xs : List Int) (distinct : xs.Nodup)
    (old target t : Bits) (q : Direct.Site m) (flipped : ∀ x ∈ xs, t x = !(old x)) :
    eval (repair xs old target q) t = (q,overlay xs t target) ∧
    calls (repair xs old target q) t ≤ xs.length := by
  induction xs generalizing t with
  | nil =>
    have a : overlay [] t target = t := by funext x; simp [overlay]
    simp [repair,eval,calls,a]
  | cons x xs ih =>
    obtain ⟨fresh,tail⟩ := List.nodup_cons.mp distinct
    have h := flipped x (by simp)
    rw [repair,List.length_cons]
    by_cases e : old x = target x
    · have sub (y : Int) (mem : y ∈ xs) : Direct.flip t x y = !(old y) := by
        have ne : y ≠ x := by intro eq; subst y; exact fresh mem
        simpa [Direct.flip,ne] using flipped y (List.mem_cons_of_mem _ mem)
      obtain ⟨a,b⟩ := ih tail (Direct.flip t x) sub
      simp only [if_pos e,eval,calls,a]
      have eq : overlay xs (Direct.flip t x) target = overlay (x :: xs) t target := by
        funext y
        by_cases same : y=x
        · subst y; simp [overlay,fresh,Direct.flip,h,e]
        · simp [overlay,same,Direct.flip]
      exact ⟨by rw [eq],by omega⟩
    · obtain ⟨a,b⟩ := ih tail t (fun y mem => flipped y (List.mem_cons_of_mem _ mem))
      simp only [if_neg e,a]
      have val : t x = target x := by
        rw [h]; cases v : old x <;> cases u : target x <;> simp_all
      have eq : overlay xs t target = overlay (x :: xs) t target := by
        funext y
        by_cases same : y=x
        · subst y; simp [overlay,fresh,val]
        · simp [overlay,same]
      exact ⟨by rw [eq],by omega⟩

/-- Only the bits at the listed addresses are offered to the truth table.
    A field bit outside the list reads as zero and cannot be overwritten. -/
def snapshot (xs : List Int) (t : Bits) := overlay xs (fun _ => false) t

abbrev Table (m : Nat) := Bits → Direct.Site m × Bits

def compile (xs : List Int) (tab : Table m) : Tree m :=
  inspect xs (fun _ => false) (fun old =>
    repair xs old (tab old).2 (tab old).1)

theorem compile_correct (xs : List Int) (distinct : xs.Nodup) (tab : Table m) (t : Bits) :
    let ans := tab (snapshot xs t)
    eval (compile xs tab) t = (ans.1, overlay xs t ans.2) ∧
    xs.length ≤ calls (compile xs tab) t ∧ calls (compile xs tab) t ≤ 2*xs.length := by
  let k := fun old => repair xs old (tab old).2 (tab old).1
  obtain ⟨e,c⟩ := inspect_eval xs distinct (fun _ => false) t k
  have flipped : ∀ x ∈ xs, invert xs t x = !(snapshot xs t x) := by
    intro x mem
    simp [invert,snapshot,overlay,mem]
  obtain ⟨a,b⟩ := repair_eval xs distinct _ (tab (snapshot xs t)).2 _
    (tab (snapshot xs t)).1 flipped
  have same : overlay xs (invert xs t) (tab (snapshot xs t)).2 =
      overlay xs t (tab (snapshot xs t)).2 := by
    funext x
    by_cases mem : x ∈ xs <;> simp [overlay,invert,mem]
  change eval (compile xs tab) t = eval (k (snapshot xs t)) (invert xs t) at e
  change calls (compile xs tab) t = xs.length + calls (k (snapshot xs t)) (invert xs t) at c
  change eval (k (snapshot xs t)) (invert xs t) = _ at a
  change calls (k (snapshot xs t)) (invert xs t) ≤ xs.length at b
  exact ⟨e.trans (a.trans (by rw [same])),by omega,by omega⟩

theorem table_steps (xs : List Int) (distinct : xs.Nodup) (tab : Table m)
    (next : Direct.Return m) (p : Direct.Site m) (wired : Wired next (compile xs tab) p)
    (t : Bits) :
    let ans := tab (snapshot xs t)
    ∃ n, 25*xs.length ≤ n ∧ n ≤ (15 + 10*m) * (2*xs.length) ∧
      Steps (Direct.circuit next) n p (Direct.memory t) ans.1
        (Direct.memory (overlay xs t ans.2)) := by
  obtain ⟨e,lo,hi⟩ := compile_correct xs distinct tab t
  obtain ⟨n,a,b,path⟩ := trace wired t
  rw [e] at path
  exact ⟨n,Nat.le_trans (Nat.mul_le_mul_left 25 lo) a,
    Nat.le_trans b (Nat.mul_le_mul_left _ hi),path⟩

#print axioms table_steps

/-! A simple static allocation. Give every nonleaf its own caller number,
    even when two addresses could safely reuse one. The certificate above
    also accepts denser assignments. -/
def slots : Tree m → Nat
  | .done _ => 0
  | .branch _ k => 1 + slots (k false) + slots (k true)
  | .toggle _ t => 1 + slots t

def root (base : Nat) : Tree m → Direct.Site m
  | .done q => q
  | .branch x _ | .toggle x _ =>
    if h : base < m then Direct.entry x ⟨base,h⟩ else .terminal none

def allocate : Tree m → Nat → Direct.Return m
  | .done _, _ => fun _ _ _ => .terminal none
  | .toggle _ t, base => fun x i b =>
    if i.val = base then root (base+1) t else allocate t (base+1) x i b
  | .branch _ k, base => fun x i b =>
    let right := base + 1 + slots (k false)
    if i.val = base then
      if b then root right (k true) else root (base+1) (k false)
    else if i.val < right then allocate (k false) (base+1) x i b
    else allocate (k true) right x i b

/-- The assignment continues to work in a larger netlist that agrees on
    its reserved interval. In particular, disjoint intervals can be linked. -/
theorem allocated (tree : Tree m) (base : Nat) (cap : base + slots tree ≤ m)
    (next : Direct.Return m)
    (agree : ∀ x (i : Fin m) b, base ≤ i.val → i.val < base + slots tree →
      next x i b = allocate tree base x i b) :
    Wired next tree (root base tree) := by
  induction tree generalizing base with
  | done q => simp [Wired,root]
  | toggle x t ih =>
    simp only [slots] at cap agree
    have space : base < m := by omega
    let i : Fin m := ⟨base,space⟩
    rw [Wired]
    refine ⟨i,by simp [root,space,i],?_⟩
    intro b
    rw [agree x i b (Nat.le_refl _) (by simp [i]; omega)]
    simp only [allocate,i,if_true]
    apply ih (base+1) (by omega)
    intro y j bit lo hi
    rw [agree y j bit (by omega) (by omega)]
    simp only [allocate,if_neg (show j.val ≠ base by omega)]
  | branch x k ih =>
    simp only [slots] at cap agree
    have space : base < m := by omega
    let i : Fin m := ⟨base,space⟩
    rw [Wired]
    refine ⟨i,by simp [root,space,i],?_⟩
    intro b
    rw [agree x i b (Nat.le_refl _) (by simp [i]; omega)]
    cases b
    · simp only [allocate,i,if_true,Bool.false_eq_true,if_false]
      apply ih false (base+1) (by omega)
      intro y j bit lo hi
      rw [agree y j bit (by omega) (by omega)]
      simp only [allocate,if_neg (show j.val ≠ base by omega),if_pos hi]
    · simp only [allocate,i,if_true]
      apply ih true (base+1+slots (k false)) (by omega)
      intro y j bit lo hi
      rw [agree y j bit (by omega) (by omega)]
      simp only [allocate,if_neg (show j.val ≠ base by omega),if_neg (Nat.not_lt.mpr lo)]

theorem repair_slots (xs : List Int) (old target : Bits) (q : Direct.Site m) :
    slots (repair xs old target q) ≤ xs.length := by
  induction xs with
  | nil => simp [repair,slots]
  | cons x xs ih =>
    by_cases e : old x = target x <;> simp [repair,e,slots] <;> omega

theorem inspect_slots (xs : List Int) (seen : Bits) (k : Bits → Tree m)
    (t : Nat) (cap : ∀ old, slots (k old) ≤ t) :
    slots (inspect xs seen k) + 1 ≤ (t+1) * 2^xs.length := by
  induction xs generalizing seen with
  | nil =>
    simpa [inspect] using cap seen
  | cons x xs ih =>
    have a := ih (fun y => if y=x then false else seen y)
    have b := ih (fun y => if y=x then true else seen y)
    rw [inspect,slots,List.length_cons,Nat.pow_succ,← Nat.mul_assoc]
    omega

theorem compile_slots (xs : List Int) (tab : Table m) :
    slots (compile xs tab) + 1 ≤ (xs.length + 1) * 2^xs.length :=
  inspect_slots xs _ _ xs.length (fun _ => repair_slots _ _ _ _)

/-- Explicit emitted static wires suffice, without a wiring hypothesis. -/
theorem allocated_steps (xs : List Int) (distinct : xs.Nodup) (tab : Table m)
    (sufficient : (xs.length+1)*2^xs.length ≤ m+1) (t : Bits) :
    let ans := tab (snapshot xs t)
    ∃ n, 25*xs.length ≤ n ∧ n ≤ (15 + 10*m) * (2*xs.length) ∧
      Steps (Direct.circuit (allocate (compile xs tab) 0)) n
        (root 0 (compile xs tab)) (Direct.memory t) ans.1
        (Direct.memory (overlay xs t ans.2)) := by
  have size := compile_slots xs tab
  exact table_steps xs distinct tab _ _
    (allocated _ _ (by omega) _ (fun _ _ _ _ _ => rfl)) t

#print axioms allocated_steps
end PriorArt.BoundarySwitch
