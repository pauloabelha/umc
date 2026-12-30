import Wire
import Machine

/-!
A concrete output limiter and its feed-forward composition with the cut
production graph. The peelers are ordinary finite-state processors with
one transient. They emit the first arrival locally and pass every later
arrival onward. The checker at each level is a cyclic divide-by-two gate.
-/
namespace Meter
open Production Dilate

inductive Site where
  | left (i : Nat)
  | right (i : Nat)
  | gate (i : Nat)
  | back (i : Nat)
deriving DecidableEq

def ray (n m : Nat) (x : Site → Nat) : Site → Nat
  | .left 0 => n
  | .right 0 => m
  | .left (i+1) => x (.left i) - 1
  | .right (i+1) => x (.right i) - 1
  | .gate i => min (x (.left i)) 1 + min (x (.right i)) 1
  | .back i => x (.gate i) / 2 + x (.back (i+1))

def wave (n m : Nat) : Site → Nat
  | .left i => n-i
  | .right i => m-i
  | .gate i => min (n-i) 1 + min (m-i) 1
  | .back i => min n m - i

theorem ray_mono {n m k : Nat} (hm : m ≤ k) {x y : Site → Nat}
    (h : ∀ u, x u ≤ y u) (u : Site) : ray n m x u ≤ ray n k y u := by
  cases u with
  | left i =>
    cases i with
    | zero => exact Nat.le_refl _
    | succ i => exact Nat.sub_le_sub_right (h _) 1
  | right i =>
    cases i with
    | zero => exact hm
    | succ i => exact Nat.sub_le_sub_right (h _) 1
  | gate i =>
    have a := h (.left i)
    have b := h (.right i)
    simp only [ray]
    omega
  | back i =>
    exact Nat.add_le_add (Nat.div_le_div_right (h _)) (h _)

theorem ray_fixed (n m : Nat) (u : Site) :
    ray n m (wave n m) u = wave n m u := by
  cases u with
  | left i | right i => cases i <;> simp [ray,wave] <;> omega
  | gate i => rfl
  | back i =>
    simp only [ray,wave]
    omega

theorem finite_wave (n m : Nat) :
    ∃ xs : List Site, ∀ u, 0 < wave n m u → u ∈ xs := by
  let row : Nat → List Site := fun i => [.left i,.right i,.gate i,.back i]
  refine ⟨(List.range (n+m)).flatMap row,?_⟩
  intro u h
  cases u with
  | left i | right i | gate i | back i =>
    simp only [wave] at h
    exact List.mem_flatMap.mpr ⟨i,List.mem_range.mpr (by omega),by simp [row]⟩

theorem ray_total (n m : Nat) : Drains (ray n m) :=
  finish (fun _ _ h => ray_mono (Nat.le_refl _) h) (ray_fixed n m) (finite_wave n m)

theorem exact_back (n m : Nat) (x : Site → Nat)
    (fx : ∀ u, ray n m x u = x u) (cap : ∀ u, x u ≤ wave n m u) :
    x (.back 0) = min n m := by
  have rails (i : Nat) : x (.left i) = n-i ∧ x (.right i) = m-i := by
    induction i with
    | zero => exact ⟨(fx _).symm,(fx _).symm⟩
    | succ i ih =>
      rw [← fx (.left _),← fx (.right _)]
      simp only [ray,ih.1,ih.2]
      omega
  have gate (i : Nat) : x (.gate i) / 2 = Wire.hits n m i := by
    rw [← fx (.gate i),ray,(rails i).1,(rails i).2]
    by_cases a : i<n <;> by_cases b : i<m <;> simp [Wire.hits,a,b] <;> omega
  have roll (k : Nat) :
      x (.back 0) = total (Wire.hits n m) k + x (.back k) := by
    induction k with
    | zero => simp [total_zero]
    | succ k ih =>
      have e := (fx (.back k)).symm
      rw [ray,gate] at e
      rw [ih,e,total_succ,Nat.add_assoc]
  have eq := roll n
  rw [Wire.matchedCount] at eq
  have h := cap (.back n)
  simp [wave] at h
  omega

theorem ray_readout (n m : Nat) {L : List Site} (r : Run (ray n m) L)
    (q : ∀ u, ray n m (processed L) u = processed L u) :
    processed L (.back 0) = min n m :=
  exact_back n m _ q (action (fun _ _ h => ray_mono (Nat.le_refl _) h) r (ray_fixed n m))

variable (S : System)
abbrev Vertex := Sum (Node S) Site

/-- The input supplies n to the raw graph and n to the first peeler.
    The output of the raw graph supplies the second peeler. -/
