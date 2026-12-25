import Marbly8Checked

/-! Independent ISA-domain preservation; no physical correctness is assumed.
   The structural instruction theorem will supply the actual circuit transition. -/
namespace MarbleCore.Marbly8ISALegal
open MarbleCore.Marbly8Checked

def wordLegal (w : Word) : Prop := w.op < 16 ∧ w.arg < 256

def dataLegal (s : State) : Prop :=
  s.a < 256 ∧ s.b < 256 ∧ s.c < 256 ∧ s.d < 256 ∧
  s.mem.size = 16 ∧ (∀ i : Nat, i < s.mem.size → s.mem[i]! < 256) ∧ s.addr < 16

def controlLegal (s : State) : Prop :=
  (∀ pc, s.pc = some pc → pc < 16) ∧ (s.fault = true → s.pc = none)

def legalStart (s : State) : Prop :=
  dataLegal s ∧ ∃ pc, s.pc = some pc ∧ pc < 16 ∧ s.fault = false

def legalEnd (s : State) : Prop := dataLegal s ∧ controlLegal s

def romLegal (rom : Array Word) : Prop :=
  rom.size = 16 ∧ ∀ i : Nat, i < rom.size → wordLegal rom[i]!

theorem mem_read_byte {m : Array Nat} (sz : m.size=16)
    (bytes : ∀ i : Nat, i<m.size → m[i]!<256) (a : Nat) : m[a%16]!<256 :=
  bytes _ (by rw [sz]; exact Nat.mod_lt _ (by decide))

theorem mem_write_legal {m : Array Nat} (sz : m.size=16)
    (bytes : ∀ i : Nat, i<m.size → m[i]!<256) (addr value : Nat)
    (v : value<256) :
    (m.set! (addr%16) value).size=16 ∧
    (∀ i : Nat, i<(m.set! (addr%16) value).size → (m.set! (addr%16) value)[i]!<256) := by
  have ha : addr%16<m.size := by rw [sz]; exact Nat.mod_lt _ (by decide)
  constructor
  · simp [sz]
  · intro i hi
    have isz : i<m.size := by simpa using hi
    rw [getElem!_pos (m.set! (addr%16) value) i hi]
    simp only [Array.set!_eq_setIfInBounds,Array.getElem_setIfInBounds isz]
    split
    · exact v
    · simpa [getElem!_pos m i isz] using bytes i isz

private theorem fallthrough_control {s : State} {pc : Nat}
    (p : s.pc=some pc) (bound : pc<16) (nf : s.fault=false) :
    controlLegal (if s.pc=some 15 then {s with pc:=none,fault:=true} else {s with pc:=s.pc.map (·+1)}) := by
  unfold controlLegal
  simp [p,nf]
  split <;> simp_all <;> omega

theorem step_preserves_data {w : Word} {s : State}
    (wl : wordLegal w) (dl : dataLegal s) : dataLegal (step w s) := by
  rcases wl with ⟨op,arg⟩
  rcases dl with ⟨a,b,c,d,ms,mb,ad⟩
  have rd := mem_read_byte ms mb w.arg
  have wr := mem_write_legal ms mb w.arg s.b b
  have mb' : ∀ i : Nat, i<16 → s.mem[i]!<256 := by simpa [ms] using mb
  have wr' : ∀ i : Nat, i<16 → (s.mem.set! (w.arg%16) s.b)[i]!<256 := by
    simpa [ms] using wr.2
  have arg16 : w.arg%16<16 := Nat.mod_lt _ (by decide)
  have sumByte : (s.a+s.b)%256<256 := Nat.mod_lt _ (by decide)
  have decByte : (s.d+255)%256<256 := Nat.mod_lt _ (by decide)
  have subByte : (s.b+256-s.a)%256<256 := Nat.mod_lt _ (by decide)
  have hop : w.op=0∨w.op=1∨w.op=2∨w.op=3∨w.op=4∨w.op=5∨w.op=6∨w.op=7∨
      w.op=8∨w.op=9∨w.op=10∨w.op=11∨w.op=12∨w.op=13∨w.op=14∨w.op=15 := by omega
  rcases hop with h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h
  all_goals by_cases last : s.pc=some 15
  all_goals by_cases dz : s.d=0
  all_goals simp [step,h,last,dz,dataLegal] <;> simp_all

theorem step_preserves_control {w : Word} {s : State}
    (wl : wordLegal w) (ls : legalStart s) : controlLegal (step w s) := by
  rcases ls with ⟨_,pc,p,pcbound,nf⟩
  rcases wl with ⟨op,arg⟩
  have opcases : w.op=0∨w.op=1∨w.op=2∨w.op=3∨w.op=4∨w.op=5∨w.op=6∨w.op=7∨
      w.op=8∨w.op=9∨w.op=10∨w.op=11∨w.op=12∨w.op=13∨w.op=14∨w.op=15 := by omega
  rcases opcases with h|h|h|h|h|h|h|h|h|h|h|h|h|h|h|h
  all_goals by_cases last : pc=15
  all_goals by_cases dz : s.d=0
  all_goals simp [step,h,controlLegal,p,nf,last,dz,Nat.mod_lt]
  all_goals omega

theorem step_legal {w : Word} {s : State} (wl : wordLegal w) (ls : legalStart s) :
    legalEnd (step w s) :=
  ⟨step_preserves_data wl ls.1,step_preserves_control wl ls⟩

/-- A taken jump may return to the identical PC; the physical progress
theorem requires a positive first crossing count, not a changed PC. -/
theorem jump_self {s : State} {arg pc : Nat} (p : s.pc=some pc)
    (nf : s.fault=false) (target : arg%16=pc) :
    step ⟨1,arg⟩ s = s := by
  unfold step
  by_cases h : pc=15 <;> simp [p,nf,target,h]
  all_goals cases s <;> simp_all

theorem branch_self {s : State} {arg pc : Nat} (p : s.pc=some pc)
    (nf : s.fault=false) (nonzero : s.d≠0) (target : arg%16=pc) :
    step ⟨6,arg⟩ s = s := by
  unfold step
  by_cases h : pc=15 <;> simp [p,nf,nonzero,target,h]
  all_goals cases s <;> simp_all

theorem halt_exact (s : State) (arg : Nat) :
    step ⟨0,arg⟩ s = {s with pc:=none,fault:=false} := rfl

/-- Last-slot normal fallthrough is a capacity outcome after the actual
operation's data effect, not an early rollback or HALT. -/
theorem store_capacity {s : State} {arg : Nat} (p : s.pc=some 15) :
    step ⟨11,arg⟩ s =
      {s with pc:=none, fault:=true, addr:=arg%16, mem:=s.mem.set! (arg%16) s.b} := by
  simp [step,p]

theorem load_capacity {s : State} {arg : Nat} (p : s.pc=some 15) :
    step ⟨10,arg⟩ s =
      {s with pc:=none, fault:=true, addr:=arg%16, b:=s.mem[arg%16]!} := by
  simp [step,p]

#print axioms jump_self
#print axioms branch_self
#print axioms store_capacity
#print axioms load_capacity
#print axioms step_legal
end MarbleCore.Marbly8ISALegal
