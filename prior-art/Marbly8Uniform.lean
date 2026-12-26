import RAMInstruction
import Marbly8StaticFactors

namespace MarbleCore.Marbly8Uniform
open Lean PriorArt Certificate Common HierarchicalReceipt FullImportCheck ScopedHierarchy RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.Marbly8RAMProjection
open MarbleCore.Marbly8Fetch MarbleCore.RAMControlPath OneBarrelReceiptAdapter
open MarbleCore.Dispatcher

structure RAMArtifact where
  projection : RawProjection
  groups : Array MarbleCore.RAMRegions.Group
  paths : List RAMControlPath.Path
  deriving FromJson
structure UniformArtifact where
  fourteen : FourteenArtifact
  ram : RAMArtifact
  deriving FromJson

def ramCheck (d : Compact) (l : Layout) (a : ControlArtifact) (r : RAMArtifact) : Bool :=
  staticReadyCheck d l (normalize r.projection) r.groups && pathTableCheck d l r.groups a r.paths

def uniformCheck (d : Compact) (l : Layout) (a : UniformArtifact) : Bool :=
  fourteenCheck d l a.fourteen && planBitSafe l && ramCheck d l a.fourteen.arithmeticControl.control a.ram

/-- Exact factored executable checker contract, all checked against the
same decoded immutable graph, layout, and static artifact. -/
theorem uniform_factors {d : Compact} {l : Layout} {a : UniformArtifact} :
    uniformCheck d l a=true ↔
      controlCheck d l a.fourteen.arithmeticControl.control=true ∧
      arithTableCheck d l a.fourteen.arithmeticControl=true ∧
      decdTableCheck d l a.fourteen.arithmeticControl=true ∧
      moveCheck d l a.fourteen.arithmeticControl.control a.fourteen.move=true ∧
      planBitSafe l=true ∧
      staticReadyCheck d l (normalize a.ram.projection) a.ram.groups=true ∧
      pathTableCheck d l a.ram.groups a.fourteen.arithmeticControl.control a.ram.paths=true := by
  simp [uniformCheck,ramCheck,Bool.and_eq_true,fourteen_factors,and_assoc]

theorem ram_table_honesty {d : Compact} {l : Layout} {a : ControlArtifact} {r : RAMArtifact}
    (hc : controlCheck d l a=true) (hr : ramCheck d l a r=true)
    {rom : Array Word} {s : State} {pc : Nat} (legal : Legal rom s pc)
    (ram : rom[pc]!.op=10 ∨ rom[pc]!.op=11) : HonestyProgress d l rom s pc := by
  have base := control_base hc
  have pcLt := legal.2.2.2.1
  have opLt := source_op_bound legal
  let nibble := rom[pc]!.arg%16
  have nb : nibble<16 := Nat.mod_lt _ (by decide)
  let o := rom[pc]!.op-10
  have ob : o<2 := by rcases ram with h|h <;> simp [o,h]
  have oe : 10+o=rom[pc]!.op := by rcases ram with h|h <;> simp [o,h]
  have fTable := hc
  simp only [controlCheck,Bool.and_eq_true] at fTable
  have ft := fTable.1.2
  unfold fetchTableCheck at ft
  obtain ⟨fb,fok⟩ := indexed_checked ft (16*pc+rom[pc]!.op) (by omega)
  let f := a.fetch[16*pc+rom[pc]!.op]'fb
  simp only [Bool.and_eq_true,beq_iff_eq] at fok
  have fp : f.pc=pc := fok.1.1.trans (by omega)
  have fo : f.op=rom[pc]!.op := fok.1.2.trans (by omega)
  have fc : fetchCheck d l f=true := fok.2
  simp only [ramCheck,Bool.and_eq_true] at hr
  unfold pathTableCheck at hr
  let i := 32*pc+16*o+nibble
  obtain ⟨rb,rok⟩ := indexed_checked hr.2 i (by unfold i; omega)
  let p := r.paths[i]'rb
  simp only [Bool.and_eq_true,beq_iff_eq] at rok
  have pp : p.pc=pc := rok.1.1.1.1.trans (by unfold i; omega)
  have po : p.op=rom[pc]!.op := rok.1.1.1.2.trans (by rw [show i/16%2=o by unfold i; omega,oe])
  have pa : p.arg=nibble := rok.1.1.2.trans (by unfold i; omega)
  have link : f.target=p.start := by
    have z := rok.1.2
    rw [pp,po] at z
    simpa [List.getElem?_eq_getElem fb,f] using z
  have legal' : Legal rom s p.pc := by rwa [pp]
  have op' : rom[p.pc]!.op=p.op := by rw [pp,po]
  have arg' : p.arg=rom[p.pc]!.arg%16 := by rw [pp,pa]
  have result := ram_honesty_progress (staticReady_sound hr.1) base.2.2.1 base.2.2.2 rok.2 fc
    (fp.trans pp.symm) (fo.trans po.symm) link legal' op' arg'
  rwa [pp] at result

