import Arcs.A00
import Arcs.A01
import Arcs.A02
import Arcs.A03
import Arcs.A04
import Arcs.A05
import Arcs.A06
import Arcs.A07
import Arcs.A08
import Arcs.A09
import Arcs.A10
import Arcs.A11
import Arcs.A12
import Arcs.A13
import Arcs.A14
import Arcs.A15
import Arcs.A16
import Arcs.A17
import Arcs.A18
import Arcs.A19
import Arcs.A20
import Arcs.A21
import Arcs.A22
import Arcs.A23
import Arcs.A24
import Arcs.A25
import Arcs.A26
import Arcs.A27
theorem allArcs (n : Nat) (hn : n < 28) : checkArc n = true := by
  have h : n = 0 ∨ n = 1 ∨ n = 2 ∨ n = 3 ∨ n = 4 ∨ n = 5 ∨ n = 6 ∨ n = 7 ∨ n = 8 ∨ n = 9 ∨ n = 10 ∨ n = 11 ∨ n = 12 ∨ n = 13 ∨ n = 14 ∨ n = 15 ∨ n = 16 ∨ n = 17 ∨ n = 18 ∨ n = 19 ∨ n = 20 ∨ n = 21 ∨ n = 22 ∨ n = 23 ∨ n = 24 ∨ n = 25 ∨ n = 26 ∨ n = 27 := by omega
  rcases h with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
  · exact arc0
  · exact arc1
  · exact arc2
  · exact arc3
  · exact arc4
  · exact arc5
  · exact arc6
  · exact arc7
  · exact arc8
  · exact arc9
  · exact arc10
  · exact arc11
  · exact arc12
  · exact arc13
  · exact arc14
  · exact arc15
  · exact arc16
  · exact arc17
  · exact arc18
  · exact arc19
  · exact arc20
  · exact arc21
  · exact arc22
  · exact arc23
  · exact arc24
  · exact arc25
  · exact arc26
  · exact arc27
#print axioms allArcs

theorem bitEq_sound {a b : Tree Bool} (h : a.bitEq b = true) : a = b := by
  induction a generalizing b with
  | leaf a =>
    cases b with
    | leaf b => simpa [Tree.bitEq] using h
    | node l r => simp [Tree.bitEq] at h
  | node l r il ir =>
    cases b with
    | leaf b => simp [Tree.bitEq] at h
    | node u v =>
      simp only [Tree.bitEq, Bool.and_eq_true] at h
      rw [il h.1, ir h.2]

theorem cellContract (n : Nat) (hn : n < 28) :
    let (dest,new) := oracle[n]!
    execute wires 1500 inlets[n/4]! initial[n%4]! = some (3332+dest, initial[new]!) := by
  have ok : checkArc n = true :=
    allArcs n hn
  dsimp only [checkArc] at ok ⊢
  cases h : execute wires 1500 inlets[n/4]! initial[n%4]! with
  | none => simp [h] at ok
  | some pair =>
    rcases pair with ⟨p,t⟩
    simp only [h, Bool.and_eq_true, beq_iff_eq] at ok
    exact congrArg some (Prod.ext ok.1 (bitEq_sound ok.2))

#print axioms cellContract
