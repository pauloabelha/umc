import TreeRAMCapacity

namespace PriorArt.TreeRAMCapacity

/-- Enumerate the unit lattice cells in a cube of n positions per axis.
A path of at most D unit-neighbor segments from a common root necessarily
lies in a cube with n=2D+1; this is a geometric *transport* constraint, not
a claim about logical switch count or the number of lifts. -/
abbrev CubeCell (n : Nat) := Fin n × Fin n × Fin n
def lineCells (n : Nat) : List (Fin n) := List.ofFn id
def cubeCells (n : Nat) : List (CubeCell n) :=
  (lineCells n).flatMap fun x => (lineCells n).flatMap fun y =>
    (lineCells n).map fun z => (x,y,z)

private theorem sum_constant {α : Type} (xs : List α) (v : Nat) :
    (xs.map (fun _ => v)).sum = xs.length * v := by
  induction xs with
  | nil => simp
  | cons a xs ih =>
    simp only [List.map_cons,List.sum_cons,List.length_cons,ih,Nat.succ_mul]
    omega

theorem cube_length (n : Nat) : (cubeCells n).length = n^3 := by
  simp only [cubeCells,List.length_flatMap,List.length_map,lineCells,List.length_ofFn,
    sum_constant,Nat.pow_succ,Nat.pow_zero,Nat.one_mul,Nat.mul_assoc]

theorem cube_covered (n : Nat) (p : CubeCell n) : p ∈ cubeCells n := by
  rcases p with ⟨x,y,z⟩
  unfold cubeCells
  apply List.mem_flatMap.mpr
  refine ⟨x,List.mem_ofFn.mpr ⟨x,rfl⟩,?_⟩
  apply List.mem_flatMap.mpr
  refine ⟨y,List.mem_ofFn.mpr ⟨y,rfl⟩,?_⟩
  apply List.mem_map.mpr
  exact ⟨z,List.mem_ofFn.mpr ⟨z,rfl⟩,rfl⟩

/-- In a layout whose distinct words have distinct designated cells and
are all reached within radius D of one root, at least 2^k distinct cells
must fit in the cube. The decoder expresses the distinct-cell
assumption. This is compatible with logarithmic logical switch count
while passive rail travel grows much faster. -/
theorem transport_cube_bound (k D : Nat)
    (cell : Fin (2^k) → CubeCell (2*D+1))
    (identify : CubeCell (2*D+1) → Fin (2^k))
    (unique : ∀ w, identify (cell w) = w) :
    2^k ≤ (2*D+1)^3 := by
  have b := cut_capacity cell identify unique (cubeCells (2*D+1))
    (fun _ => cube_covered _ _)
  rwa [cube_length] at b

/-- A wide single-departure interface requires an exponential number of
distinct possible return outlets. A serial binary transcript instead
requires at least w binary decisions, if no other carrier conveys
information. Neither theorem estimates physical rail distance. -/
theorem single_departure_width (w outputs : Nat)
    (cut : Fin (2^w) → Fin outputs)
    (decode : Fin outputs → Fin (2^w))
    (correct : ∀ v, decode (cut v) = v) : 2^w ≤ outputs := by
  have b := cut_capacity cut decode correct (List.ofFn fun i : Fin outputs => i)
    (fun v => List.mem_ofFn.mpr ⟨cut v,rfl⟩)
  simpa using b

theorem binary_departures_lower_bound (w m : Nat)
    (transcript : Fin (2^w) → Fin (2^m))
    (decode : Fin (2^m) → Fin (2^w))
    (correct : ∀ v, decode (transcript v) = v) : w ≤ m :=
  retained_binary_lower_bound w m transcript decode correct

#print axioms cube_length
#print axioms transport_cube_bound
#print axioms single_departure_width
#print axioms binary_departures_lower_bound
end PriorArt.TreeRAMCapacity
