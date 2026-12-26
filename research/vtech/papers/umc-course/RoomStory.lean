import OneBarrel
open MarbleRelay.OneBarrel
def loc (who : Bool) : Place → String
  | .barrel => "B"
  | .sorter => "X"
  | .phase => if who then "H" else "C"
  | .mouth => "D"
  | .arm b => if b then "S1" else "S0"
  | .out i => s!"out{i}"
def pose (b : Bool) : Nat := if b then 0 else 1
def row (s : Room) : String :=
  s!"{loc false s.control},{loc true s.helper},{pose s.cPhase},{pose s.hPhase},{pose s.bit}"
def trace (helperFirst : Bool) (n : Nat) (s : Room) : List String :=
  row s :: match n with
  | 0 => []
  | n+1 => match tick s helperFirst with
    | none => []
    | some next => trace helperFirst n next
#eval trace false 12 (start true true .waiting)
#eval trace true 12 (start true true .waiting)