def composed (n : Nat) (x : Vertex S → Nat) : Vertex S → Nat
  | .inl u => Wire.cut S n (fun v => x (.inl v)) u
  | .inr u => ray n (x (.inl (.back 0)) / (3*S.clauses.length+1)) (fun v => x (.inr v)) u

def budget (n : Nat) : Vertex S → Nat
  | .inl u => candidate S n u
  | .inr u => wave n (Wire.raw S n) u

theorem mono (n : Nat) : Increasing (composed S n) := by
  intro x y h u
  cases u with
  | inl v => exact Wire.mono S n _ _ (fun a => h (.inl a)) v
  | inr v => exact ray_mono (Nat.div_le_div_right (h (.inl (.back 0)))) (fun a => h (.inr a)) v

theorem fixed (n : Nat) : ∀ u, composed S n (budget S n) u = budget S n u := by
  intro u
  cases u with
  | inl v => exact Wire.fixed S n v
  | inr v =>
    have eq := Wire.readout S n (Wire.fixed S n) (fun _ => Nat.le_refl _)
    change ray n (candidate S n (.back 0) / _) (wave n (Wire.raw S n)) v = _
    rw [eq]
    exact ray_fixed n _ _

theorem total_network (n : Nat) : Drains (composed S n) := by
  apply finish (mono S n) (fixed S n)
  obtain ⟨L,h⟩ := finiteCandidate S n
  obtain ⟨R,k⟩ := finite_wave n (Wire.raw S n)
  refine ⟨L.map Sum.inl ++ R.map Sum.inr,?_⟩
  intro v hv
  cases v with
  | inl a => exact List.mem_append.mpr (.inl (List.mem_map.mpr ⟨a,h a hv,rfl⟩))
  | inr a => exact List.mem_append.mpr (.inr (List.mem_map.mpr ⟨a,k a hv,rfl⟩))

theorem at_most_two (n : Nat) {L} (r : Run (composed S n) L) (i : Nat) :
    processed L (.inr (.gate i)) ≤ 2 := by
  have h := action (mono S n) r (fixed S n) (.inr (.gate i))
  simp only [budget,wave] at h
  omega

theorem measured (n : Nat) {L} (r : Run (composed S n) L)
    (q : ∀ v, composed S n (processed L) v = processed L v) :
    processed L (.inr (.back 0)) = Wire.output S n := by
  have cap := action (mono S n) r (fixed S n)
  have raw := Wire.readout S n (x := fun u => processed L (.inl u))
    (fun u => q (.inl u)) (fun u => cap (.inl u))
  rw [Wire.value]
  refine exact_back n _ (fun u => processed L (.inr u)) ?_ (fun u => cap (.inr u))
  intro u
  rw [← raw]
  exact q (.inr u)

/-- In particular infinite legal scheduling is impossible and any terminal
    legal prefix is complete. -/
theorem all_runs (n : Nat) :
    (∃ K, ∀ L, Run (composed S n) L → L.length ≤ K) ∧
    (∀ L, Run (composed S n) L →
      (∀ v, ¬ processed L v < composed S n (processed L) v) →
      processed L (.inr (.back 0)) ≤ n ∧ n ≤ processed L (.inr (.back 0)) + 1 ∧
      (processed L (.inr (.back 0)) < n ↔ Valid S n)) := by
  obtain ⟨z,_,fix⟩ := total_network S n
  refine ⟨⟨z.length,fun _ r =>
    BatchCuts.length_mono (action (mono S n) r fix)⟩,?_⟩
  intro L r done
  have q (v) := Nat.le_antisymm (Nat.le_of_not_gt (done v)) (noOverdraw (mono S n) r v)
  rw [measured S n r q]
  exact Wire.tight S n

def Identity : Prop :=
  ∀ n L, Run (composed S n) L →
    (∀ v, composed S n (processed L) v = processed L v) →
    processed L (.inr (.back 0)) = n

theorem identity : Identity S ↔ ¬ Drains (graph S) := by
  rw [← Wire.identity]
  constructor
  · intro h n
    obtain ⟨L,r,q⟩ := total_network S n
    exact (measured S n r q).symm.trans (h n L r q)
  · intro h n L r q
    exact (measured S n r q).trans (h n)

theorem reduction {Q G : Type} [DecidableEq Q] [DecidableEq G] (M : Machine.TM Q G) :
    Identity (Machine.compile M) ↔ ¬ Machine.Halts M := by
  rw [identity,Machine.reduction]

#print axioms ray_total
#print axioms ray_readout
#print axioms total_network
#print axioms measured
#print axioms all_runs
#print axioms reduction
end Meter
