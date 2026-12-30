import Std

/-!
A nonconservative arithmetic construction.

Three lanes carry n / d^(r*i) at level i, for r = 1, 2, 3. Each forbidden
triple has one predicate per lane. Adding three unary outputs and applying a
shifted divide-by-three gate detects a violation while retaining a monotone
periodic response. The amount retained as baseline telescopes exactly.

This file is independent of the strip termination proof. Its inputs allow
production of extra messages. The feedback equations are equations of
total counts, not a specified execution order.
-/
namespace Dilate

structure Clause (d : Nat) where
  p : Nat → Bool
  q : Nat → Bool
  r : Nat → Bool
  p0 : p (d-1) = p 0
  q0 : q (d-1) = q 0
  r0 : r (d-1) = r 0
  blank : (p 0 && q 0 && r 0) = false

structure System where
  d : Nat
  base : 2 ≤ d
  clauses : List (Clause d)
  rootBad : Nat → Bool
  root0 : rootBad 0 = true

def X (d r n i : Nat) := n / d ^ (r*i)
def A (d r x : Nat) := x - x / d^r
def U (d r : Nat) (p : Nat → Bool) (x : Nat) :=
  3 * A d r x + (p (x % d)).toNat - (p 0).toNat

/-- A periodic unary device has zero initial output and nonnegative,
    periodically repeating increments. -/
def Unary (f : Nat → Nat) : Prop :=
  f 0 = 0 ∧ (∀ x y, x ≤ y → f x ≤ f y) ∧
  ∃ k b, 0 < k ∧ ∀ x, f (x+k) = f x + b

variable {d r : Nat}

theorem X_zero (d r n : Nat) : X d r n 0 = n := by simp [X]
theorem X_succ (d r n i : Nat) :
    X d r n (i+1) = X d r n i / d^r := by
  simp only [X,Nat.mul_succ,Nat.pow_add,Nat.div_div_eq_div_mul]

private theorem modulus (hd : 2 ≤ d) (hr : 1 ≤ r) :
    2 ≤ d^r ∧ d ∣ d^r := by
  constructor
  · exact Nat.le_trans hd (Nat.le_self_pow (by omega) _)
  · cases r with
    | zero => omega
    | succ r => exact ⟨d^r, by rw [Nat.pow_succ,Nat.mul_comm]⟩

theorem X_vanish (hd : 2 ≤ d) (hr : 1 ≤ r) {n i : Nat} (h : n ≤ i) :
    X d r n i = 0 := by
  suffices X d r n i ≤ n-i by omega
  clear h
  induction i with
  | zero => simp [X_zero]
  | succ i ih =>
    rw [X_succ]
    by_cases pos : 0 < X d r n i
    · have lt := Nat.div_lt_self pos (modulus hd hr).1
      omega
    · rw [show X d r n i = 0 by omega]; simp

theorem X_mono {n m : Nat} (h : n ≤ m) (i : Nat) : X d r n i ≤ X d r m i :=
  Nat.div_le_div_right h

private theorem wrap (hd : 2 ≤ d) {x : Nat} (h : d ∣ x+1) :
    x % d = d-1 ∧ (x+1) % d = 0 := by
  refine ⟨?_,Nat.mod_eq_zero_of_dvd h⟩
  obtain ⟨m,hm⟩ := h
  cases m with
  | zero => simp at hm
  | succ m =>
    rw [Nat.mul_succ] at hm
    rw [show x = d*m+(d-1) by omega,Nat.mul_add_mod,Nat.mod_eq_of_lt (by omega)]

/-- Either the baseline gains one, or a full carry preserves the predicate. -/
private theorem A_step (hd : 2 ≤ d) (hr : 1 ≤ r) (x : Nat) :
    A d r (x+1) = A d r x + 1 ∨
      (A d r (x+1) = A d r x ∧ x % d = d-1 ∧ (x+1) % d = 0) := by
  let k := d^r
  have hk : 2 ≤ k := (modulus hd hr).1
  by_cases same : (x+1)/k = x/k
  · left
    have := Nat.div_le_self x k
    change x+1-(x+1)/k = x-x/k + 1
    omega
  · right
    have pos : 0 < k := by omega
    have lt := Nat.lt_mul_div_succ x pos
    have le : (x/k+1)*k ≤ x+1 :=
      (Nat.le_div_iff_mul_le pos).mp (Nat.lt_of_le_of_ne (Nat.div_le_div_right (Nat.le_succ x)) (Ne.symm same))
    rw [Nat.mul_comm] at le
    have inc : x+1 = k * (x/k+1) := by omega
    refine ⟨?_,wrap hd (Nat.dvd_trans (modulus hd hr).2 ⟨_,inc⟩)⟩
    have eq : (x+1)/k = x/k+1 := by rw [inc,Nat.mul_div_cancel_left _ pos]
    change x+1-(x+1)/k = x-x/k
    omega

