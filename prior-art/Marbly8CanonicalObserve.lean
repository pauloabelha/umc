import Marbly8Canonical
namespace MarbleCore.Marbly8Canonical
open PriorArt Certificate HierarchicalReceipt Common FullImportCheck
open MarbleCore.Marbly8Checked

/-- PC observer and terminal codes are static graph facts; no lookup
may alias a capacity fault or a HALT with an ordinary instruction. -/
def observerCheck (d : Compact) : Bool :=
  d.entries.size==16 &&
  (List.range 16).all (fun pc => decide (positionPC d (Int.ofNat d.entries[pc]!)=some pc))

theorem observe_pc {d : Compact} (h : observerCheck d=true) (pc : Nat) (hp : pc<16)
    (l : Layout) (bits : Array Nat) :
    (readState d l (Int.ofNat d.entries[pc]!) bits).pc=some pc ∧
      (readState d l (Int.ofNat d.entries[pc]!) bits).fault=false := by
  simp only [observerCheck,Bool.and_eq_true] at h
  refine ⟨of_decide_eq_true (List.all_eq_true.mp h.2 pc (List.mem_range.mpr hp)),?_⟩
  simp [readState]

theorem observe_halt (d : Compact) (l : Layout) (bits : Array Nat) :
    (readState d l (-2) bits).pc=none ∧ (readState d l (-2) bits).fault=false := by
  simp [readState,positionPC]

theorem observe_fault (d : Compact) (l : Layout) (bits : Array Nat) :
    (readState d l (-3) bits).pc=none ∧ (readState d l (-3) bits).fault=true := by
  simp [readState,positionPC]

