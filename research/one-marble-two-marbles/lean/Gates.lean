import Tiles

/-! Cumulative sends are implemented by nonnegative, finite periodic emission lists.
The local outputs of a processor share its input count. Each list can also run
on its own copy of that count, using a finite tree of splitters. -/
namespace Production
open Dilate

def accumulated (period : Nat) (table : Fin period → Nat) (pos : 0 < period) : Nat → Nat
 | 0 => 0
 | i+1 => accumulated period table pos i + table ⟨i%period,Nat.mod_lt i pos⟩

theorem realise {f : Nat → Nat} (hf : Unary f) :
    ∃ k, ∃ tab : Fin k → Nat, ∃ p : 0 < k, ∀ n, accumulated k tab p n = f n := by
  obtain ⟨hz,hm,k,b,p,h⟩ := hf
  let delta (i : Nat) := f (i+1) - f i
  have cyclic (i) : delta (i+k) = delta i := by
    unfold delta
    rw [Nat.add_right_comm i k 1,h,h]; omega
  have reduce (i : Nat) : delta (i % k) = delta i := by
    have lift (q r) : delta (r + k * q) = delta r := by
      induction q with
      | zero => simp
      | succ q ih => rw [Nat.mul_succ,← Nat.add_assoc,cyclic,ih]
    exact (lift (i/k) (i%k)).symm.trans (congrArg delta (Nat.mod_add_div i k))
  refine ⟨k,fun j => delta j.val,p,?_⟩
  intro n
  induction n with
  | zero => exact hz.symm
  | succ n ih =>
    rw [accumulated,ih]
    change f n + delta (n%k) = _
    rw [reduce]
    have := hm n (n+1) (by omega)
    unfold delta
    omega

def unaryFee (d r : Nat) (p : Nat → Bool) (i x : Nat) :=
  if i = 0 then 3 * A d r x else U d r p x

theorem fee_unary {d r : Nat} (hd : 2 ≤ d) (hr : 1 ≤ r) {p : Nat → Bool}
    (hp : p (d-1) = p 0) (i : Nat) : Unary (unaryFee d r p i) := by
  by_cases h : i = 0
  · rw [show unaryFee d r p i = (fun x => 3 * A d r x) by funext x; simp [unaryFee,h]]
    refine ⟨by simp [A],fun _ _ le => Nat.mul_le_mul_left 3 (A_mono hd hr le),
      d^r, 3*(d^r-1), Nat.pow_pos (by omega),fun x => ?_⟩
    simp only [A_period hd hr,Nat.mul_add]
  · rw [show unaryFee d r p i = U d r p by funext x; simp [unaryFee,h]]
    exact unary_U hd hr hp

theorem separate {d : Nat} (c : Clause d) (i x y z : Nat) :
    fee c i x y z =
      unaryFee d 1 c.p i x + unaryFee d 2 c.q i y + unaryFee d 3 c.r i z := by
  unfold fee unaryFee
  split <;> simp [Nat.mul_add]

theorem local_gates (S : System) (i : Nat) (c : Clause S.d) :
    Unary (fun x => x) ∧ Unary (correction S) ∧
    (∀ k, 0 < k → Unary (fun x => x / k)) ∧
    Unary (send c i) ∧ Unary (unaryFee S.d 1 c.p i) ∧
    Unary (unaryFee S.d 2 c.q i) ∧ Unary (unaryFee S.d 3 c.r i) := by
  exact ⟨⟨rfl,fun _ _ h => h,1,1,by decide,fun _ => rfl⟩,
    unary_correction S, fun k pos => unary_floor (a:=0) pos,
    unary_floor (by split; decide; exact bias_lt c),
    fee_unary S.base (by decide) c.p0 i, fee_unary S.base (by decide) c.q0 i,
    fee_unary S.base (by decide) c.r0 i⟩

/-- There is exactly one external seed. Even implicit periodic offsets create
    nothing spontaneously. -/
theorem seed (S : System) (u : Node S) :
    graph S (fun _ => 0) u = if u = .head then 1 else 0 := by
  cases u with
  | head => simp [graph]
  | slow i | mid i | fast i => cases i <;> simp [graph]
  | test i j => simp [graph,fee,A,U]
  | back i =>
    have g : gather S (fun _ => 0) i = 0 := by
      have h (l : List (Fin S.clauses.length)) :
          (l.map fun j => send (S.clauses.get j) i 0).sum = 0 := by
        induction l with
        | nil => rfl
        | cons j l ih =>
          rw [List.map_cons,List.sum_cons,ih,(local_gates S i (S.clauses.get j)).2.2.2.1.1]
      exact h _
    simp [graph,g,(unary_correction S).1]

theorem bounded_iff (S : System) :
    Drains (graph S) ↔ ∃ k, ∀ L, Run (graph S) L → L.length ≤ k := by
  constructor
  · rintro ⟨z,_,fix⟩
    exact ⟨z.length,fun _ r => BatchCuts.length_mono (action (inc S) r fix)⟩
  · rintro ⟨k,b⟩
    apply Classical.byContradiction
    intro no
    have go (t : Nat) : ∃ L, Run (graph S) L ∧ L.length = t := by
      induction t with
      | zero => exact ⟨[],.init,rfl⟩
      | succ t ih =>
        obtain ⟨L,r,e⟩ := ih
        have bad : ¬∀ v, graph S (processed L) v = processed L v := fun h => no ⟨L,r,h⟩
        obtain ⟨v,hv⟩ := Classical.not_forall.mp bad
        exact ⟨v::L,.recv r (Nat.lt_of_le_of_ne (noOverdraw (inc S) r v) (Ne.symm hv)),by simp [e]⟩
    obtain ⟨L,r,e⟩ := go (k+1)
    have := b L r
    omega

#print axioms realise
#print axioms seed
#print axioms local_gates
#print axioms bounded_iff
end Production
