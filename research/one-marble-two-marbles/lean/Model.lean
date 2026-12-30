import BatchCuts
namespace Strip
open BatchCuts
abbrev Lane (w : Nat) := Fin w
abbrev Site (w : Nat) := Nat × Lane w

inductive Port (w : Nat) where
  | stop
  | left (j : Lane w)
  | here (j : Lane w)
  | right (j : Lane w)
deriving DecidableEq, Repr

structure Device (w : Nat) where
  extra : Nat
  first : Port w
  rest : List (Port w)

structure Board (w : Nat) where
  head : Lane w → Device w
  body : Lane w → Device w
  start : Lane w → Nat

variable {w : Nat}
def Device.load (D : Device w) := D.extra + 1
def Device.period (D : Device w) := D.rest.length + 1
def Device.out (D : Device w) (i : Nat) : Port w :=
  (D.first :: D.rest)[i % D.period]'(by simp [Device.period]; exact Nat.mod_lt _ (by omega))
def dev (B : Board w) (v : Site w) := if v.1 = 0 then B.head v.2 else B.body v.2
def land (n : Nat) : Port w → Option (Site w)
  | .stop => none
  | .here j => some (n,j)
  | .right j => some (n+1,j)
  | .left j => if n = 0 then none else some (n-1,j)
def dest (B : Board w) (u : Site w) (i : Nat) := land u.1 ((dev B u).out i)
def row (w d : Nat) : List (Site w) := (List.finRange w).map (fun j => (d,j))
def preds (v : Site w) :=
  (row w v.1 ++ row w (v.1+1)) ++ if v.1 = 0 then [] else row w (v.1-1)
def net (B : Board w) : Network (Site w) where
  load v := (dev B v).load
  pred := preds
  mass u v i := if dest B u i = some v then (dev B u).load else 0
def init (B : Board w) (v : Site w) : Nat := if v.1 = 0 then B.start v.2 else 0
def flux (B : Board w) (W : List (Site w)) (k : Nat) (j : Lane w) :=
  fromSites (net B) (count W) (k+1,j) (row w k)
end Strip
