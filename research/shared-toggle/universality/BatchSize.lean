/-!
# A barrel and a bank of alternators

Assume a monotone additive load law in common integer units. Pick the
least number of helpers that trips the barrel together with the control.
No proper subload can trip it, in any order. If this batch contains an
even number of helpers, halve repeatedly until an odd number remains.
At every stage both exits are used equally, restoring the distributor.

These are local count statements. They do not presume a particular
commercial threshold, that impacts behave like static loads, or that a
burst can be delivered without collisions.
-/

namespace MarbleRelay

/-- One more than the number that still fits below threshold. -/
def helpers (threshold control helper : Nat) : Nat :=
  (threshold - control - 1) / helper + 1

/-- Among subloads of one control and m helpers only the whole batch
    tips the barrel. The case with every helper but no control is where
    the control's greater or equal weight matters. -/
theorem threshold_exact {threshold control helper : Nat}
    (light : 0 < helper) (heavy : helper ≤ control) (room : control < threshold) :
    let m := helpers threshold control helper
    0 < m ∧ ∀ p n : Nat, p ≤ 1 → n ≤ m →
      (threshold ≤ p * control + n * helper ↔ p = 1 ∧ n = m) := by
  let gap := threshold - control - 1
  let k := gap / helper
  have fits : k * helper ≤ gap := Nat.div_mul_le_self gap helper
  have full : gap < (k+1) * helper := by
    have sum := Nat.mod_add_div gap helper
    have rem := Nat.mod_lt gap light
    rw [Nat.add_mul, Nat.one_mul, Nat.mul_comm k]
    unfold k
    omega
  change 0 < k+1 ∧ ∀ p n : Nat, p ≤ 1 → n ≤ k+1 →
    (threshold ≤ p * control + n * helper ↔ p = 1 ∧ n = k+1)
  refine ⟨Nat.succ_pos _, fun p n hp hn => ?_⟩
  constructor
  · intro h
    have small := Nat.mul_le_mul_right helper hn
    have pc := Nat.mul_le_mul_right control hp
    rw [Nat.add_mul, Nat.one_mul] at small
    rw [Nat.one_mul] at pc
    have one : p = 1 := by
      by_cases hne : p = 1
      · exact hne
      have zero : p = 0 := by omega
      rw [zero, Nat.zero_mul] at h
      omega
    refine ⟨one, ?_⟩
    by_cases hne : n = k+1
    · exact hne
    have few := Nat.mul_le_mul_right helper (show n ≤ k by omega)
    omega
  · rintro ⟨rfl, rfl⟩
    rw [Nat.one_mul]
    omega

/-- The flag says whether the next helper goes forward. The other
    outlet bypasses the shared bit and leads to the collecting barrel. -/
def split : Nat → Bool → Nat × Bool
  | 0, b => (0,b)
  | n+1, b =>
    let (sent, after) := split n (!b)
    (sent + b.toNat, after)

theorem pairs (n : Nat) (b : Bool) : split (2*n) b = (n,b) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [Nat.mul_succ]
    cases b <;> simp [split,ih]

/-- Each successive stage sees just the forwarded helpers. -/
def cascade : List Bool → Nat → Nat × List Bool
  | [], n => (n, [])
  | b :: bs, n =>
    let (sent, after) := split n b
    let (passed, tail) := cascade bs sent
    (passed, after :: tail)

theorem halve (initial : List Bool) (n : Nat) :
    cascade initial (2 ^ initial.length * n) = (n, initial) := by
  induction initial with
  | nil => simp [cascade]
  | cons b bs ih =>
    rw [List.length_cons, Nat.pow_succ, Nat.mul_comm _ 2, Nat.mul_assoc]
    simp only [cascade,pairs,ih]

/-- Repeated division by two chooses the depth from the batch size.
    No tuning of the initial alternator directions is needed. -/
theorem odd_delivery (m : Nat) (pos : 0 < m) :
    ∃ r k : Nat, m = 2^r * (2*k + 1) ∧
      ∀ bits : List Bool, bits.length = r →
        cascade bits m = (2*k + 1, bits) := by
  have factor (n : Nat) (hn : 0 < n) : ∃ r k : Nat, n = 2^r * (2*k+1) := by
    induction n using Nat.strongRecOn with
    | ind n ih =>
      by_cases odd : n % 2 = 1
      · refine ⟨0,n/2,?_⟩
        simp only [Nat.pow_zero, Nat.one_mul]
        omega
      obtain ⟨r,k,h⟩ := ih (n/2) (by omega) (by omega)
      refine ⟨r+1,k,?_⟩
      rw [Nat.pow_succ, Nat.mul_comm _ 2, Nat.mul_assoc, ← h]
      omega
  obtain ⟨r,k,h⟩ := factor m pos
  refine ⟨r,k,h,fun bits size => ?_⟩
  rw [h, ← size]
  exact halve bits _

/-- Choose a legal batch and a bank of distributors. The shared switch
    receives an odd number of visits and ends complemented. -/
theorem batch {threshold control helper : Nat}
    (light : 0 < helper) (heavy : helper ≤ control) (room : control < threshold) :
    ∃ m r k : Nat, 0 < m ∧
      (∀ p n : Nat, p ≤ 1 → n ≤ m →
        (threshold ≤ p * control + n * helper ↔ p = 1 ∧ n = m)) ∧
      ∀ bits : List Bool, bits.length = r →
        cascade bits m = (2*k + 1, bits) ∧
          ∀ b, (split (cascade bits m).1 b).2 = !b := by
  obtain ⟨pos, exactLoad⟩ := threshold_exact light heavy room
  obtain ⟨r,k,_,run⟩ := odd_delivery _ pos
  refine ⟨_,r,k,pos,exactLoad,fun bits size => ⟨run bits size, fun b => ?_⟩⟩
  rw [run bits size]
  simp only [split,pairs]

#print axioms threshold_exact
#print axioms pairs
#print axioms halve
#print axioms odd_delivery
#print axioms batch
end MarbleRelay