/-- Exact observation of the first actual state site in any certified
ready slice; no register output is obtained from host state. -/
theorem slice_first {l : Layout} {base : Nat} {x : Source} {rest : List Source}
    (h : sliceCheck (plan l) base (x::rest)=true)
    (rom : Array Word) (s : State) :
    (canonical l rom s)[base]! = evaluate rom s x := by
  have z := slice_sound h rom s
  have q := congrArg (fun v : List Nat => v[0]?) z
  simp only [List.length_cons,List.getElem?_take,List.getElem?_drop,
    Nat.add_zero,List.map_cons,List.getElem?_cons_zero] at q
  have q' : (canonical l rom s)[base]?=some (evaluate rom s x) := by
    simpa only [Array.getElem?_toList,if_pos (by omega : 0<rest.length+1)] using q
  rw [LawfulGetElem.getElem!_def,q']
  
theorem wordAt_correct {bits : Array Nat} {bases : Array Nat} {v : Nat}
    (size : bases.size=8) (bound : v<256)
    (h : ∀ i, i<8 → bits[bases[i]!]! = bit v i) :
    wordAt bits bases=v := by
  rw [wordAt,size]
  change (0+bits[bases[0]!]!*2^0+bits[bases[1]!]!*2^1+
    bits[bases[2]!]!*2^2+bits[bases[3]!]!*2^3+bits[bases[4]!]!*2^4+
    bits[bases[5]!]!*2^5+bits[bases[6]!]!*2^6+bits[bases[7]!]!*2^7)=v
  rw [h 0 (by decide),h 1 (by decide),h 2 (by decide),h 3 (by decide),h 4 (by decide),
      h 5 (by decide),h 6 (by decide),h 7 (by decide)]
  simp [bit]
  omega

theorem canonical_reg_observe {d : Compact} {l : Layout} (h : checkCanonical d l=true)
    (rom : Array Word) (s : State) (r : Reg)
    (size : (regBases l r).size=8) (bound : regValue s r<256) :
    wordAt (canonical l rom s) (regBases l r)=regValue s r := by
  apply wordAt_correct size bound
  intro i hi
  have hs := h
  simp only [checkCanonical,Bool.and_eq_true,registersCheck] at hs
  have ck : bankCheck (plan l) (regBases l r) (.reg r)=true := by
    cases r with
    | a => exact hs.1.1.1.2.1.1.1
    | b => exact hs.1.1.1.2.1.1.2
    | c => exact hs.1.1.1.2.1.2
    | d => exact hs.1.1.1.2.2
  have ok := List.all_eq_true.mp ck i (List.mem_range.mpr (by omega))
  exact slice_first ok rom s

theorem canonical_mem_observe {d : Compact} {l : Layout} (h : checkCanonical d l=true)
    (rom : Array Word) (s : State) (addr : Nat) (ha : addr<16)
    (size : l.memoryBitSites[addr]!.size=8) (bound : s.mem[addr]!<256) :
    wordAt (canonical l rom s) l.memoryBitSites[addr]! = s.mem[addr]! := by
  apply wordAt_correct size bound
  intro i hi
  have hs := h
  simp only [checkCanonical,Bool.and_eq_true,memoryCheck] at hs
  have ck := List.all_eq_true.mp hs.1.1.2.1 addr (List.mem_range.mpr ha)
  exact slice_first (List.all_eq_true.mp ck i (List.mem_range.mpr (by omega))) rom s

def romCoverageCheck (l : Layout) : Bool :=
  (List.range 16).all (fun pc =>
    (List.range 4).all (fun k => l.rom.any (fun r => r.pc==pc && r.field=="op" && r.k==k)) &&
    (List.range 8).all (fun k => l.rom.any (fun r => r.pc==pc && r.field=="arg" && r.k==k)))

theorem canonical_rom_bit {d : Compact} {l : Layout} (h : checkCanonical d l=true)
    (rom : Array Word) (s : State) (pc k : Nat) (field : String)
    (coverage : l.rom.any (fun r => r.pc==pc && r.field==field && r.k==k)=true) :
    romBit l (canonical l rom s) pc field k =
      evaluate rom s (.rom pc field k) := by
  unfold romBit
  split
  · rename_i eq
    have q := Array.find?_eq_none.mp eq
    obtain ⟨i,hi,hr⟩ := Array.any_eq_true.mp coverage
    exact False.elim (q _ (Array.getElem_mem hi) hr)
  · rename_i r eq
    have hr := Array.find?_some eq
    have mem := Array.mem_of_find?_eq_some eq
    obtain ⟨i,hi,e⟩ := Array.mem_iff_getElem.mp mem
    simp only [checkCanonical,Bool.and_eq_true] at h
    have ck := Array.all_eq_true.mp h.1.1.1.1.2 i hi
    rw [e] at ck
    have z := slice_first ck rom s
    simp only [Bool.and_eq_true,beq_iff_eq] at hr
    rwa [hr.1.1,hr.1.2,hr.2] at z

theorem canonical_rom_word {d : Compact} {l : Layout} (h : checkCanonical d l=true)
    (cov : romCoverageCheck l=true) (rom : Array Word) (s : State)
    (pc : Nat) (hp : pc<16) (ho : rom[pc]!.op<16) (ha : rom[pc]!.arg<256) :
    romWord l (canonical l rom s) pc=rom[pc]! := by
  have c := List.all_eq_true.mp cov pc (List.mem_range.mpr hp)
  simp only [Bool.and_eq_true] at c
  have op (k : Nat) (hk : k<4) : romBit l (canonical l rom s) pc "op" k =
      bit rom[pc]!.op k := by
    exact canonical_rom_bit h rom s pc k "op" (List.all_eq_true.mp c.1 k (List.mem_range.mpr hk))
  have arg (k : Nat) (hk : k<8) : romBit l (canonical l rom s) pc "arg" k =
      bit rom[pc]!.arg k := by
    exact canonical_rom_bit h rom s pc k "arg" (List.all_eq_true.mp c.2 k (List.mem_range.mpr hk))
  change Word.mk _ _ = Word.mk rom[pc]!.op rom[pc]!.arg
  rw [Word.mk.injEq]
  constructor
  · change 0+romBit l (canonical l rom s) pc "op" 0*2^0+
      romBit l (canonical l rom s) pc "op" 1*2^1+
      romBit l (canonical l rom s) pc "op" 2*2^2+
      romBit l (canonical l rom s) pc "op" 3*2^3=rom[pc]!.op
    rw [op 0 (by decide),op 1 (by decide),op 2 (by decide),op 3 (by decide)]
    simp [bit]
    omega
  · change 0+romBit l (canonical l rom s) pc "arg" 0*2^0+
      romBit l (canonical l rom s) pc "arg" 1*2^1+
      romBit l (canonical l rom s) pc "arg" 2*2^2+
      romBit l (canonical l rom s) pc "arg" 3*2^3+
      romBit l (canonical l rom s) pc "arg" 4*2^4+
      romBit l (canonical l rom s) pc "arg" 5*2^5+
      romBit l (canonical l rom s) pc "arg" 6*2^6+
      romBit l (canonical l rom s) pc "arg" 7*2^7=rom[pc]!.arg
    rw [arg 0 (by decide),arg 1 (by decide),arg 2 (by decide),arg 3 (by decide),
        arg 4 (by decide),arg 5 (by decide),arg 6 (by decide),arg 7 (by decide)]
    simp [bit]
    omega

#print axioms canonical_rom_word
#print axioms canonical_reg_observe
#print axioms canonical_mem_observe
#print axioms observe_pc
#print axioms observe_halt
#print axioms observe_fault
#print axioms slice_first
end MarbleCore.Marbly8Canonical
