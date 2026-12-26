import Design

/-!
# Direct compilation, with the tape in place

No tag system or universal table intervenes. Each rule of a binary machine
chooses two static destinations per caller, and each cell uses the same
finite diagram. The theorem is about a family indexed by the source table.
A returned answer includes the absolute head coordinate.
-/
open FixedNeighbor FixedNeighbor.SignedReplay
open Cocke.Ordinary (Config Run)
namespace Direct
variable {n : Nat} (M : Cocke.Machine n)

def inspect (s : Store (Cell (2*n))) (x : Int) : Bool := (s (x,none)).read 1024 0

/-- One central bit per tape address suffices to read the entire output. -/
theorem inspect_memory (t : Int → Bool) : inspect (n := n) (memory t) = t := by
  funext x
  rfl

/-- The only instruction changing a cell is the one scanning that cell. -/
theorem one {c : Config n} {a : Cocke.Action n} (act : M c.state (c.tape c.head) = some a) :
    ∃ k, 0 < k ∧ k ≤ bound n ∧ Steps (board M) k (inlet c) (memory c.tape)
      (inlet (Cocke.Ordinary.step c a)) (memory (Cocke.Ordinary.step c a).tape) := by
  have p := transaction M c.head c.state c.tape
  rw [act] at p
  exact p

/-- A halt is a read followed by its inverse. It does not destroy the
    symbol beneath the head. -/
theorem last {c : Config n} (act : M c.state (c.tape c.head) = none) :
    ∃ k, 0 < k ∧ k ≤ bound n ∧ Steps (board M) k (inlet c) (memory c.tape)
      (sink c) (memory c.tape) := by
  have p := transaction M c.head c.state c.tape
  rw [act, desired, show update c.tape c.head (c.tape c.head) = c.tape by
    funext y; by_cases h : y = c.head <;> simp [update, h]] at p
  exact p

theorem simulate {c f : Config n} {j : Nat} (p : Run M j c f) :
    ∃ k, j ≤ k ∧ k ≤ bound n * j ∧
      Steps (board M) k (inlet c) (memory c.tape) (inlet f) (memory f.tape) := by
  induction p with
  | nil => exact ⟨0, Nat.le_refl _, Nat.zero_le _, .nil _ _⟩
  | more act _ ih =>
    obtain ⟨k, lo, hi, first⟩ := one M act
    obtain ⟨l, a, b, tail⟩ := ih
    rw [Nat.mul_succ]
    exact ⟨k+l, by omega, by omega, first.append tail⟩

theorem stop {c f : Config n} {j : Nat} (p : Run M j c f)
    (act : M f.state (f.tape f.head) = none) :
    ∃ k, j+1 ≤ k ∧ k ≤ bound n * (j+1) ∧
      Steps (board M) k (inlet c) (memory c.tape) (sink f) (memory f.tape) := by
  obtain ⟨k, lo, hi, path⟩ := simulate M p
  obtain ⟨l, a, b, tail⟩ := last M act
  rw [Nat.mul_succ]
  exact ⟨k+l, by omega, by omega, path.append tail⟩

/-- Every terminal path is accounted for, including any proposed path
    to the invalid sink. The equation for z excludes that possibility. -/
theorem reflect {c : Config n} {k : Nat} {z : Option (Int × Nat)} {s : Store (Cell (2*n))}
    (path : Steps (board M) k (inlet c) (memory c.tape) (.terminal z) s) :
    ∃ j f, Run M j c f ∧ M f.state (f.tape f.head) = none ∧
      z = some (f.head, f.state.val) ∧ s = memory f.tape := by
  induction k using Nat.strongRecOn generalizing c with
  | ind k ih =>
    cases act : M c.state (c.tape c.head) with
    | none =>
      obtain ⟨l, _, _, first⟩ := last M act
      obtain ⟨_, _, tail⟩ := first.factor_terminal path
      obtain ⟨_, hz, hs⟩ := tail.terminal_only
      exact ⟨0, c, .nil _, act, hz.symm, hs.symm⟩
    | some a =>
      obtain ⟨l, pos, _, first⟩ := one M act
      obtain ⟨m, eq, tail⟩ := first.factor_terminal path
      obtain ⟨j, f, p, halt, hz, hs⟩ := ih m (by omega) tail
      exact ⟨j+1, f, .more act p, halt, hz, hs⟩

