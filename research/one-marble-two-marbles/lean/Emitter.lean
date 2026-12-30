import Binary
import Gates

/-! Join finite periodic emission tables to the binary dispatcher.
Each leaf value is a fixed output count. A copier tree emits this batch.
The construction works at the level of a single component, with its
outputs sent to external wires. -/
namespace Dispatch
open Production Dilate

inductive CopierTree where
  | exit
  | send
  | copy (left right : CopierTree)

def copies : Nat → CopierTree
  | 0 => .exit
  | 1 => .send
  | n+2 => .copy .send (copies (n+1))

def delivered : CopierTree → Nat
  | .exit => 0
  | .send => 1
  | .copy l r => delivered l + delivered r

theorem copies_exact (n : Nat) : delivered (copies n) = n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    cases n with
    | zero => rfl
    | succ n => rw [copies,delivered,ih,delivered,Nat.add_comm]

theorem outputs_succ (p : Nat) (out : Nat → CopierTree) (j n : Nat) :
    outputs p out j (n+1) = outputs p out j n ++ [out ((j+n)%p)] := by
  induction n generalizing j with
  | zero => rfl
  | succ n ih => rw [outputs,ih,outputs,List.cons_append,show j+1+n=j+(n+1) by omega]

private theorem append_sum (x y : List Nat) : (x++y).sum = x.sum + y.sum := by
  induction x with
  | nil => simp
  | cons a xs ih => simp [ih,Nat.add_assoc]

/-- Height k can be any height with enough leaves. -/
theorem tree_table {p k : Nat} (tab : Fin p → Nat) (pos : 0 < p) (size : p ≤ 2^k) :
    ∃ out : Nat → CopierTree, ∀ n, ∃ z ys,
      Runs p out n (tree k 0) ys (n+((n-1)/p)*(2^k-p)) z ∧
      (ys.map delivered).sum = accumulated p tab pos n := by
  let f := fun j : Nat => copies (tab ⟨j%p,Nat.mod_lt _ pos⟩)
  refine ⟨f,?_⟩
  intro n
  obtain ⟨z,run⟩ := expansion pos size f n
  refine ⟨z,_,run,?_⟩
  clear run z
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [outputs_succ, List.map_append, append_sum, ih, accumulated]
    simp [f,copies_exact]

theorem emitter {f : Nat → Nat} (h : Unary f) :
    ∃ p, 0 < p ∧ ∀ k, p ≤ 2^k → ∃ out : Nat → CopierTree, ∀ n, ∃ z ys,
      Runs p out n (tree k 0) ys (n+((n-1)/p)*(2^k-p)) z ∧
      (ys.map delivered).sum = f n := by
  obtain ⟨p,tab,positive,agrees⟩ := realise h
  refine ⟨p,positive,?_⟩
  intro k pk
  obtain ⟨out,proof⟩ := tree_table tab positive pk
  refine ⟨out,?_⟩
  intro n
  rw [← agrees n]
  exact proof n

#print axioms emitter
end Dispatch
