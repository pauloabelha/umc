import Std

/-!
Two travellers implement an arbitrary graph of shared switches. Each logical
site is replaced by two two-place barrels, two inlet sorters, two uncoupled
levers and four arm sorters. The two components of the position pair are
the positions of the two immutable materials. Each firing at a lever changes
only its own physical bit.

Time is counted in contacts. Each single-marble contact includes the following
trip on a stateless wire. An arbitrary choice bit resolves a tie when both
travellers can move. If one is waiting, the other moves. This describes the
order of enabled events after idle time is erased. There are no clocks,
finite-speed assumptions, arrival priority, or collisions on wires. Terminal
states stutter so a schedule can be an arbitrary infinite stream of bits.

The theorems establish a generic switch-graph refinement, with arbitrary
feedback, and do not assume a source-machine compiler or geometry.
-/
namespace Travellers

variable {I T : Type}

/-- At a switch, false requests sense and true requests through. -/
inductive Destination (I T : Type) where
  | inlet (i : I) (through : Bool)
  | exit (t : T)

abbrev Wire (I T : Type) := I → Option Bool → Destination I T
abbrev Data (I : Type) := I → Bool
abbrev Logical (I T : Type) := Destination I T × Data I

variable [DecidableEq I]

def flip (a : Data I) (i : I) : Data I :=
  fun j => if i = j then !a i else a j

/-- The two sense exits are some false and some true. Through exits at none. -/
def step (g : Wire I T) : Logical I T → Logical I T
  | (.inlet i t, a) => (g i (if t then none else some (a i)), flip a i)
  | (.exit l, a) => (.exit l, a)

def walk (g : Wire I T) (x : Logical I T) : Nat → Logical I T
  | 0 => x
  | n+1 => step g (walk g x n)

inductive Pos (I T : Type) where
  | waiting (d : Destination I T)
  | entry (i : I) (through : Bool)
  | lever (i : I) (r : Bool)
  | arm (i : I) (r old : Bool)

abbrev Copies (I : Type) := Bool → Data I

structure State (I T : Type) where
  zero : Pos I T
  one : Pos I T
  bits : Copies I

def encode (x : Logical I T) : State I T :=
  ⟨.waiting x.1, .waiting x.1, fun _ => x.2⟩

def update (a : Copies I) (i : I) (r : Bool) : Copies I :=
  fun j => if r = j then flip (a j) i else a j

/-- Only the inlet and arm sorters inspect the material. -/
def move (g : Wire I T) (a : Copies I) (m : Bool) :
    Pos I T → Option (Pos I T × Copies I)
  | .waiting _ => none
  | .entry i t => some (.lever i (m != t),a)
  | .lever i r => some (.arm i r (a r i),update a i r)
  | .arm i r b => some (.waiting (g i (if m = r then some b else none)),a)

def solo (g : Wire I T) (p : State I T) (m : Bool) : Option (State I T) :=
  if m then (move g p.bits true p.one).map (fun z => ⟨p.zero,z.1,z.2⟩)
  else (move g p.bits false p.zero).map (fun z => ⟨z.1,p.one,z.2⟩)

def release (p : State I T) : State I T :=
  match p.zero,p.one with
  | .waiting (.inlet i t), .waiting (.inlet j u) =>
    if i = j ∧ t = u then ⟨.entry i t,.entry i t,p.bits⟩ else p
  | _,_ => p

def tick (g : Wire I T) (p : State I T) (m : Bool) : State I T :=
  match solo g p m with
  | some z => z
  | none => (solo g p (!m)).getD (release p)

abbrev Schedule := Nat → Bool

def run (g : Wire I T) (p : State I T) (d : Schedule) : Nat → State I T
  | 0 => p
  | n+1 => tick g (run g p d n) (d n)

theorem run_add (g : Wire I T) (p : State I T) (d : Schedule) (n k : Nat) :
    run g p d (n+k) = run g (run g p d n) (fun t => d (n+t)) k := by
  induction k with
  | zero => rfl
  | succ k ih => rw [← Nat.add_assoc,run,ih]; rfl

namespace Local

/-- Progress indices 0,1,2,3 refer to the points just after the release,
    the inlet sorter, the lever and the outgoing sorter respectively. -/
def position (g : Wire I T) (a : Data I) (i : I) (t m : Bool) : Nat → Pos I T
  | 0 => .entry i t
  | 1 => .lever i (m != t)
  | 2 => .arm i (m != t) (a i)
  | _+3 => .waiting (g i (if t then none else some (a i)))

def stores (a : Data I) (i : I) (t : Bool) (x y : Nat) : Copies I :=
  fun r => if (if t = r then x else y) < 2 then a else flip a i

def flight (g : Wire I T) (a : Data I) (i : I) (t : Bool) (x y : Nat) : State I T :=
  ⟨position g a i t false x,position g a i t true y,stores a i t x y⟩

