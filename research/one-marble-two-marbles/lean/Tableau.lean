import Tiles

/-!
Finite one-dimensional space-time diagrams. Padding is a genuine boundary
symbol. The local verifier can reject any move through it. A single clock
bit shared along each row certifies that all cells finish on the same row.
-/
namespace Tableau

structure Rules (A : Type) where
  alphabet : List A
  all : ∀ a, a ∈ alphabet
  default : A
  initial : Option A → A → Option A → Bool
  step : Option A → A → Option A → A → Bool
  terminal : Option A → A → Option A → Bool

variable {A : Type}
abbrev Diagram (A : Type) := Nat → Nat → A
def left (f : Diagram A) (x y : Nat) := if x=0 then none else some (f (x-1) y)
def right (f : Diagram A) (w x y : Nat) := if x+1<w then some (f (x+1) y) else none

def Accepts (C : Rules A) : Prop :=
  ∃ (w h : Nat) (f : Diagram A), 0 < w ∧ 0 < h ∧
  ∀ x y, x < w → y < h →
    (y = 0 → C.initial (left f x y) (f x y) (right f w x y) = true) ∧
    (y+1 = h → C.terminal (left f x y) (f x y) (right f w x y) = true) ∧
    (y+1 < h → C.step (left f x y) (f x y) (right f w x y) (f x (y+1)) = true)

structure Cell (A : Type) where
  a : Option A
  b : A
  live : Bool
  first : Bool
  last : Bool
deriving DecidableEq

def symbol (z : Cell A) := if z.live then some z.b else none

def Root (z : Cell A) : Prop := z.live=true ∧ z.a=none ∧ z.first=true

def Local (C : Rules A) (z e d : Cell A) : Prop :=
  (e.live=true → z.live=true ∧ e.first=z.first ∧ e.last=z.last ∧ e.a=some z.b) ∧
  (d.live=true ↔ z.live=true ∧ z.last=false) ∧
  (d.live=true → d.first=false ∧ d.a.isSome=z.a.isSome) ∧
  (z.live=true →
    (z.first=true → C.initial z.a z.b (symbol e) = true) ∧
    (z.last=true → C.terminal z.a z.b (symbol e) = true) ∧
    (z.last=false → C.step z.a z.b (symbol e) d.b = true))

variable (C : Rules A)
def blank : Cell A := ⟨none,C.default,false,false,false⟩

def cells : List (Cell A) :=
  (none :: C.alphabet.map some).flatMap fun a =>
    C.alphabet.flatMap fun b => [false,true].flatMap fun v =>
      [false,true].flatMap fun p => [false,true].map fun q => ⟨a,b,v,p,q⟩

theorem all_cells (z : Cell A) : z ∈ cells C := by
  obtain ⟨a,b,v,p,q⟩ := z
  have h (x : Bool) : x ∈ [false,true] := by cases x <;> simp
  refine List.mem_flatMap.mpr ⟨a,?_,List.mem_flatMap.mpr ⟨b,C.all b,
    List.mem_flatMap.mpr ⟨v,h v,List.mem_flatMap.mpr ⟨p,h p,List.mem_map.mpr ⟨q,h q,rfl⟩⟩⟩⟩⟩
  cases a <;> simp [C.all]

variable [DecidableEq A]
instance (z : Cell A) : Decidable (Root z) := by unfold Root; infer_instance
instance (z e d : Cell A) : Decidable (Local C z e d) := by unfold Local; infer_instance

def problem : Tiles.Problem (Cell A) where
  alphabet := cells C
  all := all_cells C
  blank := blank C
  root z := decide (Root z)
  allow z e d := decide (Local C z e d)
  notRoot := by simp [Root,blank]
  padding := by apply decide_eq_true; simp [Local,blank]

def decorate (f : Diagram A) (w h x y : Nat) : Cell A :=
  if x<w ∧ y<h then ⟨left f x y,f x y,true,decide (y=0),decide (y+1=h)⟩
  else blank C

omit [DecidableEq A] in
theorem decoration (f : Diagram A) (w h x y : Nat) :
    (decorate C f w h x y).live = true ↔ x<w ∧ y<h := by
  unfold decorate
  split <;> simp_all [blank]

omit [DecidableEq A] in
theorem right_symbol (f : Diagram A) (w h x y : Nat) (hy : y<h) :
    symbol (decorate C f w h (x+1) y) = right f w x y := by
  unfold symbol
  by_cases hx : x+1<w <;> simp [right,decorate,hx,hy,blank]

