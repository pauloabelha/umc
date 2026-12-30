import Model
import Static

/-!
An exact check for an exit-free forward-closed region. All outlets are
tested independently of the present phase and of the batch threshold.
-/
namespace Strip
open StripStatic
variable {w : Nat}

namespace DeadCheck

def marked (a b c : Mask w) : Port w → Bool
  | .stop => false
  | .left j => a j
  | .here j => b j
  | .right j => c j

def layer (D : Lane w → Device w) (a b c : Mask w) : Bool :=
  (List.finRange w).all fun j =>
    !(b j) || ((D j).first :: (D j).rest).all (marked a b c)

def predMask (f : Nat → Mask w) : Nat → Mask w
  | 0 => fun _ => false
  | n+1 => f n

theorem mark_iff (f : Nat → Mask w) (n : Nat) (p : Port w) :
    marked (predMask f n) (f n) (f (n+1)) p = true ↔
      ∃ y, land n p = some y ∧ f y.1 y.2 = true := by
  cases n <;> cases p <;> simp [marked, predMask,land]

theorem out_iff (D : Device w) (Q : Port w → Bool) :
    (D.first :: D.rest).all Q = true ↔ ∀ i, Q (D.out i) = true := by
  rw [List.all_eq_true]
  constructor
  · intro h i
    exact h _ (List.getElem_mem _)
  · intro h p hp
    obtain ⟨i,hi,he⟩ := List.mem_iff_getElem.mp hp
    subst p
    have k : i < D.period := hi
    simpa only [Device.out,Nat.mod_eq_of_lt k] using h i

variable {B : Board w}

theorem layer_iff (f : Nat → Mask w) (n : Nat) :
    layer (fun j => dev B (n,j)) (predMask f n) (f n) (f (n+1)) = true ↔
    ∀ j, f n j = true → ∀ i, ∃ y, dest B (n,j) i = some y ∧ f y.1 y.2 = true := by
  rw [layer,List.all_eq_true]
  constructor
  · intro h j hj
    have q := h j (List.mem_ofFn.mpr ⟨j,rfl⟩)
    simp only [hj, Bool.not_true, Bool.false_or, out_iff,mark_iff] at q
    exact q
  · intro h j _
    cases hj : f n j with
    | false => simp
    | true =>
      simp only [Bool.not_true,Bool.false_or,out_iff,mark_iff]
      exact h j hj

theorem slides (B : Board w) (f : Nat → Mask w) :
    layer B.head (fun _ => false) (f 0) (f 1) = true ∧
      (∀ n, layer B.body (f n) (f (n+1)) (f (n+2)) = true) ↔
    ∀ u : Site w, f u.1 u.2 = true → ∀ i, ∃ y, dest B u i = some y ∧ f y.1 y.2 = true := by
  constructor
  · rintro ⟨h0,h⟩ ⟨n,j⟩
    cases n with
    | zero => exact (layer_iff (B:=B) f 0).mp h0 j
    | succ n => exact (layer_iff (B:=B) f (n+1)).mp (h n) j
  · intro h
    exact ⟨(layer_iff (B:=B) f 0).mpr (fun j => h (0,j)),
      fun n => (layer_iff (B:=B) f (n+1)).mpr (fun j => h (n+1,j))⟩

end DeadCheck

open DeadCheck

/-- True exactly at sites with no static directed path to an absorbing outlet. -/
def dead (B : Board w) (v : Site w) : Bool :=
  test (layer B.head (fun _ => false)) (layer B.body) v

theorem dead_iff {B : Board w} {v : Site w} :
    dead B v = true ↔
      ∃ P : Site w → Prop, P v ∧ ∀ u, P u → ∀ i : Nat, ∃ y, dest B u i = some y ∧ P y := by
  rw [dead, test_iff]
  constructor
  · rintro ⟨f,hv,h⟩
    exact ⟨fun u => f u.1 u.2 = true,hv,(slides B f).mp h⟩
  · classical
    rintro ⟨P,hv,h⟩
    let f : Nat → Mask w := fun n j => decide (P (n,j))
    refine ⟨f,decide_eq_true hv,(slides B f).mpr ?_⟩
    intro u hu i
    obtain ⟨y,e,q⟩ := h u (of_decide_eq_true hu) i
    exact ⟨y,e,decide_eq_true q⟩

/-- A finite static path, ignoring the phases at all sites and all thresholds. -/
inductive ExitPath (B : Board w) : Site w → Prop where
  | direct {v i} : dest B v i = none → ExitPath B v
  | step {u v i} : dest B u i = some v → ExitPath B v → ExitPath B u

theorem dead_iff_no_path {B : Board w} {v : Site w} :
    dead B v = true ↔ ¬ ExitPath B v := by
  rw [dead_iff]
  constructor
  · rintro ⟨P,hv,h⟩ path
    induction path with
    | @direct v i he =>
      obtain ⟨_,he',_⟩ := h v hv i
      simp [he] at he'
    | @step u v i he _ ih =>
      obtain ⟨y,he',hy⟩ := h u hv i
      rw [he] at he'
      exact ih ((Option.some.inj he').symm ▸ hy)
  · intro hv
    refine ⟨fun u => ¬ExitPath B u, hv, ?_⟩
    intro u hu i
    cases h : dest B u i with
    | none => exact False.elim (hu (.direct h))
    | some y => exact ⟨y,rfl,fun path => hu (.step h path)⟩

#print axioms dead_iff
#print axioms dead_iff_no_path

end Strip
