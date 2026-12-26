import Std

/-! Token-flow accounting, independent of geometric height and time.
The executable companion checks the local balance on the actual room model. -/
namespace UMC.SeamTraffic

structure Crossing where
  arrivals : Nat
  departures : Nat
  after : Nat

def Balanced (before : Nat) (e : Crossing) : Prop :=
  before + e.arrivals = e.after + e.departures

inductive Flow : Nat → List Crossing → Nat → Prop
  | nil (q : Nat) : Flow q [] q
  | cons {before after : Nat} {e : Crossing} {tail : List Crossing}
      (localBalance : Balanced before e)
      (rest : Flow e.after tail after) : Flow before (e :: tail) after

def arrivals (xs : List Crossing) : Nat :=
  (xs.map Crossing.arrivals).sum

def departures (xs : List Crossing) : Nat :=
  (xs.map Crossing.departures).sum

theorem conservation {q r : Nat} {xs : List Crossing}
    (h : Flow q xs r) : q + arrivals xs = r + departures xs := by
  induction h with
  | nil => simp [arrivals, departures]
  | cons localBalance _ ih =>
    simp [arrivals, departures, List.sum_cons] at ih ⊢
    unfold Balanced at localBalance
    omega

def parked (pending : Bool) : Nat := if pending then 0 else 1

/-- Account for the resident helper at both boundaries, including a delayed
return. No debt reset is imposed on a first-exit boundary. -/
theorem call_account {xs : List Crossing} {p q : Bool} {blind : Nat}
    (flow : Flow (parked p) xs (parked q))
    (released : departures xs = 4 * blind) :
    arrivals xs + (if q then 1 else 0) =
      4 * blind + (if p then 1 else 0) := by
  have h := conservation flow
  rw [released] at h
  cases p <;> cases q <;> simp [parked] at h ⊢ <;> omega

/-- At settled boundaries either seam carries exactly four tokens per
blind request, not two release events. -/
theorem settled_equal {xs : List Crossing} {blind : Nat}
    (flow : Flow (parked false) xs (parked false))
    (released : departures xs = 4 * blind) :
    arrivals xs = departures xs := by
  have h := call_account flow released
  simp at h
  omega

#print axioms conservation
#print axioms call_account
#print axioms settled_equal

end UMC.SeamTraffic
