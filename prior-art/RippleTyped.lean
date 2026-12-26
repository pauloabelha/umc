import FlatImport
import RippleMeter

namespace PriorArt.RippleTyped
open Certificate Common RippleSeries RippleWord FlatImport TypedElaboration

theorem exitCount (n : Nat) : (blueprint n).exitCount = 3 := by
  induction n with
  | zero => rfl
  | succ n ih => exact ih

theorem cellValid : validSL RippleBitBlueprint.circuit = true := by decide

theorem pos_extend (p : Position) (n m o : Nat)
    (h : typedPosValid n o p = true) :
    typedPosValid (n+m) o p = true := by
  cases p with
  | exit _ => exact h
  | inlet s p =>
    simp only [typedPosValid,Bool.and_eq_true,decide_eq_true_eq] at h ⊢
    exact ⟨by omega,h.2⟩

theorem wordEntry_valid (n : Nat) (c : Bool) :
    typedPosValid (34*n) 3 (entry n c) = true := by
  cases n with
  | zero => cases c <;> decide
  | succ n =>
    cases c <;> simp [entry,shiftPos,RippleBitBlueprint.entry,typedPosValid] <;> omega

theorem wordConnect_valid (n e : Nat) :
    typedPosValid (34*n+34) 3 (connect n e) = true := by
  unfold connect
  by_cases h : e < 2
  · rw [if_pos h]
    exact pos_extend _ (34*n) 34 3 (wordEntry_valid n (e == 1))
  · rw [if_neg h]
    rfl

theorem cellShift_valid (n : Nat) (p : Position)
    (h : typedPosValid 34 3 p = true) :
    typedPosValid (34*n+34) 3 (shiftPos (34*n) (connect n) p) = true := by
  cases p with
  | exit e => exact wordConnect_valid n e
  | inlet i j =>
    simp only [shiftPos,typedPosValid,Bool.and_eq_true,decide_eq_true_eq] at h ⊢
    exact ⟨by omega,h.2⟩

theorem valid_word (n : Nat) : validSL (blueprint n) = true := by
  induction n with
  | zero => rfl
  | succ n ih =>
    open Classical in
    simp only [validSL,List.all_eq_true] at ih
    change (blueprint (n+1)).sites.all _ = true
    apply List.all_eq_true.mpr
    intro s mem
    rw [blueprint,attach] at mem
    change s ∈ (blueprint n).sites ++ RippleBitBlueprint.circuit.sites.map
      (shifted (blueprint n).sites.length (connect n)) at mem
    rw [blueprint_count] at mem
    rw [List.mem_append] at mem
    rcases mem with high | low
    · have hh := ih s high
      simp only [Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq,List.all_eq_true] at hh ⊢
      refine ⟨hh.1,?_⟩
      intro p hp
      rw [blueprint_count,exitCount]
      have h := hh.2 p hp
      rw [blueprint_count,exitCount] at h
      have expand := pos_extend p (34*n) 34 3 h
      simpa [Nat.mul_succ] using expand
    · obtain ⟨orig,memorig,rfl⟩ := List.mem_map.mp low
      have h := List.all_eq_true.mp cellValid orig memorig
      simp only [Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq,List.all_eq_true] at h
      simp only [shifted,List.length_map,Bool.and_eq_true,decide_eq_true_eq,
        beq_iff_eq,List.all_eq_true]
      refine ⟨h.1,?_⟩
      intro p hp
      obtain ⟨x,hx,rfl⟩ := List.mem_map.mp hp
      have v := h.2 x hx
      change typedPosValid 34 3 x = true at v
      rw [blueprint_count,exitCount,Nat.mul_succ]
      exact cellShift_valid n x v

/-- The original generator now sits in Gate 0's verified typed importer,
    so all three actual outlet destinations of every leaf and all initial
    instance IDs survive elaboration unchanged. -/
def typed (n : Nat) : Blueprint (2*(blueprint (n+1)).sites.length) (blueprint (n+1)).exitCount :=
  importValid (blueprint (n+1)) (by simp) (valid_word (n+1))

theorem typed_exact (n : Nat) : flatten (typed n) = blueprint (n+1) :=
  flatten_import _ _ _

theorem typed_first (n : Nat) (a b : Operand) (c : Bool) :
    FirstExit (advance (flatten (typed n))) (fun q => ready q = true)
      ⟨entry (n+1) c, load (n+1) a b⟩
      ⟨.exit (finalCarry (n+1) a b c).toNat, load (n+1) a (sumOperand (n+1) a b c)⟩
      (wordCost (n+1) a b c) := by
  rw [typed_exact]
  exact word_first n a b c

def portIndex (n : Nat) (p : Fin 2) : Fin (2*(blueprint (n+1)).sites.length) :=
  ⟨68*n+(if p.val = 0 then 21 else 33),by
    rw [blueprint_count]
    split <;> omega⟩

/-- Restrict the component's public ingress to its two carry rails; the
    internal leaf ports are not a second externally callable interface. -/
def typedBlock (n : Nat) : Blueprint 2 (blueprint (n+1)).exitCount :=
  .wrap (typed n) (portIndex n) Sum.inr

theorem typed_block_exact (n : Nat) : flatten (typedBlock n) = blueprint (n+1) := by
  have h : flatten (typedBlock n) = flatten (typed n) := by
    unfold flatten
    congr 1
    apply List.ext_getElem
    · simp [typedBlock,count]
    · intro i h₁ h₂
      rw [List.getElem_ofFn,List.getElem_ofFn]
      unfold flatSite
      congr 1
      apply List.ext_getElem
      · rfl
      · intro p hp₁ hp₂
        rw [List.getElem_ofFn,List.getElem_ofFn]
        simp only [typedBlock,destination]
        cases destination (typed n) ⟨i,by simpa using h₂⟩ ⟨p,by simpa using hp₂⟩ <;> rfl
  exact h.trans (typed_exact n)

theorem typed_entry_exact (n : Nat) (p : Fin 2) :
    encodeEntry (enter (typedBlock n) p) = entry (n+1) (p.val == 1) := by
  let v := portIndex n p
  have x := (balancedExpose (blueprint (n+1)).sites.length (by simp)).input_eq v
  change Position.inlet
    (enter (typed n) v).1.val (enter (typed n) v).2.val = _
  change (enter (typed n) v).1.val = v.val/2 ∧ (enter (typed n) v).2.val = v.val%2 at x
  rw [x.1,x.2]
  have hp := p.isLt
  by_cases z : p.val = 0
  · simp [entry,shiftPos,RippleBitBlueprint.entry,v,portIndex,z]
    omega
  · have z' : p.val = 1 := by omega
    simp [entry,shiftPos,RippleBitBlueprint.entry,v,portIndex,z']
    omega

theorem typed_block_first (n : Nat) (a b : Operand) (p : Fin 2) :
    FirstExit (advance (flatten (typedBlock n))) (fun q => ready q = true)
      ⟨encodeEntry (enter (typedBlock n) p), load (n+1) a b⟩
      ⟨.exit (finalCarry (n+1) a b (p.val == 1)).toNat,
        load (n+1) a (sumOperand (n+1) a b (p.val == 1))⟩
      (wordCost (n+1) a b (p.val == 1)) := by
  rw [typed_block_exact,typed_entry_exact]
  exact word_first n a b (p.val == 1)

#print axioms valid_word
#print axioms typed_exact
#print axioms typed_first
#print axioms typed_block_exact
#print axioms typed_entry_exact
#print axioms typed_block_first
end PriorArt.RippleTyped