/-- Exact raw terminal relation: no rejected decode or invalid sink can
    conceal a halt. The complete final store, including every marker, is fixed. -/
theorem terminal_exact (c : Config n) (z : Option (Int × Nat))
    (s : Store (Cell (2*n))) :
    (∃ k, Steps (board M) k (inlet c) (memory c.tape) (.terminal z) s) ↔
    ∃ j f, Run M j c f ∧ M f.state (f.tape f.head) = none ∧
      z = some (f.head, f.state.val) ∧ s = memory f.tape := by
  constructor
  · rintro ⟨_, path⟩
    exact reflect M path
  · rintro ⟨_, f, path, halt, rfl, rfl⟩
    obtain ⟨k, _, _, walk⟩ := stop M path halt
    exact ⟨k, walk⟩

/-- Input and output are observed independently of the source semantics. -/
def observed (c f : Config n) : Prop :=
  ∃ k s, Steps (board M) k (inlet c) (memory c.tape) (sink f) s ∧ inspect s = f.tape

theorem universal (c f : Config n) :
    (∃ j, Run M j c f ∧ M f.state (f.tape f.head) = none) ↔ observed M c f := by
  constructor
  · rintro ⟨_,p,h⟩
    obtain ⟨k,_,_,path⟩ := stop M p h
    exact ⟨k,_,path,inspect_memory _⟩
  · rintro ⟨_,s,path,eq⟩
    obtain ⟨j, u, p, h, e, rfl⟩ := reflect M path
    rw [inspect_memory] at eq
    obtain ⟨head,state⟩ := Prod.mk.inj (Option.some.inj e)
    have same : f = u := by
      cases f; cases u
      have st := Fin.ext state
      simp only [Cocke.Ordinary.Config.mk.injEq]
      exact ⟨st, head, eq.symm⟩
    rw [same]
    exact ⟨j,p,h⟩

private theorem shorter {k : Nat} {p q : Site (2*n)} {s t : Store (Cell (2*n))}
    (path : Steps (board M) k p s q t) {j : Nat} (le : j ≤ k) :
    ∃ v u, Steps (board M) j p s v u := by
  induction path generalizing j with
  | nil => cases Nat.eq_zero_of_le_zero le; exact ⟨_,_,.nil _ _⟩
  | more act _ ih =>
    cases j with
    | zero => exact ⟨_,_,.nil _ _⟩
    | succ j =>
      obtain ⟨_,_,tail⟩ := ih (Nat.le_of_succ_le_succ le)
      exact ⟨_,_,.more act tail⟩

theorem divergence (c : Config n) :
    (¬ ∃ j f, Run M j c f ∧ M f.state (f.tape f.head) = none) ↔
    ∀ k, ∃ p s, Steps (board M) k (inlet c) (memory c.tape) p s := by
  constructor
  · intro live k
    have prog (j : Nat) : ∃ f, Run M j c f := by
      induction j generalizing c with
      | zero => exact ⟨_,.nil _⟩
      | succ j ih =>
        cases act : M c.state (c.tape c.head) with
        | none => exact (live ⟨0,_,.nil _,act⟩).elim
        | some a =>
          have next : ¬ ∃ i f, Run M i (Cocke.Ordinary.step c a) f ∧
              M f.state (f.tape f.head) = none := by
            rintro ⟨i, f, path, halt⟩
            exact live ⟨i+1,f,.more act path,halt⟩
          obtain ⟨f,path⟩ := ih _ next
          exact ⟨f,.more act path⟩
    obtain ⟨_,p⟩ := prog k
    obtain ⟨_,le,_,path⟩ := simulate M p
    exact shorter M path le
  · intro always
    rintro ⟨_,_,p,h⟩
    obtain ⟨k,_,_,path⟩ := stop M p h
    obtain ⟨_,_,long⟩ := always (k+1)
    obtain ⟨_,eq,_⟩ := long.factor_terminal path
    omega

#print axioms terminal_exact
#print axioms stop
#print axioms reflect
#print axioms universal
#print axioms divergence
end Direct