theorem A_mono (hd : 2 ≤ d) (hr : 1 ≤ r) {a b : Nat} (h : a ≤ b) :
    A d r a ≤ A d r b := by
  induction h with
  | refl => exact Nat.le_refl _
  | @step b _ ih =>
    change A d r a ≤ A d r (b+1)
    rcases A_step hd hr b with e|⟨e,_⟩ <;> omega

theorem A_period (hd : 2 ≤ d) (hr : 1 ≤ r) (x : Nat) :
    A d r (x+d^r) = A d r x + (d^r-1) := by
  have hk := (modulus hd hr).1
  have := Nat.div_le_self x (d^r)
  unfold A
  rw [Nat.add_div_right _ (by omega)]
  omega

theorem U_balance (hd : 2 ≤ d) (hr : 1 ≤ r) (p : Nat → Bool) (x : Nat) :
    U d r p x + (p 0).toNat = 3 * A d r x + (p (x % d)).toNat := by
  unfold U
  refine Nat.sub_add_cancel ?_
  by_cases h : x = 0
  · simp [h,A]
  · have := Nat.div_lt_self (by omega : 0 < x) (modulus hd hr).1
    have := Bool.toNat_le (p 0)
    unfold A
    omega

theorem U_mono (hd : 2 ≤ d) (hr : 1 ≤ r) {p : Nat → Bool} (hp : p (d-1) = p 0)
    {a b : Nat} (h : a ≤ b) : U d r p a ≤ U d r p b := by
  induction h with
  | refl => exact Nat.le_refl _
  | @step b _ ih =>
    apply Nat.le_trans ih
    change U d r p b ≤ U d r p (b+1)
    rcases A_step hd hr b with e|⟨e,ha,hb⟩
    · have h0 := Bool.toNat_le (p (b % d))
      unfold U
      omega
    · simp only [U,e,ha,hb,hp]; exact Nat.le_refl _

theorem U_period (hd : 2 ≤ d) (hr : 1 ≤ r) (p : Nat → Bool) (x : Nat) :
    U d r p (x+d^r) = U d r p x + 3*(d^r-1) := by
  have a := U_balance hd hr p (x+d^r)
  have b := U_balance hd hr p x
  have e : (x + d^r) % d = x % d := by
    obtain ⟨m,hm⟩ := (modulus hd hr).2
    rw [hm,Nat.add_mul_mod_self_left]
  rw [e,A_period hd hr] at a
  omega

theorem unary_U (hd : 2 ≤ d) (hr : 1 ≤ r) {p : Nat → Bool}
    (hp : p (d-1) = p 0) : Unary (U d r p) :=
  ⟨by simp [U,A], fun _ _ h => U_mono hd hr hp h,
    d^r,3*(d^r-1),Nat.pow_pos (by omega),U_period hd hr p⟩

def digit (d n i : Nat) := n / d^i % d

def forbidden (c : Clause d) (x y z : Nat) :=
  c.p x && c.q y && c.r z

def Valid (S : System) (n : Nat) : Prop :=
  S.rootBad (digit S.d n 1) = false ∧
  ∀ i : Nat, 0 < i → ∀ c ∈ S.clauses,
    forbidden c (digit S.d n i) (digit S.d n (2*i)) (digit S.d n (3*i)) = false

def bias (c : Clause d) := (c.p 0).toNat + (c.q 0).toNat + (c.r 0).toNat

def gate (c : Clause d) (x y z : Nat) :=
  (U d 1 c.p x + U d 2 c.q y + U d 3 c.r z + bias c) / 3

def perClause (c : Clause d) (n i : Nat) :=
  if i = 0 then A d 1 n + A d 2 n + A d 3 n
  else gate c (X d 1 n i) (X d 2 n i) (X d 3 n i)

def layer (S : System) (n i : Nat) :=
  (S.clauses.map (fun c => perClause c n i)).sum

def returnSum (S : System) (n : Nat) :=
  ((List.range (n+1)).map (layer S n)).sum

def correction (S : System) (n : Nat) :=
  n + (S.rootBad (digit S.d n 1)).toNat - 1

def feedback (S : System) (n : Nat) :=
  1 + (returnSum S n + correction S n) / (3*S.clauses.length+1)

