import Marbly8UniformBase

/-! Non-vacuity of the source domain, independently of the static
certificate. Every opcode and byte argument is admissible at every
instruction position. The witnesses contain no dynamic receipt. -/
namespace MarbleCore.Marbly8DomainWitness
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Uniform

def constantROM (op arg : Nat) : Array Word :=
  Array.replicate 16 ⟨op,arg⟩

def zeroReady (pc : Nat) : State :=
  ⟨some pc,0,0,0,0,Array.replicate 16 0,0,false⟩

theorem legal_witness (op arg pc : Nat)
    (ho : op<16) (ha : arg<256) (hp : pc<16) :
    Legal (constantROM op arg) (zeroReady pc) pc := by
  simp [Legal,constantROM,zeroReady,ho,ha,hp]

/-- All 16 × 256 × 16 legal instruction/argument/PC combinations are
genuinely represented in the domain, not only a named program. -/
theorem every_opcode_argument_pc (op arg pc : Nat)
    (ho : op<16) (ha : arg<256) (hp : pc<16) :
    ∃ rom s, Legal rom s pc ∧ rom[pc]! = ⟨op,arg⟩ := by
  refine ⟨constantROM op arg,zeroReady pc,legal_witness op arg pc ho ha hp,?_⟩
  have h : pc<(constantROM op arg).size := by simpa [constantROM] using hp
  rw [getElem!_pos (constantROM op arg) pc h]
  simp [constantROM]

/-- Wrong program width and out-of-range opcodes are not admitted. -/
theorem malformed_rom_rejected (pc : Nat) :
    ¬ Legal #[] (zeroReady pc) pc := by simp [Legal]

theorem invalid_opcode_rejected (pc : Nat) :
    ¬ Legal (constantROM 16 0) (zeroReady pc) pc := by
  simp [Legal,constantROM,zeroReady]

/-- The same last-slot source state distinguishes HALT from exhaustion. -/
theorem halt_is_not_capacity :
    outcome (step ⟨0,0⟩ (zeroReady 15)) = .halt ∧
    outcome (step ⟨2,0⟩ (zeroReady 15)) = .capacity := by exact ⟨rfl,rfl⟩

#print axioms legal_witness
#print axioms every_opcode_argument_pc
#print axioms malformed_rom_rejected
#print axioms invalid_opcode_rejected
#print axioms halt_is_not_capacity
end MarbleCore.Marbly8DomainWitness
