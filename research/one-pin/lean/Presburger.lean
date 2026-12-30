import Std

/-!
First-order formulas on the integers.  The argument uses uniform
finiteness of the possible residual predicates after splitting each
variable into a low residue and a high quotient at an arbitrary scale.
No semilinearity theorem is assumed.
-/
namespace Pin.PA

abbrev Env := Nat → Int
abbrev Pred := Env → Prop

def push (z : Int) (v : Env) : Env
  | 0 => z
  | i+1 => v i

inductive Term where
  | lit (c : Int)
  | var (i : Nat)
  | add (a b : Term)
  | neg (a : Term)

def Term.eval : Term → Env → Int
  | .lit c, _ => c
  | .var i, v => v i
  | .add a b, v => a.eval v + b.eval v
  | .neg a, v => -a.eval v

def Term.linear : Term → Env → Int
  | .lit _, _ => 0
  | .var i, v => v i
  | .add a b, v => a.linear v + b.linear v
  | .neg a, v => -a.linear v

inductive Formula where
  | nonneg (a : Term)
  | neg (p : Formula)
  | conj (p q : Formula)
  | ex (p : Formula)

def Formula.eval : Formula → Pred
  | .nonneg a, v => 0 ≤ a.eval v
  | .neg p, v => ¬p.eval v
  | .conj p q, v => p.eval v ∧ q.eval v
  | .ex p, v => ∃ z : Int, p.eval (push z v)

def combine (M : Int) (r v : Env) : Env := fun i => r i + M * v i

def Small (M : Int) (r : Env) := ∀ i, 0 ≤ r i ∧ r i < M

theorem splitTerm (a : Term) (M : Int) (r v : Env) :
    a.eval (combine M r v) = a.eval r + M * a.linear v := by
  induction a with
  | lit c => simp [Term.eval, Term.linear]
  | var i => rfl
  | add a b ha hb =>
      simp only [Term.eval, Term.linear, ha, hb, Int.mul_add]
      omega
  | neg a ha =>
      simp only [Term.eval, Term.linear, ha, Int.mul_neg]
      omega

theorem lowBound (a : Term) :
    ∃ B : Nat, ∀ M : Int, 0 < M → ∀ r, Small M r →
      -(B : Int) * M ≤ a.eval r ∧ a.eval r ≤ (B : Int) * M := by
  induction a with
  | lit c =>
      refine ⟨c.natAbs, ?_⟩
      intro M h r _
      have k := Int.mul_le_mul_of_nonneg_left (show (1 : Int) ≤ M by omega)
        (show (0 : Int) ≤ c.natAbs by omega)
      rw [Int.mul_one] at k
      rw [Int.neg_mul, Term.eval]
      omega
  | var i =>
      refine ⟨1, ?_⟩
      intro M h r hr
      have := hr i
      simp only [Term.eval, Int.ofNat_one, Int.neg_mul, Int.one_mul]
      omega
  | add a b ha hb =>
      obtain ⟨A,hA⟩ := ha
      obtain ⟨B,hB⟩ := hb
      refine ⟨A+B,?_⟩
      intro M h r hr
      specialize hA M h r hr
      specialize hB M h r hr
      simp only [Int.neg_mul] at hA hB
      simp only [Int.natCast_add, Int.neg_mul, Int.add_mul, Term.eval]
      omega
  | neg a ha =>
      obtain ⟨B,hB⟩ := ha
      refine ⟨B,?_⟩
      intro M h r hr
      specialize hB M h r hr
      simp only [Int.neg_mul, Term.eval] at hB ⊢
      omega

def Residuals (f : Pred) : Prop :=
  ∃ states : List Pred, ∀ M : Int, 0 < M → ∀ r, Small M r →
    ∃ P ∈ states, ∀ v, f (combine M r v) ↔ P v

theorem atomic (a : Term) : Residuals (Formula.nonneg a).eval := by
  obtain ⟨B,b⟩ := lowBound a
  let atom := fun k : Nat => fun v : Env => 0 ≤ (k:Int) - B + a.linear v
  refine ⟨(List.range (2*B+1)).map atom,?_⟩
  intro M h r hr
  have lo := (Int.le_ediv_iff_mul_le h).mpr (b M h r hr).1
  have hi := Int.ediv_le_of_le_mul h (b M h r hr).2
  let k := (a.eval r / M + (B:Int)).toNat
  have hk : (k:Int) - B = a.eval r / M := by unfold k; omega
  refine ⟨atom k, List.mem_map.mpr ⟨k, List.mem_range.mpr (by omega), rfl⟩, ?_⟩
  intro v
  change 0 ≤ a.eval (combine M r v) ↔ 0 ≤ (k:Int) - B + a.linear v
  rw [hk, splitTerm, ← Int.ediv_nonneg_iff_of_pos h, Int.add_mul_ediv_left _ _ (by omega)]

