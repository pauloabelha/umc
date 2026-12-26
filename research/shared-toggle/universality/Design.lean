import Dispatch
import OrdinaryTape

/-!
# A direct compiler

The marble forgets its caller at the central switch, so we leave a
temporary mark before it gets there. The lane taken by the returning
marble identifies the old bit. The first marked site identifies the caller.

Each state has two callers. The even one performs the instruction. The odd
one reverses the first flip if its value is unwanted. In the odd case
the new observation is the complement of the original one. Thus a
correction needs no copy of the old symbol and no separate read circuit.
-/

open FixedNeighbor FixedNeighbor.SignedReplay
open Cocke.Ordinary (Config)
namespace Direct
variable {n : Nat}

/-- Caller number 2q reads. Caller 2q+1 makes a correction. -/
def slot (q : Fin n) (again : Bool) : Fin (2*n) :=
  ⟨2*q.val + again.toNat, by cases again <;> simp only [Bool.toNat_true, Bool.toNat_false] <;> omega⟩

def owner (i : Fin (2*n)) : Fin n := ⟨i.val / 2, by omega⟩

@[simp] theorem owner_slot (q : Fin n) (b : Bool) : owner (slot q b) = q := by
  apply Fin.ext
  cases b <;> simp only [owner, slot, Bool.toNat_true, Bool.toNat_false] <;> omega

def inlet (c : Config n) := entry c.head (slot c.state false)
def sink (c : Config n) : Site (2*n) := .terminal (some (c.head, c.state.val))

/-- None is the source halt and preserves the tape. -/
def desired (b : Bool) (a : Option (Cocke.Action n)) : Bool :=
  match a with
  | none => b
  | some act => act.write

def destination (x : Int) (q : Fin n) (act : Option (Cocke.Action n)) : Site (2*n) :=
  match act with
  | none => .terminal (some (x, q.val))
  | some a => entry (x + if a.left then -1 else 1) (slot a.next false)

/-- This function is a wiring diagram. The only arguments to each edge
    lookup are its fixed address, marker index and physical outlet. -/
def route (M : Cocke.Machine n) : Return (2*n) := fun x i j =>
  let q := owner i
  if i.val % 2 = 1 then destination x q (M q (!j))
  else if desired j (M q j) = !j then destination x q (M q j)
  else entry x (slot q true)

def board (M : Cocke.Machine n) := circuit (route M)

theorem first_route (M : Cocke.Machine n) (x : Int) (q : Fin n) (j : Bool) :
    route M x (slot q false) j =
    if desired j (M q j) = !j then destination x q (M q j)
    else entry x (slot q true) := by
  have even : (slot q false).val % 2 ≠ 1 := by simp only [slot, Bool.toNat_false]; omega
  simp only [route, owner_slot, if_neg even]

theorem second_route (M : Cocke.Machine n) (x : Int) (q : Fin n) (j : Bool) :
    route M x (slot q true) (!j) = destination x q (M q j) := by
  have odd : (slot q true).val % 2 = 1 := by simp only [slot, Bool.toNat_true]; omega
  simp only [route, owner_slot, if_pos odd, Bool.not_not]

def update (t : Int → Bool) (x : Int) (v : Bool) : Int → Bool :=
  fun y => if y = x then v else t y

private theorem double (t : Int → Bool) (x : Int) :
    flip (flip t x) x = update t x (t x) := by
  funext y
  by_cases e : y = x <;> simp [e, flip, update]

/-- If the instruction changes the bit, one traversal suffices. Writing
    the original bit, including on halt, takes exactly two traversals. -/
def visits (M : Cocke.Machine n) (q : Fin n) (b : Bool) : Nat :=
  if desired b (M q b) = !b then 25 + 20*q.val else 60 + 40*q.val

def bound (n : Nat) := 20 + 40*n

theorem cost (M : Cocke.Machine n) (q : Fin n) (b : Bool) :
    0 < visits M q b ∧ visits M q b ≤ bound n := by
  have bounds : (0 < 25 + 20*q.val ∧ 25 + 20*q.val ≤ 20 + 40*n) ∧
      (0 < 60 + 40*q.val ∧ 60 + 40*q.val ≤ 20 + 40*n) := by
    constructor <;> constructor <;> omega
  unfold visits
  split
  · exact bounds.1
  · exact bounds.2

theorem instruction_exact (M : Cocke.Machine n) (x : Int) (q : Fin n) (t : Int → Bool) :
    Steps (board M) (visits M q (t x)) (entry x (slot q false)) (memory t)
      (destination x q (M q (t x))) (memory (update t x (desired (t x) (M q (t x))))) := by
  have first := call_exact (route M) x (slot q false) t
  rw [first_route] at first
  unfold visits
  split
  · rename_i same
    rw [if_pos same] at first
    rw [same, show 25 + 20*q.val = 25 + 10*(slot q false).val by
      simp only [slot, Bool.toNat_false]; omega]
    exact first
  · rename_i diff
    rw [if_neg diff] at first
    have keep : desired (t x) (M q (t x)) = t x := by
      generalize desired (t x) (M q (t x)) = b at diff ⊢
      cases b <;> cases e : t x <;> simp_all only [Bool.not_false, Bool.not_true,
        Bool.false_eq_true, Bool.true_eq_false, not_true_eq_false, not_false_eq_true]
    have last := call_exact (route M) x (slot q true) (flip t x)
    rw [show flip t x x = !(t x) from if_pos rfl, second_route, double] at last
    rw [keep, show 60 + 40*q.val =
      25 + 10*(slot q false).val + (25 + 10*(slot q true).val) by
        simp only [slot, Bool.toNat_false, Bool.toNat_true]; omega]
    exact first.append last

theorem transaction (M : Cocke.Machine n) (x : Int) (q : Fin n) (t : Int → Bool) :
    ∃ k, 0 < k ∧ k ≤ bound n ∧ Steps (board M) k
      (entry x (slot q false)) (memory t)
      (destination x q (M q (t x))) (memory (update t x (desired (t x) (M q (t x))))) :=
  ⟨_, (cost M q (t x)).1, (cost M q (t x)).2, instruction_exact M x q t⟩

#print axioms instruction_exact
#print axioms cost
#print axioms transaction
end Direct
