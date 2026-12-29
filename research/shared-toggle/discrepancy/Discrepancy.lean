import Std

/-!
A finite deterministic request table. Counts are accumulated separately
at each output. Two words are anagrams exactly when they are List.Perm.
-/
namespace MarbleDiscrepancy

def Enumerated (Q : Type) := ∃ xs : List Q, ∀ q, q ∈ xs

def copies {A : Type} (w : List A) : Nat → List A
  | 0 => []
  | n+1 => w ++ copies w n

variable {Q A B : Type}

theorem copies_count [DecidableEq A] (w : List A) (n : Nat) (a : A) :
    (copies w n).count a = n * w.count a := by
  induction n with
  | zero => simp [copies]
  | succ n ih => simp [copies, ih, Nat.succ_mul, Nat.add_comm]

private theorem collision (fin : Enumerated Q) (f : Nat → Q) :
    ∃ i j, i < j ∧ f i = f j := by
  obtain ⟨all, covers⟩ := fin
  apply Classical.byContradiction
  intro h
  have escape : ∀ xs : List Q, ∃ N, ∀ n, N ≤ n → f n ∉ xs := by
    intro xs
    induction xs with
    | nil => exact ⟨0, by simp⟩
    | cons q qs ih =>
      obtain ⟨m, hm⟩ := ih
      by_cases hit : ∃ j, f j = q
      · obtain ⟨j, rfl⟩ := hit
        refine ⟨m+j+1, ?_⟩
        intro n hn mem
        rcases List.mem_cons.mp mem with eq | tail
        · exact h ⟨j, n, by omega, eq.symm⟩
        · exact hm n (by omega) tail
      · exact ⟨m, fun n hn mem => (List.mem_cons.mp mem).elim
          (fun eq => hit ⟨n, eq⟩) (hm n hn)⟩
  obtain ⟨m, hm⟩ := escape all
  exact hm m (Nat.le_refl _) (covers _)

structure Machine (Q A B : Type) where
  step : Q → A → Q
  emit : Q → A → B → Nat

namespace Machine
variable (T : Machine Q A B)

def finish (T : Machine Q A B) (s : Q) : List A → Q
  | [] => s
  | a :: w => T.finish (T.step s a) w

def output (T : Machine Q A B) (s : Q) (b : B) : List A → Nat
  | [] => 0
  | a :: w => T.emit s a b + T.output (T.step s a) b w

@[simp] theorem finish_append (s : Q) (u v : List A) :
    T.finish s (u ++ v) = T.finish (T.finish s u) v := by
  induction u generalizing s with
  | nil => rfl
  | cons a u ih => exact ih _

@[simp] theorem output_append (s : Q) (b : B) (u v : List A) :
    T.output s b (u ++ v) = T.output s b u + T.output (T.finish s u) b v := by
  induction u generalizing s with
  | nil => simp [output, finish]
  | cons a u ih => simp [output, finish, ih, Nat.add_assoc]

def Connected := ∀ p q : Q, ∃ w, T.finish p w = q

def Bounded (s : Q) := ∃ H : Nat, ∀ u v : List A, u.Perm v →
  ∀ b, T.output s b u ≤ T.output s b v + H

def Loops (s : Q) := ∀ u v : List A, T.finish s u = s → T.finish s v = s →
  u.Perm v → ∀ b, T.output s b u = T.output s b v

def Potential := ∃ (rate : A → B → Rat) (φ : Q → B → Rat), ∀ q a b,
  (T.emit q a b : Rat) + φ q b = rate a b + φ (T.step q a) b

variable {s : Q}

theorem finish_copies {u : List A} (hu : T.finish s u = s) (n : Nat) :
    T.finish s (copies u n) = s := by
  induction n with
  | zero => rfl
  | succ n ih => simp [copies, hu, ih]

theorem output_copies {u : List A} (hu : T.finish s u = s) (b : B) (n : Nat) :
    T.output s b (copies u n) = n * T.output s b u := by
  induction n with
  | zero => simp [copies, output]
  | succ n ih => simp [copies, hu, ih, Nat.succ_mul, Nat.add_comm]

private theorem repeat_gap {u v : List A} (hu : T.finish s u = s)
    (hv : T.finish s v = s) (hp : u.Perm v) {b : B} (lt : T.output s b v < T.output s b u)
    (n : Nat) : (copies u n).Perm (copies v n) ∧
    T.output s b (copies v n) + n ≤ T.output s b (copies u n) := by
  constructor
  · induction n with
    | zero => exact .nil
    | succ _ ih => exact hp.append ih
  · rw [T.output_copies hv, T.output_copies hu, ← Nat.mul_succ]
    exact Nat.mul_le_mul_left n lt