def proj (P : Pred) : Pred := fun v => ∃ z : Int, P (push z v)

def choices : List Pred → List Pred
  | [] => [fun _ => False]
  | P::L => choices L ++ (choices L).map (fun Q v => proj P v ∨ Q v)

theorem chooseList (L : List Pred) (ok : Pred → Prop) :
    ∃ Q ∈ choices L, ∀ v, (∃ P ∈ L, ok P ∧ proj P v) ↔ Q v := by
  classical
  induction L with
  | nil => exact ⟨_,List.mem_cons_self,by simp⟩
  | cons P L ih =>
      obtain ⟨Q,hQ,e⟩ := ih
      by_cases h : ok P
      · refine ⟨fun v => proj P v ∨ Q v, List.mem_append.mpr (.inr
          (List.mem_map.mpr ⟨Q,hQ,rfl⟩)),?_⟩
        intro v
        change _ ↔ proj P v ∨ Q v
        rw [← e v]
        simp only [List.mem_cons]
        constructor
        · rintro ⟨A, hA, a, b⟩
          rcases hA with rfl | m
          · exact .inl b
          · exact .inr ⟨A,m,a,b⟩
        · rintro (hp | ⟨A,m,a,b⟩)
          · exact ⟨P,.inl rfl,h,hp⟩
          · exact ⟨A,.inr m,a,b⟩
      · refine ⟨Q,List.mem_append.mpr (.inl hQ),?_⟩
        intro v
        rw [← e v]
        simp only [List.mem_cons]
        constructor
        · rintro ⟨A,hA,a,b⟩
          rcases hA with rfl | m
          · exact (h a).elim
          · exact ⟨A,m,a,b⟩
        · rintro ⟨A,m,a,b⟩
          exact ⟨A,.inr m,a,b⟩

theorem combine_push (M a z : Int) (r v : Env) :
    combine M (push a r) (push z v) = push (a+M*z) (combine M r v) := by
  funext i
  cases i <;> rfl

theorem small_push {M a : Int} {r : Env} (ha : 0 ≤ a ∧ a < M) (hr : Small M r) :
    Small M (push a r) := by
  intro i
  cases i with
  | zero => exact ha
  | succ i => exact hr i

theorem residualEx {f : Pred} (h : Residuals f) :
    Residuals (fun v => ∃ z : Int, f (push z v)) := by
  obtain ⟨L,hl⟩ := h
  refine ⟨choices L,?_⟩
  intro M hm r hr
  let ok : Pred → Prop := fun P => ∃ a : Int, 0 ≤ a ∧ a < M ∧
    ∀ v, f (combine M (push a r) v) ↔ P v
  obtain ⟨Q,m,e⟩ := chooseList L ok
  refine ⟨Q,m,?_⟩
  intro v
  rw [← e v]
  constructor
  · rintro ⟨t,ht⟩
    have lo := Int.emod_nonneg t (by omega : M ≠ 0)
    have hi := Int.emod_lt_of_pos t hm
    obtain ⟨P,pm,pe⟩ := hl M hm _ (small_push ⟨lo, hi⟩ hr)
    refine ⟨P,pm,⟨_,lo,hi,pe⟩,t/M,(pe _).mp ?_⟩
    rw [combine_push, Int.emod_add_mul_ediv]
    exact ht
  · rintro ⟨P,_,⟨a,_,_,pe⟩,z,zp⟩
    have hs := (pe (push z v)).mpr zp
    rw [combine_push] at hs
    exact ⟨_,hs⟩

theorem finiteResiduals (p : Formula) : Residuals p.eval := by
  induction p with
  | nonneg a => exact atomic a
  | neg p ih =>
    obtain ⟨L,hl⟩ := ih
    refine ⟨L.map (fun P v => ¬ P v),?_⟩
    intro M hm r hr
    obtain ⟨P,m,e⟩ := hl M hm r hr
    exact ⟨_,List.mem_map.mpr ⟨P,m,rfl⟩,fun v => not_congr (e v)⟩
  | conj p q ip iq =>
    obtain ⟨L,hl⟩ := ip
    obtain ⟨K,hk⟩ := iq
    refine ⟨L.flatMap (fun P => K.map (fun Q v => P v ∧ Q v)),?_⟩
    intro M hm r hr
    obtain ⟨P,m,e⟩ := hl M hm r hr
    obtain ⟨Q,n,d⟩ := hk M hm r hr
    exact ⟨_,List.mem_flatMap.mpr ⟨P,m,List.mem_map.mpr ⟨Q,n,rfl⟩⟩,
      fun v => and_congr (e v) (d v)⟩
  | ex p ih => exact residualEx ih

end Pin.PA
