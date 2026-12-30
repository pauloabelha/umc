import BinaryMachine

/-! Ordinary two-way binary tape, with an explicit finite run relation. -/
namespace Cocke.Ordinary

variable {n : Nat}

structure Config (n : Nat) where
  state : Fin n
  head : Int
  tape : Int → Bool

/-- A finite radius around the initial head covers all nonblank symbols. -/
def Bounded (t : Config n) (r : Nat) : Prop :=
  ∀ j : Int, j < t.head - (r : Int) ∨ t.head + (r : Int) < j → t.tape j = false

def step (t : Config n) (a : Action n) : Config n where
  state := a.next
  head := t.head + (if a.left then -1 else 1)
  tape := fun j => if j = t.head then a.write else t.tape j

inductive Run (M : Machine n) : Nat → Config n → Config n → Prop where
  | nil (t) : Run M 0 t t
  | more {t u : Config n} {a : Action n} {k : Nat}
      (h : M t.state (t.tape t.head) = some a) (rest : Run M k (step t a) u) :
      Run M (k+1) t u

end Cocke.Ordinary
