import Obstacle
import Presburger

namespace Pin
open PA

def tuple (n x y m : Int) : Env :=
  push n (push x (push y (push m (fun _ => 0))))

/-- Outside the natural pin and output sorts we impose no condition. -/
def Defines (p : Formula) : Prop :=
  ∀ (n : Nat) (x y : Int) (m : Nat),
    p.eval (tuple n x y m) ↔ U n x y = m

theorem combine_tuple (M r j q : Nat) :
    combine M (tuple r j 0 0) (tuple q 0 0 0) = tuple (r+M*q : Nat) j 0 0 := by
  unfold tuple
  rw [combine_push, combine_push, combine_push, combine_push]
  have h : combine M (fun _ => 0) (fun _ => 0) = (fun _ => 0) := by
    funext i
    simp [combine]
  simp [h]

theorem uniformWitness (L : List Pred) :
    ∃ C : Nat, ∀ P ∈ L, (∃ q : Nat, ¬ P (tuple q 0 0 0)) →
      ∃ q : Nat, q ≤ C ∧ ¬ P (tuple q 0 0 0) := by
  classical
  induction L with
  | nil => exact ⟨0, by simp⟩
  | cons P L ih =>
    obtain ⟨C,hC⟩ := ih
    by_cases hw : ∃ q : Nat, ¬ P (tuple q 0 0 0)
    · obtain ⟨q,hq⟩ := hw
      refine ⟨max C q,?_⟩
      intro A m hw
      rcases List.mem_cons.mp m with rfl | h
      · exact ⟨q,by omega,hq⟩
      · obtain ⟨a,ha,ea⟩ := hC A h hw
        exact ⟨a,by omega,ea⟩
    · refine ⟨C,?_⟩
      intro A m ha
      rcases List.mem_cons.mp m with rfl | h
      · exact (hw ha).elim
      · exact hC A h ha

/-- Even the zero set on the nonnegative horizontal axis is not definable. -/
theorem noAxisZero :
    ¬ ∃ p : Formula, ∀ n j : Nat, p.eval (tuple n j 0 0) ↔ U n j 0 = 0 := by
  rintro ⟨p,hp⟩
  obtain ⟨L,hL⟩ := finiteResiduals p
  obtain ⟨C,hC⟩ := uniformWitness L
  let j := C+2
  let M := j+1
  obtain ⟨n,hn⟩ := axis_hit j
  let r := n % M
  have hm : 0 < M := by omega
  have hr : r < M := Nat.mod_lt n hm
  have small : Small (M:Int) (tuple r j 0 0) := by
    apply small_push (by omega)
    apply small_push (by omega)
    apply small_push (by omega)
    apply small_push (by omega)
    intro i
    exact ⟨by simp,by simp [hm]⟩
  obtain ⟨P,m,e⟩ := hL M (by omega) _ small
  have spec (q : Nat) : P (tuple q 0 0 0) ↔ U (r+M*q) j 0 = 0 := by
    rw [← e, combine_tuple]
    exact hp _ _
  have has : ∃ q : Nat, ¬ P (tuple q 0 0 0) := by
    refine ⟨n/M,?_⟩
    rw [spec]
    unfold r
    rw [Nat.mod_add_div]
    exact Nat.ne_of_gt hn
  obtain ⟨q,hq,hbad⟩ := hC P m has
  have pos : 0 < U (r+M*q) j 0 := Nat.pos_of_ne_zero (mt (spec q).mpr hbad)
  have bl := square_bound _ _ pos
  have up := Nat.mul_le_mul_left M hq
  have hj : j+M*C ≤ j*j := by
    unfold M j
    simp only [Nat.add_mul, Nat.mul_add, Nat.one_mul]
    omega
  omega

theorem noJointFormula : ¬ ∃ p : Formula, Defines p := by
  rintro ⟨p,h⟩
  exact noAxisZero ⟨p,fun n j => h n j 0 0⟩

end Pin