theorem bias_lt (c : Clause d) : bias c < 3 := by
  have h := c.blank
  cases e : c.p 0 <;> cases f : c.q 0 <;> cases g : c.r 0 <;>
    simp [bias,e,f,g] at h ⊢

theorem unary_floor {k a : Nat} (ha : a < k) : Unary (fun x => (x+a)/k) := by
  have pos : 0 < k := by omega
  refine ⟨by simp [Nat.div_eq_of_lt ha],fun _ _ h => Nat.div_le_div_right (by omega),
     k,1,pos,?_⟩
  intro x
  dsimp only
  rw [show x+k+a = x+a+k by omega,Nat.add_div_right _ pos]

theorem unary_A (hd : 2 ≤ d) (hr : 1 ≤ r) : Unary (A d r) :=
  ⟨by simp [A],fun _ _ h => A_mono hd hr h,d^r,d^r-1,Nat.pow_pos (by omega),
    A_period hd hr⟩

theorem unary_correction (S : System) : Unary (correction S) := by
  have hd := S.base
  have pos : 0 < S.d := by omega
  have bal (x : Nat) : correction S x + 1 = x + (S.rootBad (digit S.d x 1)).toNat := by
    unfold correction
    apply Nat.sub_add_cancel
    by_cases e : x=0
    · simp [e,digit,S.root0]
    · omega
  refine ⟨by simp [correction,digit,S.root0],?_,S.d^2,S.d^2,Nat.pow_pos pos,?_⟩
  · intro x y h
    by_cases e : x=y
    · exact e ▸ Nat.le_refl _
    · have := Bool.toNat_le (S.rootBad (digit S.d x 1))
      unfold correction
      omega
  · intro x
    have k : digit S.d (x+S.d^2) 1 = digit S.d x 1 := by
      simp only [digit,Nat.pow_succ,Nat.pow_zero,Nat.one_mul]
      rw [Nat.add_mul_div_left _ _ pos,Nat.add_mod_right]
    have a := bal (x+S.d^2)
    rw [k] at a
    have b := bal x
    omega

private theorem and3 (a b c : Bool) :
    (a.toNat + b.toNat + c.toNat)/3 = (a && b && c).toNat := by
  cases a <;> cases b <;> cases c <;> decide

theorem gate_eq (hd : 2 ≤ d) (c : Clause d) (x y z : Nat) :
    gate c x y z =
      A d 1 x + A d 2 y + A d 3 z +
        (forbidden c (x % d) (y % d) (z % d)).toNat := by
  have u := U_balance hd (r:=1) (by decide) c.p x
  have v := U_balance hd (r:=2) (by decide) c.q y
  have w := U_balance hd (r:=3) (by decide) c.r z
  have a : U d 1 c.p x + U d 2 c.q y + U d 3 c.r z + bias c =
      3 * (A d 1 x + A d 2 y + A d 3 z) +
      ((c.p (x%d)).toNat + (c.q (y%d)).toNat + (c.r (z%d)).toNat) := by
    unfold bias
    omega
  unfold gate forbidden
  rw [a,Nat.mul_add_div (by decide : 3 > 0),and3]

