import ResetTable

/-! The star family uses exactly one retained bit. Its only positive stops
are a genuine self-return at a and the cross-returns from c i to b i.
All call and safety statements concern the literal wrapped quotient. -/
namespace PriorArt.OneBitGap
open ResetTable OperationalQuotient IOLanguage BoundaryInsulation

inductive Port (k : Nat)
  | a
  | b (i : Fin k)
  | c (i : Fin k)
  deriving DecidableEq

open Port
variable {k : Nat}

def row : Port k → Bool → Loc (Port k) × Bool
  | a, false => (.inl a,true)
  | c i, true => (.inl (b i),true)
  | _, _ => (.inr (),false)

def star (k : Nat) : Table (Port k) where
  State := Bool
  root := false
  row := row
  resets := by intro i s; cases i <;> cases s <;> rfl

def Agreement (W : Port k → Bool) (r : Port k → Bool) (s : Bool) :=
  ∀ h, wrappedQuotient (circuit (star k)) entry W r (constStore (star k) s) h ↔
    ∃ calls, Decorated h calls ∧
      accepts (DirectedWiring.hidden (circuit (star k)) entry) (constStore (star k) s) calls

theorem reset (i : Port k) (s : Unit → Bool) :
    (DirectedWiring.hidden (circuit (star k)) entry).cross i s = some ((),fun _ => false) :=
  hidden_constant (star k) i s

theorem needs_leaves (W : Port k → Bool) (h : Safe (star k) W true) :
    ∀ i, W (b i) = true := by
  intro i
  cases e : W (b i) with
  | true => rfl
  | false =>
    have bad := (safe_stop (star k) W (i := c i) (t := true) h rfl e).1
    cases bad

theorem closed_leaves (W : Port k → Bool) (hw : ∀ i, W (b i) = true)
    (s : Bool) : Safe (star k) W s := by
  refine safe_of_invariant (star k) W (fun _ => True) trivial ?_ s trivial
  intro x i j t _ h op
  change row i x = (.inl j,t) at h
  change Bool at x t
  cases x <;> cases i <;> simp [row] at h
  · exact ⟨h.1,trivial⟩
  · rw [← h.1,hw] at op
    contradiction

theorem closed_root (W : Port k → Bool) (hw : W a = true) :
    Safe (star k) W false := by
  refine safe_of_invariant (star k) W (fun x => x = false) rfl ?_ false rfl
  intro x i j t hx h op
  subst x
  change row i false = (.inl j,t) at h
  cases i <;> simp [row] at h
  rw [← h.1,hw] at op
  contradiction

theorem fixed_iff (W r : Port k → Bool) :
    Agreement W r false ↔ W a = true ∨ ∀ i, W (b i) = true := by
  refine Iff.trans (safe_quotient_iff (star k) W r false) ?_
  constructor
  · intro h
    cases e : W a with
    | true => exact .inl rfl
    | false => exact .inr (needs_leaves W
        (safe_stop (star k) W (i := a) (t := true) h rfl e).2)
  · rintro (ha | hb)
    · exact closed_root W ha
    · exact closed_leaves W hb false

theorem uniform_iff (W r : Port k → Bool) :
    (∀ s, Agreement W r s) ↔ ∀ i, W (b i) = true := by
  constructor
  · intro h
    exact needs_leaves W ((safe_quotient_iff (star k) W r true).mp (h true))
  · exact fun h s => (safe_quotient_iff (star k) W r s).mpr (closed_leaves W h s)

/-- Count each of the 1 + 2k distinct names exactly once. -/
def count (W : Port k → Bool) : Nat :=
  (W a).toNat + ((List.finRange k).filter (fun i => W (b i))).length +
                ((List.finRange k).filter (fun i => W (c i))).length

def up : Port k → Bool | a => true | _ => false
def down : Port k → Bool | b _ => true | _ => false

theorem lower (W r : Port k → Bool) (hk : 0 < k) :
    (Agreement W r false → 1 ≤ count W) ∧
    ((∀ s, Agreement W r s) → k ≤ count W) := by
  have many (h : ∀ i, W (b i) = true) : k ≤ count W := by
    have eq : (List.finRange k).filter (fun i => W (b i)) = List.finRange k :=
      List.filter_eq_self.mpr fun i _ => h i
    unfold count
    rw [eq, List.length_finRange]
    omega
  rw [fixed_iff,uniform_iff]
  refine ⟨?_,many⟩
  rintro (h|h)
  · unfold count
    rw [h]
    simp
    omega
  · exact Nat.le_trans hk (many h)

theorem one_bit_gap (hk : 0 < k) (r : Port k → Bool) :
    (Agreement up r false ∧ count (up (k := k)) = 1) ∧
    ((∀ s, Agreement down r s) ∧ count (down (k := k)) = k) ∧
    ∀ W, (Agreement W r false → 1 ≤ count W) ∧
          ((∀ s, Agreement W r s) → k ≤ count W) := by
  refine ⟨⟨(fixed_iff _ _).mpr (.inl rfl),?_⟩,
    ⟨(uniform_iff _ _).mpr (fun _ => rfl),?_⟩,fun W => lower W r hk⟩
  · simp [count,up,List.filter_eq_nil_iff.mpr (show ∀ i ∈ List.finRange k, (fun _ => false) i ≠ true from by simp)]
  · simp [count,down,List.filter_eq_nil_iff.mpr (show ∀ i ∈ List.finRange k, (fun _ => false) i ≠ true from by simp),List.filter_eq_self.mpr (show ∀ i ∈ List.finRange k, (fun _ => true) i = true from by simp)]

#print axioms reset
#print axioms one_bit_gap
end PriorArt.OneBitGap
