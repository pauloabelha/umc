import Neighbor
import Check

namespace FixedNeighbor

theorem minsky_inlet_inside (q : Nat) (hq : q < 7) : inlets[q]! < 3332 := by
  have h : q = 0 ∨ q = 1 ∨ q = 2 ∨ q = 3 ∨ q = 4 ∨ q = 5 ∨ q = 6 := by omega
  rcases h with rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> decide +kernel

/-- The oracle row is a specification only; the returned trace uses fixed
    wires. Its endpoint has not executed its own step yet. -/
theorem minsky_cell_frame [DecidableEq Cell]
    (wire : Wire Cell Terminal) (links : Cell → Nat → Pos Cell Terminal)
    (c : Cell) (n : Nat) (hn : n < 28) (s : Store Cell)
    (hw : ∀ i o, wire c i o = compile wires links c i o)
    (ready : s c = initial[n % 4]!) :
    let (dest,new) := oracle[n]!
    ∃ k ≤ 1500, 0 < k ∧ ∃ s',
      Within wire c k (.inlet c inlets[n / 4]!) s (links c (3332+dest)) s' ∧
      s' c = initial[new]! ∧ (∀ d, d ≠ c → s' d = s d) := by
  have hi : inlets[n / 4]! < 3332 := minsky_inlet_inside _ (by omega)
  have rr := cellContract n hn
  obtain ⟨dest,new,hov⟩ : ∃ d z, oracle[n]! = (d,z) := ⟨_,_,rfl⟩
  rw [hov] at rr ⊢
  simp only at rr ⊢
  have run : execute wires 1500 inlets[n / 4]! (s c) =
      some (3332+dest, initial[new]!) := by rw [ready]; exact rr
  obtain ⟨_,k,hk,hpos,walk⟩ := first_exit_substitution wire wires links c hw
    1500 inlets[n / 4]! (3332+dest) s initial[new]! run
  rw [show resolve links c inlets[n / 4]! = .inlet c inlets[n / 4]! by simp [resolve,hi]] at walk
  refine ⟨k,hk,Nat.pos_of_ne_zero (fun hz => Nat.not_le.mpr hi (hpos hz)),replace s c initial[new]!,walk,by simp,?_⟩
  intro d hd
  simp [hd]

#print axioms minsky_inlet_inside
#print axioms minsky_cell_frame
end FixedNeighbor