theorem gate_mono (hd : 2 ≤ d) (c : Clause d) {x y z x' y' z' : Nat}
    (hx : x ≤ x') (hy : y ≤ y') (hz : z ≤ z') :
    gate c x y z ≤ gate c x' y' z' := by
  have a := U_mono hd (r:=1) (by decide) c.p0 hx
  have b := U_mono hd (r:=2) (by decide) c.q0 hy
  have e := U_mono hd (r:=3) (by decide) c.r0 hz
  exact Nat.div_le_div_right (by omega)

theorem perClause_mono (hd : 2 ≤ d) (c : Clause d) {n m : Nat} (h : n ≤ m) (i : Nat) :
    perClause c n i ≤ perClause c m i := by
  by_cases e : i=0
  · simp only [perClause,e,if_true]
    exact Nat.add_le_add (Nat.add_le_add (A_mono hd (by decide) h) (A_mono hd (by decide) h))
      (A_mono hd (by decide) h)
  · simp only [perClause,e,if_false]
    exact gate_mono hd c (X_mono h _) (X_mono h _) (X_mono h _)

theorem layer_mono (S : System) {n m : Nat} (h : n ≤ m) (i : Nat) :
    layer S n i ≤ layer S m i := by
  unfold layer
  induction S.clauses with
  | nil => exact Nat.le_refl _
  | cons c cs ih =>
    simp only [List.map_cons,List.sum_cons]
    exact Nat.add_le_add (perClause_mono S.base c h i) ih

theorem sum_append (l m : List Nat) : (l ++ m).sum = l.sum + m.sum := by
  induction l with
  | nil => simp
  | cons a l ih => simp [ih,Nat.add_assoc]

def total (f : Nat → Nat) (n : Nat) := ((List.range n).map f).sum

theorem total_zero (f : Nat → Nat) : total f 0 = 0 := by simp [total]
theorem total_succ (f : Nat → Nat) (n : Nat) : total f (n+1) = total f n + f n := by
  simp [total,List.range_succ]

theorem total_mono {f g : Nat → Nat} (h : ∀ i, f i ≤ g i) {n m : Nat} (h' : n ≤ m) :
    total f n ≤ total g m := by
  induction h' with
  | refl =>
    unfold total
    induction List.range n with
    | nil => exact Nat.le_refl _
    | cons a l ih =>
      simp only [List.map_cons,List.sum_cons]
      exact Nat.add_le_add (h a) ih
  | @step j _ ih =>
    rw [total_succ]
    exact Nat.le_trans ih (Nat.le_add_right _ _)

theorem returnSum_mono (S : System) {n m : Nat} (h : n ≤ m) :
    returnSum S n ≤ returnSum S m :=
  total_mono (layer_mono S h) (Nat.succ_le_succ h)

theorem feedback_mono (S : System) {n m : Nat} (h : n ≤ m) :
    feedback S n ≤ feedback S m :=
  Nat.add_le_add_left (Nat.div_le_div_right
     (Nat.add_le_add (returnSum_mono S h) ((unary_correction S).2.1 n m h))) _

def violation (c : Clause d) (n i : Nat) :=
  if i = 0 then 0 else
    (forbidden c (digit d n i) (digit d n (2*i)) (digit d n (3*i))).toNat

def errors (S : System) (n i : Nat) :=
  (S.clauses.map (fun c => violation c n i)).sum

def baseline (d n i : Nat) :=
  A d 1 (X d 1 n i) + A d 2 (X d 2 n i) + A d 3 (X d 3 n i)

theorem layer_eq (S : System) (n i : Nat) :
    layer S n i = S.clauses.length * baseline S.d n i + errors S n i := by
  unfold layer errors
  induction S.clauses with
  | nil => simp
  | cons c cs ih =>
    have hc : perClause c n i = baseline S.d n i + violation c n i := by
      unfold perClause violation baseline
      by_cases h : i=0
      · simp [h,X_zero]
      · simp only [h,if_false,gate_eq S.base,X,digit,Nat.one_mul]
    simp only [List.map_cons,List.sum_cons,List.length_cons,Nat.succ_mul,ih,hc]
    omega

theorem digit_vanish (hd : 2 ≤ d) {n i : Nat} (h : n ≤ i) : digit d n i = 0 := by
  have a := X_vanish hd (r:=1) (by decide) h
  simp only [X,Nat.one_mul] at a
  simp [digit,a]

theorem errors_iff (S : System) (n i : Nat) :
    errors S n i = 0 ↔ (0 < i → ∀ c ∈ S.clauses,
      forbidden c (digit S.d n i) (digit S.d n (2*i)) (digit S.d n (3*i)) = false) := by
  unfold errors
  by_cases e : i=0
  · subst i
    simp only [Nat.lt_irrefl,false_implies,iff_true]
    induction S.clauses with
    | nil => rfl
    | cons a l ih => rw [List.map_cons,List.sum_cons,ih]; simp [violation]
  · rw [iff_of_true (by omega : 0 < i) trivial]
    simp only [true_implies]
    induction S.clauses with
    | nil => simp
    | cons a l ih =>
      simp only [List.map_cons,List.sum_cons,Nat.add_eq_zero,ih,List.forall_mem_cons]
      simp [violation,e]

theorem errors_vanish (S : System) {n i : Nat} (h : n ≤ i) : errors S n i = 0 := by
  apply (errors_iff _ _ _).mpr
  intro _ c _
  rw [digit_vanish S.base h,digit_vanish S.base (n:=n) (i:=2*i) (by omega),
      digit_vanish S.base (n:=n) (i:=3*i) (by omega)]
  exact c.blank

theorem layer_vanish (S : System) {n i : Nat} (h : n ≤ i) : layer S n i = 0 := by
  rw [layer_eq,errors_vanish S h]
  simp [baseline,X_vanish S.base (r:=1) (by decide) h,X_vanish S.base (r:=2) (by decide) h,
    X_vanish S.base (r:=3) (by decide) h,A]

/-- Each of the three lanes accounts for n messages exactly. -/
theorem telescope (d n k : Nat) :
    total (baseline d n) k + X d 1 n k + X d 2 n k + X d 3 n k = 3*n := by
  induction k with
  | zero => rw [total_zero,X_zero,X_zero,X_zero]; omega
  | succ k ih =>
    rw [total_succ,X_succ,X_succ,X_succ]
    have h1 := Nat.div_le_self (X d 1 n k) (d^1)
    have h2 := Nat.div_le_self (X d 2 n k) (d^2)
    have h3 := Nat.div_le_self (X d 3 n k) (d^3)
    unfold baseline A
    unfold baseline A at ih
    omega

theorem returnSum_eq (S : System) (n : Nat) :
    returnSum S n = 3 * S.clauses.length * n + total (errors S n) (n+1) := by
  have aux (k : Nat) : total (layer S n) k =
       S.clauses.length * total (baseline S.d n) k + total (errors S n) k := by
    induction k with
    | zero => simp [total_zero]
    | succ k ih =>
      rw [total_succ,total_succ,total_succ,ih,layer_eq,Nat.mul_add]
      omega
  have z := telescope S.d n (n+1)
  rw [X_vanish S.base (by decide) (by omega), X_vanish S.base (by decide) (by omega),
      X_vanish S.base (by decide) (by omega)] at z
  simp only [Nat.add_zero] at z
  change total (layer S n) _ = _
  rw [aux,z,Nat.mul_comm 3 S.clauses.length,Nat.mul_assoc]

theorem total_zero_iff (f : Nat → Nat) (n : Nat) :
    total f n = 0 ↔ ∀ i, i < n → f i = 0 := by
  induction n with
  | zero => simp [total_zero]
  | succ k ih =>
    rw [total_succ,Nat.add_eq_zero,ih]
    constructor
    · rintro ⟨a,b⟩ i hi
      by_cases e : i=k
      · exact e.symm ▸ b
      · exact a i (by omega)
    · intro a
      exact ⟨fun i h => a i (by omega),a k (by omega)⟩

theorem valid_iff (S : System) (n : Nat) :
    Valid S n ↔
      total (errors S n) (n+1) + (S.rootBad (digit S.d n 1)).toNat = 0 := by
  rw [Nat.add_eq_zero,total_zero_iff,Bool.toNat_eq_zero]
  constructor
  · rintro ⟨r,h⟩
    exact ⟨fun i _ => (errors_iff S n i).mpr (h i),r⟩
  · rintro ⟨h,r⟩
    refine ⟨r,fun i => (errors_iff S n i).mp ?_⟩
    by_cases e : i < n+1
    · exact h i e
    · exact errors_vanish S (by omega)

theorem feedback_le_iff (S : System) (n : Nat) :
    feedback S n ≤ n ↔ Valid S n := by
  rw [valid_iff]
  have h : correction S n + 1 = n + (S.rootBad (digit S.d n 1)).toNat := by
    unfold correction
    apply Nat.sub_add_cancel
    by_cases e : n=0
    · simp [e,digit,S.root0]
    · omega
  have eq : (returnSum S n + correction S n) / (3*S.clauses.length+1) < n ↔
        returnSum S n + correction S n < (3*S.clauses.length+1)*n := by
    rw [Nat.div_lt_iff_lt_mul (by omega),Nat.mul_comm n]
  rw [Nat.add_mul,Nat.one_mul,returnSum_eq] at eq
  unfold feedback
  rw [returnSum_eq]
  omega

theorem feedback_ge (S : System) (n : Nat) : n ≤ feedback S n := by
  cases n with
  | zero => exact Nat.zero_le _
  | succ n =>
    unfold feedback
    rw [Nat.add_comm 1,Nat.succ_le_succ_iff,Nat.le_div_iff_mul_le (by omega)]
    rw [returnSum_eq,Nat.mul_comm n,Nat.add_mul,Nat.one_mul,Nat.mul_succ]
    unfold correction
    omega

theorem fixed_iff (S : System) (n : Nat) : feedback S n = n ↔ Valid S n := by
  rw [← feedback_le_iff]
  exact ⟨Nat.le_of_eq,fun h => Nat.le_antisymm h (feedback_ge S n)⟩

#print axioms fixed_iff
#print axioms feedback_mono
#print axioms unary_U
#print axioms unary_correction
end Dilate