theorem forward : Accepts C → Tiles.Tiling (problem C) := by
  rintro ⟨w,h,f,hw,hh,run⟩
  refine ⟨decorate C f w h,⟨w+h,?_⟩,?_,?_⟩
  · intro x y far
    rw [decorate,if_neg (by omega)]; rfl
  · change decide (Root _) = true
    apply decide_eq_true
    simp [Root,decorate,hw,hh,left]
  · intro x y
    change decide (Local C _ _ _) = true
    apply decide_eq_true
    unfold Local
    rw [decoration,decoration,decoration]
    refine ⟨?_,?_,?_,?_⟩
    · rintro ⟨ex,ey⟩
      have hx : x<w := by omega
      simp [decorate,ex,ey,hx,left]
    · by_cases hxy : x<w ∧ y<h
      · simp only [decorate,if_pos hxy,decide_eq_false_iff_not]
        omega
      · exact ⟨fun h => False.elim (hxy ⟨h.1,Nat.lt_of_succ_lt h.2⟩), fun h => False.elim (hxy h.1)⟩
    · rintro ⟨hx,dy⟩
      have hy : y<h := by omega
      by_cases e : x=0 <;> simp [decorate,hx,dy,hy,left,e,hw]
    · rintro ⟨hx,hy⟩
      rw [right_symbol C f w h x y hy]
      obtain ⟨a,b,c⟩ := run x y hx hy
      simp only [decorate,if_pos (And.intro hx hy),decide_eq_true_eq,decide_eq_false_iff_not]
      refine ⟨a,b,fun hn => ?_⟩
      have e : y+1<h := by omega
      rw [if_pos ⟨hx,e⟩]
      exact c e

private theorem initialSegment (P : Nat → Prop) (hp : P 0)
    (back : ∀ i, P (i+1) → P i) (k : Nat) (stop : ¬P k) :
    ∃ n, 0 < n ∧ ∀ x, P x ↔ x<n := by
  have earlier {a b : Nat} (h : a ≤ b) : P b → P a := by
    induction h with
    | refl => exact id
    | @step b _ ih => exact fun h => ih (back b h)
  induction k with
  | zero => contradiction
  | succ k ih =>
    by_cases hk : P k
    · refine ⟨k+1,by omega,fun x => ?_⟩
      exact ⟨fun h => Nat.lt_of_not_ge (fun le => stop (earlier le h)),
        fun lt => earlier (Nat.le_of_lt_succ lt) hk⟩
    · exact ih hk

theorem backward : Tiles.Tiling (problem C) → Accepts C := by
  rintro ⟨G,⟨k,hk⟩,start,rule⟩
  have start' : Root (G 0 0) := of_decide_eq_true start
  have rule' (x y : Nat) : Local C (G x y) (G (x+1) y) (G x (y+1)) :=
    of_decide_eq_true (rule x y)
  have horizontal (x y) := (rule' x y).1
  have vertical (x y) := (rule' x y).2.1
  have dead (x y) (h : k ≤ x ∨ k ≤ y) : (G x y).live ≠ true := by
    rw [hk _ _ h]
    exact Bool.false_ne_true
  obtain ⟨w,hw,width⟩ := initialSegment (fun x => (G x 0).live = true) start'.1
    (fun x h => (horizontal x 0 h).1) k (dead k 0 (.inl (by omega)))
  obtain ⟨h,hh,height⟩ := initialSegment (fun y => (G 0 y).live = true) start'.1
    (fun y h => ((vertical 0 y).mp h).1) k (dead 0 k (.inr (by omega)))
  have tags (x y) (live : (G x y).live=true) :
      (G x y).first = (G 0 y).first ∧ (G x y).last = (G 0 y).last := by
    induction x with
    | zero => exact ⟨rfl,rfl⟩
    | succ x ih =>
      obtain ⟨hl,hf,ht,_⟩ := horizontal x y live
      exact ⟨hf.trans (ih hl).1,ht.trans (ih hl).2⟩
  have rows (x y) (hy : y<h) : (G x y).live=true ↔ x<w := by
    induction y with
    | zero => exact width x
    | succ y ih =>
      have ne := ((vertical 0 y).mp ((height _).mpr hy)).2
      have a := ih (by omega)
      rw [vertical]
      constructor
      · exact fun h => a.mp h.1
      · intro hx
        have l := a.mpr hx
        exact ⟨l,(tags x y l).2.trans ne⟩
  have leftedge (y : Nat) (hy : y<h) : (G 0 y).a = none := by
    induction y with
    | zero => exact start'.2.1
    | succ y ih =>
      have e := ((rule' 0 y).2.2.1 ((height _).mpr hy)).2
      rw [ih (by omega)] at e
      simpa using e
  let f : Diagram A := fun x y => (G x y).b
  refine ⟨w,h,f,hw,hh,?_⟩
  intro x y hx hy
  have live := (rows x y hy).mpr hx
  have L : left f x y = (G x y).a := by
    cases x with
    | zero => exact (leftedge y hy).symm
    | succ x =>
      have e := (horizontal x y live).2.2.2
      simp [left,f,e]
  have R : right f w x y = symbol (G (x+1) y) := by
    simp only [right,symbol,rows (x+1) y hy,f]
  rw [L,R]
  obtain ⟨a,b,c⟩ := (rule' x y).2.2.2 live
  obtain ⟨e1,e2⟩ := tags x y live
  refine ⟨?_,?_,?_⟩
  · intro e
    apply a
    rw [e1,e]
    exact start'.2.2
  · intro e
    apply b
    rw [e2]
    by_cases last : (G 0 y).last=true
    · exact last
    · have more := (vertical 0 y).mpr ⟨(height _).mpr hy,Bool.eq_false_iff.mpr last⟩
      have := (height _).mp more
      omega
  · intro e
    exact c ((vertical x y).mp ((rows x (y+1) e).mpr hx)).2

theorem reduction :
    Accepts C ↔ Production.Drains (Production.graph (Tiles.compile (problem C))) :=
  Iff.trans ⟨forward C,backward C⟩ (Tiles.reduction (problem C))

#print axioms reduction
end Tableau
