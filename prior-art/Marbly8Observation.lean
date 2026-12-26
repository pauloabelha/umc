import Marbly8Uniform
import Marbly8CanonicalObserve

/-! A representation is not a decoder theorem. This module independently
decodes a canonical boundary image from the actual cursor and retained
bit array, including all registers, memory, address, ROM and the
HALT/capacity distinction. Explicit observer checks are static facts,
not dynamic execution receipts. -/
namespace MarbleCore.Marbly8Observation
open PriorArt Certificate Common FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical
open MarbleCore.Marbly8Uniform MarbleCore.Marbly8JMP

structure Shape (l : Layout) : Prop where
  registers : ∀ r, (regBases l r).size=8
  memorySize : l.memoryBitSites.size=16
  memoryWidth : ∀ i, i<16 → l.memoryBitSites[i]!.size=8
  addressSize : 15 ≤ l.addressBitSites.size

/-- Exact-layout recognition entails the dimensions consumed by the
observer and the ROM coverage predicate. -/
theorem layout_shape {d : Compact} {l : Layout} (h : layoutCheck d l=true) :
    Shape l ∧ romCoverageCheck l=true := by
  have e := h
  simp only [layoutCheck,Bool.and_eq_true] at e
  have ex := e.1.2
  simp only [exactLayout,Bool.and_eq_true,beq_iff_eq] at ex
  have a := ex.1.1.1.1.1.1.1.1.1
  have b := ex.1.1.1.1.1.1.1.1.2
  have c := ex.1.1.1.1.1.1.1.2
  have dd := ex.1.1.1.1.1.1.2
  have addrs := ex.1.1.1.1.2
  have mem := ex.1.1.1.2
  refine ⟨⟨?_,?_,?_,?_⟩,?_⟩
  · intro r
    cases r <;> simp [regBases,a,b,c,dd]
  · simp [mem]
  · intro i hi
    rw [mem]
    have hb : i<((List.range 16).toArray.map (fun j => (List.range 8).toArray.map (fun k => 8928+16*(8*j+k)))).size := by simpa using hi
    rw [getElem!_pos _ i hb]
    simp
  · simp [addrs]
  · unfold romCoverageCheck
    apply List.all_eq_true.mpr
    intro pc hp
    have row := List.all_eq_true.mp ex.2 pc hp
    simp only [Bool.and_eq_true] at row ⊢
    exact ⟨row.1.2,row.2⟩

/-- Use only the four canonical first-tree addresses, not source data. -/
theorem address_roundtrip {d : Compact} {l : Layout} (h : checkCanonical d l=true)
    (shape : Shape l) (rom : Array Word) (s : State) (bound : s.addr<16) :
    (List.range 4).foldl (fun a i =>
      a + (canonical l rom s)[l.addressBitSites[2^i-1]!]!*2^(3-i)) 0 = s.addr := by
  have hc := h
  simp only [checkCanonical,Bool.and_eq_true,memoryCheck] at hc
  have addressCheck := hc.1.1.2.2
  have atBit (i : Nat) (hi : i<4) :
      (canonical l rom s)[l.addressBitSites[2^i-1]!]! = bit s.addr (3-i) := by
    have hs : 2^i-1<l.addressBitSites.size := by
      have h15 := shape.addressSize
      have he : 2^i-1<15 := by
        have cases : i=0∨i=1∨i=2∨i=3 := by omega
        rcases cases with rfl|rfl|rfl|rfl <;> decide
      omega
    have ck := List.all_eq_true.mp addressCheck _ (List.mem_range.mpr hs)
    have eq := slice_first ck rom s
    have cases : i=0∨i=1∨i=2∨i=3 := by omega
    rcases cases with rfl|rfl|rfl|rfl <;> exact eq
  change 0+(canonical l rom s)[l.addressBitSites[0]!]!*2^3+
    (canonical l rom s)[l.addressBitSites[1]!]!*2^2+
    (canonical l rom s)[l.addressBitSites[3]!]!*2^1+
    (canonical l rom s)[l.addressBitSites[7]!]!*2^0=s.addr
  rw [show (canonical l rom s)[l.addressBitSites[0]!]! = bit s.addr 3 from atBit 0 (by decide),
    show (canonical l rom s)[l.addressBitSites[1]!]! = bit s.addr 2 from atBit 1 (by decide),
    show (canonical l rom s)[l.addressBitSites[3]!]! = bit s.addr 1 from atBit 2 (by decide),
    show (canonical l rom s)[l.addressBitSites[7]!]! = bit s.addr 0 from atBit 3 (by decide)]
  simp [bit]
  omega