theorem first (g : Wire I T) (a : Data I) (i : I) (t : Bool) (x y : Nat) (h : x < 3) :
    solo g (flight g a i t x y) false = some (flight g a i t (x+1) y) := by
  have cases_x : x = 0 ∨ x = 1 ∨ x = 2 := by omega
  rcases cases_x with rfl|rfl|rfl
  · have eq : stores a i t 0 y = stores a i t 1 y := by
      funext r
      cases r <;> cases t <;> rfl
    simp only [solo,flight,position,move,eq]
    rfl
  · have eq : update (stores a i t 1 y) i (false != t) = stores a i t 2 y := by
      funext r
      cases r <;> cases t <;> rfl
    have read : stores a i t 1 y (false != t) i = a i := by cases t <;> rfl
    simp only [solo,flight,position,move,eq,read]
    rfl
  · have eq : stores a i t 2 y = stores a i t 3 y := by
      funext r
      cases r <;> cases t <;> rfl
    simp only [solo,flight,position,move,eq]
    cases t <;> rfl

theorem second (g : Wire I T) (a : Data I) (i : I) (t : Bool) (x y : Nat) (h : y < 3) :
    solo g (flight g a i t x y) true = some (flight g a i t x (y+1)) := by
  have cases_y : y = 0 ∨ y = 1 ∨ y = 2 := by omega
  rcases cases_y with rfl|rfl|rfl
  · have eq : stores a i t x 0 = stores a i t x 1 := by
      funext r
      cases r <;> cases t <;> rfl
    simp only [solo,flight,position,move,eq]
    rfl
  · have eq : update (stores a i t x 1) i (true != t) = stores a i t x 2 := by
      funext r
      cases r <;> cases t <;> rfl
    have read : stores a i t x 1 (true != t) i = a i := by cases t <;> rfl
    simp only [solo,flight,position,move,eq,read]
    rfl
  · have eq : stores a i t x 2 = stores a i t x 3 := by
      funext r
      cases r <;> cases t <;> rfl
    simp only [solo,flight,position,move,eq]
    cases t <;> rfl

theorem start (g : Wire I T) (a : Data I) (i : I) (t m : Bool) :
    tick g (encode (.inlet i t,a)) m = flight g a i t 0 0 := by
  have eq : stores a i t 0 0 = fun _ => a := by
    funext r
    simp [stores]
  cases m <;> simp [tick,encode,release,solo,move,flight,position,eq]

theorem finish (g : Wire I T) (a : Data I) (i : I) (t : Bool) :
    flight g a i t 3 3 = encode (step g (.inlet i t,a)) := by
  have eq : stores a i t 3 3 = fun _ => flip a i := by
    funext r
    simp [stores]
  simp [flight,position,eq,encode,step]

theorem progress (g : Wire I T) (a : Data I) (i : I) (t : Bool) (d : Schedule)
    {n : Nat} (h : n ≤ 6) :
    ∃ x y, x ≤ 3 ∧ y ≤ 3 ∧ x+y = n ∧
      run g (encode (.inlet i t,a)) d (n+1) = flight g a i t x y := by
  induction n with
  | zero => exact ⟨0,0,by decide,by decide,rfl,start g a i t (d 0)⟩
  | succ n ih =>
    obtain ⟨x,y,hx,hy,he,s⟩ := ih (by omega)
    rw [run,s]
    by_cases xok : x < 3
    · by_cases yok : y < 3
      · cases hm : d (n+1) with
        | false =>
          refine ⟨x+1,y,by omega,hy,by omega,?_⟩
          simp [tick,first g a i t x y xok]
        | true =>
          refine ⟨x,y+1,hx,by omega,by omega,?_⟩
          simp [tick,second g a i t x y yok]
      · have eq : y = 3 := by omega
        subst y
        refine ⟨x+1,3,by omega,hy,by omega,?_⟩
        have waiting : solo g (flight g a i t x 3) true = none := rfl
        cases d (n+1) <;> simp [tick,waiting,first g a i t x 3 xok]
    · have eq : x = 3 := by omega
      subst x
      have yok : y < 3 := by omega
      refine ⟨3,y+1,hx,by omega,by omega,?_⟩
      have waiting : solo g (flight g a i t 3 y) false = none := rfl
      cases d (n+1) <;> simp [tick,waiting,second g a i t 3 y yok]

end Local

theorem frozen (g : Wire I T) (a : Copies I) (t u : T) (d : Schedule) (n : Nat) :
    run g ⟨.waiting (.exit t),.waiting (.exit u),a⟩ d n =
      ⟨.waiting (.exit t),.waiting (.exit u),a⟩ := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [run,ih]
    cases d n <;> rfl

/-- One joint release and six single contacts complete the operation.
    The next destination may be an inlet of this very switch. -/