theorem loops_of_bounded (bound : T.Bounded s) : T.Loops s := by
  obtain ⟨H, h⟩ := bound
  have noGap : ∀ u v, T.finish s u = s → T.finish s v = s → u.Perm v →
      ∀ b, T.output s b u ≤ T.output s b v := by
    intro u v hu hv hp b
    apply Classical.byContradiction
    intro bad
    obtain ⟨perm, gap⟩ := T.repeat_gap hu hv hp (Nat.lt_of_not_le bad) (H+1)
    have := h _ _ perm b
    omega
  exact fun u v hu hv hp b => Nat.le_antisymm (noGap u v hu hv hp b) (noGap v u hv hu hp.symm b)

/-- The paper's cross-comparison. For a chosen exit, agreement on
    returning anagrams is exactly independence of the signed gap
    from everything except the pair of final states. -/
theorem returning_test (conn : T.Connected) (s : Q) (b : B) :
    (∀ u v, T.finish s u = s → T.finish s v = s → u.Perm v →
      T.output s b u = T.output s b v) ↔
    (∀ u v x y : List A, u.Perm v → x.Perm y →
      T.finish s u = T.finish s x → T.finish s v = T.finish s y →
      T.output s b u + T.output s b y = T.output s b x + T.output s b v) := by
  classical
  constructor
  · intro agree u v x y uv xy hp hq
    obtain ⟨P, p⟩ := conn (T.finish s x) s
    obtain ⟨R, q⟩ := conn (T.finish s y) s
    have eq := agree (u ++ P ++ y ++ R) (x ++ P ++ v ++ R)
      (by simp only [finish_append, hp, p, q])
      (by simp only [finish_append, hq, p, q])
      (by
        apply List.perm_iff_count.mpr
        intro a
        simp only [List.count_append, List.perm_iff_count.mp uv a, List.perm_iff_count.mp xy a]
        omega)
    simp only [output_append, finish_append, hp, hq, p] at eq
    omega
  · intro gap u v hu hv uv
    simpa [output] using gap u v [] [] uv .nil hu hv

/-- The difference of two loops can add exactly k copies of one request.
    Use two visits to the same state on an all-a run, then return home. -/
private theorem unary (fin : Enumerated Q) (conn : T.Connected) (s : Q) (a : A) :
    ∃ (r : B → Rat) (x y : List A) (k : Nat), k ≠ 0 ∧
      T.finish s x = s ∧ T.finish s y = s ∧ x.Perm (copies [a] k ++ y) ∧
      ∀ b, r b * (k : Rat) = (T.output s b x : Rat) - T.output s b y := by
  classical
  obtain ⟨i,j,lt,same⟩ := collision fin (fun n => T.finish s (copies [a] n))
  obtain ⟨r,back⟩ := conn (T.finish s (copies [a] i)) s
  change T.finish s (copies [a] i) = T.finish s (copies [a] j) at same
  let x := copies [a] j ++ r
  let y := copies [a] i ++ r
  have nz : ((j-i : Nat) : Rat) ≠ 0 := by rw [Ne, Rat.natCast_eq_zero_iff]; omega
  refine ⟨fun b => ((T.output s b x : Rat) - T.output s b y) / ((j-i : Nat) : Rat),
    x, y, j-i, by omega, by unfold x; rw [finish_append, ← same, back],
    by unfold y; rw [finish_append, back], ?_, fun _ => Rat.div_mul_cancel nz⟩
  unfold x y
  apply List.perm_iff_count.mpr
  intro c
  simp only [List.count_append, copies_count]
  rw [← Nat.add_assoc, ← Nat.add_mul, Nat.sub_add_cancel (Nat.le_of_lt lt)]

private def mean (rate : A → B → Rat) (b : B) (w : List A) :=
  (w.map (fun a => rate a b)).sum

private theorem mean_append (rate : A → B → Rat) (b : B) (u v : List A) :
    mean rate b (u ++ v) = mean rate b u + mean rate b v := by
  induction u with
  | nil => simp [mean, Rat.zero_add]
  | cons a u ih =>
    change rate a b + mean rate b (u ++ v) = rate a b + mean rate b u + mean rate b v
    rw [ih, Rat.add_assoc]

private theorem mean_perm (rate : A → B → Rat) (b : B) {u v : List A}
    (perm : u.Perm v) : mean rate b u = mean rate b v := by
  induction perm with
  | nil => rfl
  | cons a _ ih => exact congrArg (rate a b + ·) ih
  | swap a c w => exact Rat.add_left_comm _ _ _
  | trans _ _ ih₁ ih₂ => exact ih₁.trans ih₂

/-- Cancel one letter from a difference of multisets. Scaling both sides
    avoids forming a common denominator for the whole alphabet. -/