/-- The cursor is observed from the actual graph position. -/
def cursor : Position → Int
  | .inlet site port => Int.ofNat (2*site+port)
  | .exit out => -2-Int.ofNat out

theorem cursor_pc (d : Compact) (pc : Nat) :
    cursor (pcPosition d pc)=Int.ofNat d.entries[pc]! := by
  simp [pcPosition,rawPosition,cursor]
  omega

theorem cursor_observe {d : Compact} {l : Layout} {s : State}
    (h : observerCheck d=true)
    (legal : MarbleCore.Marbly8ISALegal.controlLegal s) (bits : Array Nat) :
    (readState d l (cursor (architecturalPosition d s)) bits).pc=s.pc ∧
      (readState d l (cursor (architecturalPosition d s)) bits).fault=s.fault := by
  cases f : s.fault with
  | true =>
    have p := legal.2 f
    simpa [architecturalPosition,outcome,f,p,cursor] using observe_fault d l bits
  | false =>
    cases p : s.pc with
    | none => simpa [architecturalPosition,outcome,f,p,cursor] using observe_halt d l bits
    | some pc =>
      have hp := legal.1 pc p
      simpa [architecturalPosition,outcome,f,p,cursor_pc] using observe_pc h pc hp l bits

theorem memory_roundtrip {d : Compact} {l : Layout} (h : checkCanonical d l=true)
    (shape : Shape l) (rom : Array Word) (s : State)
    (size : s.mem.size=16) (bounds : ∀ i, i<s.mem.size → s.mem[i]!<256) :
    l.memoryBitSites.map (wordAt (canonical l rom s))=s.mem := by
  apply Array.ext
  · simp [shape.memorySize,size]
  · intro i hi hj
    have hb : i<16 := by simpa [size] using hj
    rw [Array.getElem_map]
    have hi' : i<l.memoryBitSites.size := by simpa [shape.memorySize] using hb
    simpa only [getElem!_pos l.memoryBitSites i hi',getElem!_pos s.mem i hj] using
      canonical_mem_observe h rom s i hb (shape.memoryWidth i hb) (bounds i hj)

/-- Read back full ISA data and control through the actual observation
function. No oracle array is returned to the caller. -/
theorem state_roundtrip {d : Compact} {l : Layout} (h : checkCanonical d l=true)
    (shape : Shape l) (obs : observerCheck d=true)
    (rom : Array Word) (s : State) (legal : MarbleCore.Marbly8ISALegal.legalEnd s) :
    readState d l (cursor (architecturalPosition d s)) (canonical l rom s)=s := by
  have data := legal.1
  have control := cursor_observe (l:=l) obs legal.2 (canonical l rom s)
  have a := canonical_reg_observe h rom s .a (shape.registers .a) data.1
  have b := canonical_reg_observe h rom s .b (shape.registers .b) data.2.1
  have c := canonical_reg_observe h rom s .c (shape.registers .c) data.2.2.1
  have dd := canonical_reg_observe h rom s .d (shape.registers .d) data.2.2.2.1
  have m := memory_roundtrip h shape rom s data.2.2.2.2.1 data.2.2.2.2.2.1
  have addr := address_roundtrip h shape rom s data.2.2.2.2.2.2
  cases s
  simp only [readState,State.mk.injEq,regBases,regValue] at a b c dd control ⊢
  exact ⟨control.1,a,b,c,dd,m,addr,control.2⟩

theorem rom_roundtrip {d : Compact} {l : Layout} (h : checkCanonical d l=true)
    (coverage : romCoverageCheck l=true) (rom : Array Word) (s : State)
    (legal : MarbleCore.Marbly8ISALegal.romLegal rom) :
    image l (canonical l rom s)=rom := by
  apply Array.ext
  · simp [image,legal.1]
  · intro i hi hj
    have hp : i<16 := by simpa [legal.1] using hj
    have row := legal.2 i hj
    have eq := canonical_rom_word h coverage rom s i hp row.1 row.2
    simp [image,eq,getElem!_pos rom i hj]

/-- Any state at the verified ready boundary has the exact independently
decoded source representation. The static observer check is an explicit
extra obligation (it is checked separately on the emitted graph). -/
theorem checked_roundtrip {d : Compact} {l : Layout} {a : UniformArtifact}
    (h : uniformCheck d l a=true) (obs : observerCheck d=true)
    (rom : Array Word) (s : State)
    (romLegal : MarbleCore.Marbly8ISALegal.romLegal rom)
    (legal : MarbleCore.Marbly8ISALegal.legalEnd s) :
    readState d l (cursor (representation d l rom s).pos)
        (representation d l rom s).state.toArray=s ∧
      image l (representation d l rom s).state.toArray=rom := by
  have base := control_base (uniform_factors.mp h).1
  obtain ⟨shape,cov⟩ := layout_shape base.2.1
  simpa [representation] using And.intro
    (state_roundtrip base.2.2.1 shape obs rom s legal)
    (rom_roundtrip base.2.2.1 cov rom s romLegal)

/-- Two different legal ROM/data states cannot be collapsed by the
representation and then interpreted as the same computation. -/
theorem representation_injective {d : Compact} {l : Layout} {a : UniformArtifact}
    (h : uniformCheck d l a=true) (obs : observerCheck d=true)
    {r r' : Array Word} {s s' : State}
    (hr : MarbleCore.Marbly8ISALegal.romLegal r)
    (hr' : MarbleCore.Marbly8ISALegal.romLegal r')
    (hs : MarbleCore.Marbly8ISALegal.legalEnd s)
    (hs' : MarbleCore.Marbly8ISALegal.legalEnd s')
    (eq : representation d l r s=representation d l r' s') :
    r=r' ∧ s=s' := by
  have x := checked_roundtrip h obs r s hr hs
  have y := checked_roundtrip h obs r' s' hr' hs'
  rw [eq] at x
  exact ⟨x.2.symm.trans y.2,x.1.symm.trans y.1⟩

/-- The result is the actual transition endpoint, not an expected value
supplied by the observer. State and ROM are independently decoded from
that endpoint after a positive first exit. -/
theorem observed_progress {d : Compact} {l : Layout} {a : UniformArtifact}
    (h : uniformCheck d l a=true) (obs : observerCheck d=true)
    {rom : Array Word} {s : State} {pc : Nat} (legal : Legal rom s pc) :
    ∃ n ss ls endState,
      FirstExit (Certificate.advance (decode d)) (fun z => MarbleCore.Dispatcher.cpuBoundary d z=true)
        (representation d l rom s) endState n ∧
      PriorArt.RippleMeter.meter (decode d) n (representation d l rom s)=some ⟨endState,ss,ls⟩ ∧
      readState d l (cursor endState.pos) endState.state.toArray=step rom[pc]! s ∧
      image l endState.state.toArray=rom := by
  obtain ⟨n,ss,ls,first,metered⟩ := instruction_honesty_progress h legal
  have r := checked_roundtrip h obs rom (step rom[pc]! s)
    (legal_equivalence.mp legal).1 (instruction_legal_end legal)
  exact ⟨n,ss,ls,representation d l rom (step rom[pc]! s),first,metered,r.1,r.2⟩

#print axioms layout_shape
#print axioms address_roundtrip
#print axioms cursor_pc
#print axioms cursor_observe
#print axioms memory_roundtrip
#print axioms state_roundtrip
#print axioms rom_roundtrip
#print axioms checked_roundtrip
#print axioms representation_injective
#print axioms observed_progress
end MarbleCore.Marbly8Observation