/-- All sixteen opcodes, any legal ROM and data state, and any valid PC.
There is no dynamic execution receipt or guessed outcome premise. Static
certificates identify only concrete wiring, ready encodings, and routes;
all positive progress and full successor state are proved from these. -/
theorem instruction_honesty_progress {d : Compact} {l : Layout} {a : UniformArtifact}
    (h : uniformCheck d l a=true) {rom : Array Word} {s : State} {pc : Nat}
    (legal : Legal rom s pc) : HonestyProgress d l rom s pc := by
  simp only [uniformCheck,Bool.and_eq_true] at h
  by_cases ram : rom[pc]!.op=10 ∨ rom[pc]!.op=11
  · exact ram_table_honesty (fourteen_factors.mp h.1.1).1 h.2 legal ram
  · exact fourteen_opcode_honesty_progress h.1.1 legal (fun x=>ram (Or.inl x)) (fun x=>ram (Or.inr x))

theorem instruction_legal_end {rom : Array Word} {s : State} {pc : Nat}
    (legal : Legal rom s pc) : MarbleCore.Marbly8ISALegal.legalEnd (step rom[pc]! s) := by
  have h := legal_equivalence.mp legal
  exact MarbleCore.Marbly8ISALegal.step_legal (h.1.2 pc (by rw [h.1.1]; exact legal.2.2.2.1)) h.2.1

/-- A canonical initializer is a valid native ready state for every legal
input. Other native matching residues can also be used without resetting. -/
theorem instruction_initial_matches {d : Compact} {l : Layout} {a : UniformArtifact}
    (h : uniformCheck d l a=true) (rom : Array Word) (s : State) :
    FullMatches (decode d) (representation d l rom s) (prepare (representation d l rom s)) := by
  have f := uniform_factors.mp h
  have base := control_base f.1
  exact canonical_native_from_rest base.1 base.2.2.1 f.2.2.2.2.1 rom s

/-- L4 -> L2 -> L1. The native run uses every admissible schedule in the
one-barrel automaton and exact contact/debt accounting. No helper reset,
no supplied dynamic trace or oracle, no restriction to named programs. -/
theorem instruction_native {d : Compact} {l : Layout} {a : UniformArtifact}
    (h : uniformCheck d l a=true) {rom : Array Word} {s : State} {pc : Nat}
    (legal : Legal rom s pc) {x : Native}
    (same : FullMatches (decode d) (representation d l rom s) x) (schedule : Nat → Schedule) :
    let source := representation d l rom s
    let target := representation d l rom (step rom[pc]! s)
    ∃ n ss ls es y counts,
      FirstExit (Certificate.advance (decode d)) (fun z => cpuBoundary d z=true) source target n ∧
      es.length=n ∧ replay (decode d) es source=some target ∧
      RegisterCell.senseCount es=ss ∧ RegisterCell.lineCount es=ls ∧
      Metered (decode d) es schedule x y counts ∧ FullMatches (decode d) target y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire (decode d)) schedule es.length x=some y ∧
      ((List.range (decode d).sites.length).map counts).sum +
        ((List.range (decode d).sites.length).map (fun i => debt (y.stages i 0))).sum =
      2*n+10*ls+((List.range (decode d).sites.length).map (fun i => debt (x.stages i 0))).sum := by
  exact native_of_honesty_progress (control_base (uniform_factors.mp h).1).1
    (instruction_honesty_progress h legal) same schedule

#print axioms uniform_factors
#print axioms instruction_honesty_progress
#print axioms instruction_legal_end
#print axioms instruction_initial_matches
#print axioms instruction_native
end MarbleCore.Marbly8Uniform