private theorem cancel_letter {u v x y : List A} {a : A} {w : List A} {k n : Nat}
    (hp : u.Perm (copies (a::w) n ++ v)) (hx : x.Perm (copies [a] k ++ y)) :
    (copies u k ++ copies y n).Perm (copies w (k*n) ++ (copies v k ++ copies x n)) := by
  classical
  apply List.perm_iff_count.mpr
  intro c
  have h₁ := List.perm_iff_count.mp hp c
  have h₂ := List.perm_iff_count.mp hx c
  simp only [List.count_append, copies_count, List.count_cons, List.count_nil, Nat.zero_add] at *
  rw [h₁, h₂]
  grind

/-- Exact agreement on anagram loops determines every loop total. -/
private theorem loop_rates (fin : Enumerated Q) (conn : T.Connected) (ok : T.Loops s) :
    ∃ rate : A → B → Rat, ∀ w, T.finish s w = s →
      ∀ b, (T.output s b w : Rat) = mean rate b w := by
  let rate := fun a => Classical.choose (T.unary fin conn s a)
  have aux : ∀ (w : List A) (n : Nat) (u v : List A), T.finish s u = s →
      T.finish s v = s → u.Perm (copies w n ++ v) → ∀ b,
      (T.output s b u : Rat) - T.output s b v = (n : Rat) * mean rate b w := by
    intro w
    induction w with
    | nil =>
      intro n u v hu hv perm b
      have empty : ∀ m, copies ([] : List A) m = [] := by
        intro m
        induction m with
        | zero => rfl
        | succ _ ih => exact ih
      rw [empty, List.nil_append] at perm
      rw [ok u v hu hv perm b]
      simp [mean, Rat.sub_eq_add_neg, Rat.add_neg_cancel]
    | cons a w ih =>
      intro n u v hu hv perm b
      obtain ⟨x,y,k,hk,hx,hy,hp,hr⟩ := Classical.choose_spec (T.unary fin conn s a)
      have recursed := ih (k * n) (copies u k ++ copies y n) (copies v k ++ copies x n)
        (by rw [finish_append, T.finish_copies hu, T.finish_copies hy])
        (by rw [finish_append, T.finish_copies hv, T.finish_copies hx])
        (cancel_letter perm hp) b
      simp only [output_append, T.finish_copies hu, T.finish_copies hv, T.output_copies hu,
        T.output_copies hv, T.output_copies hx, T.output_copies hy, Rat.natCast_add,
        Rat.natCast_mul] at recursed
      have nz : (k : Rat) ≠ 0 := by simpa using hk
      have scale : rate a b * (k : Rat) =
          (T.output s b x : Rat) - T.output s b y := hr b
      have step : mean rate b (a :: w) = rate a b + mean rate b w := rfl
      rw [step]
      have scaled : ((T.output s b u : Rat) - T.output s b v) * (k : Rat) =
          ((n : Rat) * (rate a b + mean rate b w)) * (k : Rat) := by
        have := congrArg (fun z : Rat => (n : Rat) * z) scale
        grind
      simpa only [Rat.mul_div_cancel nz] using congrArg (fun z : Rat => z / (k : Rat)) scaled
  refine ⟨rate, ?_⟩
  intro w hw b
  have direct := aux w 1 w [] hw rfl (by simp [copies]) b
  simp [output] at direct
  grind

/-- Subtract the letter rates. Two ways of reaching q have the same
    residual since we may append the same path home to both. -/
theorem potential_of_loops (fin : Enumerated Q) (conn : T.Connected)
    (ok : T.Loops s) : T.Potential := by
  obtain ⟨rate, h⟩ := T.loop_rates fin conn ok
  let path := fun q => Classical.choose (conn s q)
  have toQ (q) : T.finish s (path q) = q := Classical.choose_spec (conn s q)
  refine ⟨rate, fun q b => (T.output s b (path q) : Rat) - mean rate b (path q), ?_⟩
  intro q a b
  obtain ⟨r,back⟩ := conn (T.step q a) s
  have one := h (path q ++ a :: r) (by rw [finish_append, toQ, finish, back]) b
  have two := h (path (T.step q a) ++ r) (by rw [finish_append, toQ, back]) b
  have step : mean rate b (a :: r) = rate a b + mean rate b r := rfl
  rw [output_append, toQ, output, mean_append, step, Rat.natCast_add, Rat.natCast_add] at one
  rw [output_append, toQ, mean_append, Rat.natCast_add] at two
  grind