theorem seven (g : Wire I T) (x : Logical I T) (d : Schedule) :
    run g (encode x) d 7 = encode (step g x) := by
  obtain ⟨p,a⟩ := x
  cases p with
  | exit t => exact frozen g (fun _ => a) t t d 7
  | inlet i t =>
    obtain ⟨r,s,hr,hs,sum,h⟩ := Local.progress g a i t d (n := 6) (by decide)
    have er : r = 3 := by omega
    have es : s = 3 := by omega
    rw [er,es,Local.finish] at h
    exact h

/-- The equality includes the entire two-copy assignment, at every
    operation boundary, for every ordering of enabled contacts. -/
theorem simulation (g : Wire I T) (x : Logical I T) (d : Schedule) (n : Nat) :
    run g (encode x) d (7*n) = encode (walk g x n) := by
  induction n with
  | zero => rfl
  | succ n ih => rw [Nat.mul_succ,run_add,ih,seven,walk]

/-- Complete absorption allows different terminal labels and does not
    impose any condition on the final bits. -/
def Absorbed (p : State I T) : Prop :=
  ∃ t u, p.zero = .waiting (.exit t) ∧ p.one = .waiting (.exit u)

def Halted (x : Logical I T) : Prop := ∃ t, x.1 = .exit t

omit [DecidableEq I] in
theorem encode_absorbed (x : Logical I T) :
    Absorbed (encode x) ↔ Halted x := by
  constructor
  · rintro ⟨t,_,h,_⟩
    exact ⟨t,Pos.waiting.inj h⟩
  · rintro ⟨t,h⟩
    exact ⟨t,t,congrArg Pos.waiting h,congrArg Pos.waiting h⟩

theorem stable (g : Wire I T) {p : State I T} (h : Absorbed p) (d : Schedule) (n : Nat) :
    run g p d n = p := by
  obtain ⟨r,s,a⟩ := p
  obtain ⟨t,u,hr,hs⟩ := h
  change r = _ at hr
  change s = _ at hs
  subst r s
  exact frozen g a t u d n

/-- Even if complete absorption is tested at an arbitrary single contact,
    it is equivalent to logical halting. -/
theorem absorption_iff (g : Wire I T) (x : Logical I T) (d : Schedule) :
    (∃ n, Absorbed (run g (encode x) d n)) ↔ ∃ k, Halted (walk g x k) := by
  constructor
  · rintro ⟨n,h⟩
    refine ⟨n,(encode_absorbed _).mp ?_⟩
    rw [← simulation g x d n,show 7*n = n + 6*n from by omega,run_add,stable g h]
    exact h
  · rintro ⟨k,h⟩
    exact ⟨7*k,by rw [simulation,encode_absorbed]; exact h⟩

theorem divergence_iff (g : Wire I T) (x : Logical I T) (d : Schedule) :
    (∀ n, ¬Absorbed (run g (encode x) d n)) ↔ ∀ k, ¬Halted (walk g x k) := by
  rw [← not_exists, ← not_exists,absorption_iff]

/-- Internal progress cannot be explained by adding stuttering steps at
    a stuck configuration. Each reachable, unabsorbed state admits a real
    single contact or a joint barrel release. -/
def Enabled (g : Wire I T) (p : State I T) : Prop :=
  solo g p false ≠ none ∨ solo g p true ≠ none ∨
  ∃ i t, p.zero = .waiting (.inlet i t) ∧ p.one = .waiting (.inlet i t)

theorem no_deadlock (g : Wire I T) (x : Logical I T) (d : Schedule) (n : Nat) :
    Absorbed (run g (encode x) d n) ∨ Enabled g (run g (encode x) d n) := by
  obtain ⟨k,r,hr,hn⟩ : ∃ k r, r < 7 ∧ n = 7*k+r := by
    exact ⟨n/7,n%7,by omega,by omega⟩
  rw [hn,run_add,simulation]
  let e := fun j => d (7*k+j)
  generalize walk g x k = y
  obtain ⟨p,a⟩ := y
  cases p with
  | exit t =>
    left
    let z : Logical I T := (.exit t,a)
    have h : Absorbed (encode z) := (encode_absorbed z).mpr ⟨t,rfl⟩
    exact (stable g h e r).symm ▸ h
  | inlet i t =>
    right
    cases r with
    | zero => exact Or.inr (Or.inr ⟨i,t,rfl,rfl⟩)
    | succ r =>
      obtain ⟨u,v,hu,hv,he,run_eq⟩ := Local.progress g a i t e (n := r) (by omega)
      change Enabled g (run g (encode (.inlet i t,a)) e (r+1))
      rw [run_eq]
      by_cases hu' : u < 3
      · left; rw [Local.first g a i t u v hu']; simp
      · right; left; rw [Local.second g a i t u v (by omega)]; simp

#print axioms simulation
#print axioms absorption_iff
#print axioms divergence_iff
#print axioms no_deadlock
end Travellers
