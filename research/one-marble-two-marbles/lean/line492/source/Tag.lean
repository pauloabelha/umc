/-!
# Deterministic 2-tag systems

An ordinary step consumes two letters and appends the production of the first.
The distinguished stop letter has a placeholder production but no outgoing
step. In particular, a short word is never silently interpreted as a halt.
-/
namespace Cocke

structure Tag (α : Type) where
  letters : List α
  complete : ∀ a, a ∈ letters
  rule : α → List α
  nonempty : ∀ a, rule a ≠ []
  stop : α

variable {α : Type} {P : Tag α} {a : α} {u v w : List α} {k m : Nat}

/-- A trace counts actual pair deletions. -/
inductive Steps (P : Tag α) : Nat → List α → List α → Prop where
  | nil (w) : Steps P 0 w w
  | more {a b : α} {xs t : List α} {k : Nat} (live : a ≠ P.stop)
      (rest : Steps P k (xs ++ P.rule a) t) : Steps P (k+1) (a::b::xs) t

theorem Steps.trans (p : Steps P k u v) (q : Steps P m v w) : Steps P (k+m) u w := by
  induction p with
  | nil => simpa using q
  | more h _ ih => rw [Nat.succ_add]; exact .more h (ih q)

/-- Finite reachability, including an empty traversal. -/
def Runs (P : Tag α) (u v : List α) : Prop := ∃ k, Steps P k u v

theorem Runs.refl (w : List α) : Runs P w w := ⟨0, .nil _⟩

theorem Runs.one (h : a ≠ P.stop) (b : α) (xs : List α) :
    Runs P (a::b::xs) (xs ++ P.rule a) := ⟨1, .more h (.nil _)⟩

theorem Runs.trans (p : Runs P u v) (q : Runs P v w) : Runs P u w := by
  obtain ⟨_,hp⟩ := p
  obtain ⟨_,hq⟩ := q
  exact ⟨_,hp.trans hq⟩

/-- Repetition of a fixed (possibly ordered) pair. -/
def pairs (a b : α) : Nat → List α
  | 0 => []
  | n+1 => a :: b :: pairs a b n

/-- Pointwise duplication, used to protect the output through a final pass. -/
def paired (w : List α) : List α := w.flatMap fun a => [a,a]

end Cocke