private theorem finite_bound {X : Type} (fin : Enumerated X) {P : X → Nat → Prop}
    (mon : ∀ x m n, m ≤ n → P x m → P x n) (h : ∀ x, ∃ n, P x n) :
    ∃ n, ∀ x, P x n := by
  obtain ⟨xs, mem⟩ := fin
  have aux : ∀ ys : List X, ∃ n, ∀ x ∈ ys, P x n := by
    intro ys
    induction ys with
    | nil => exact ⟨0, by simp⟩
    | cons x ys ih =>
      obtain ⟨m,hm⟩ := ih
      obtain ⟨n,hn⟩ := h x
      refine ⟨m+n, ?_⟩
      intro y hy
      rcases List.mem_cons.mp hy with rfl | tail
      · exact mon _ n _ (by omega) hn
      · exact mon _ m _ (by omega) (hm y tail)
  obtain ⟨n, hn⟩ := aux xs
  exact ⟨n, fun x => hn x (mem x)⟩

/-- The endpoint term is bounded on the finite set of states and exits. -/
theorem bounded_of_potential (finQ : Enumerated Q) (finB : Enumerated B)
    (pot : T.Potential) (s : Q) : T.Bounded s := by
  obtain ⟨rate,φ,h⟩ := pot
  have telescope : ∀ q b w, (T.output q b w : Rat) + φ q b =
      mean rate b w + φ (T.finish q w) b := by
    intro q b w
    induction w generalizing q with
    | nil => rfl
    | cons a w ih =>
      have step : mean rate b (a :: w) = rate a b + mean rate b w := rfl
      rw [output, finish, Rat.natCast_add, step]
      have := ih (T.step q a)
      have := h q a b
      grind
  have bound : ∃ H : Nat, ∀ p q b, (φ p b - φ q b).floor ≤ (H : Int) := by
    refine finite_bound finQ (P := fun p H => ∀ q b, (φ p b - φ q b).floor ≤ (H : Int))
      (fun _ _ _ le hp q b => Int.le_trans (hp q b) (by omega)) ?_
    intro p
    refine finite_bound finQ (P := fun q H => ∀ b, (φ p b - φ q b).floor ≤ (H : Int))
      (fun _ _ _ le hp b => Int.le_trans (hp b) (by omega)) ?_
    intro q
    refine finite_bound finB (P := fun b H => (φ p b - φ q b).floor ≤ (H : Int))
      (fun _ _ _ le hp => Int.le_trans hp (by omega)) ?_
    intro b
    exact ⟨(φ p b - φ q b).floor.toNat, by omega⟩
  obtain ⟨H,hH⟩ := bound
  refine ⟨H, ?_⟩
  intro u v perm b
  have same : mean rate b u = mean rate b v := mean_perm rate b perm
  have exactGap : ((T.output s b u : Int) - (T.output s b v : Int) : Int) =
      (φ (T.finish s u) b - φ (T.finish s v) b).floor := by
    have gap : (((T.output s b u : Int) - (T.output s b v : Int) : Int) : Rat) =
        φ (T.finish s u) b - φ (T.finish s v) b := by
      rw [Rat.intCast_sub, Rat.intCast_natCast, Rat.intCast_natCast]
      have := telescope s b u
      have := telescope s b v
      grind
    rw [← gap, Rat.floor_intCast]
  have := hH (T.finish s u) (T.finish s v) b
  omega

theorem bounded_iff_potential (finQ : Enumerated Q) (finB : Enumerated B)
    (conn : T.Connected) (s : Q) : T.Bounded s ↔ T.Potential :=
  ⟨fun h => T.potential_of_loops finQ conn (T.loops_of_bounded h),
    fun h => T.bounded_of_potential finQ finB h s⟩

/-- A failed decomposition always has a repeatable test at the given root. -/
theorem witness (fin : Enumerated Q) (conn : T.Connected) (fail : ¬ T.Potential)
    (s : Q) :
    ∃ (u v : List A) (b : B), T.finish s u = s ∧ T.finish s v = s ∧ u.Perm v ∧
      ∀ n, (copies u n).Perm (copies v n) ∧
      T.output s b (copies v n) + n ≤ T.output s b (copies u n) := by
  apply Classical.byContradiction
  intro bad
  apply fail
  apply T.potential_of_loops fin conn (s := s)
  intro u v hu hv perm b
  rcases Nat.lt_trichotomy (T.output s b u) (T.output s b v) with lt | eq | gt
  · exact False.elim (bad ⟨v,u,b,hv,hu,perm.symm,T.repeat_gap hv hu perm.symm lt⟩)
  · exact eq
  · exact False.elim (bad ⟨u,v,b,hu,hv,perm,T.repeat_gap hu hv perm gt⟩)

#print axioms returning_test
#print axioms bounded_iff_potential
#print axioms witness
end Machine
end MarbleDiscrepancy
