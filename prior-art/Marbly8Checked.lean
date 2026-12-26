import FullImportInitialization
import RegisterCell
import RegisterFlagLogicData

/-! Concrete program translation validation for the literal Marbly-8
circuit. The declared register, ROM and RAM observation layout is part
of the external artifact. This checker does not prove correctness for
all possible ROM images; each accepted receipt proves exact first exit
and consistency with independently specified ISA and canonical state. -/
namespace MarbleCore.Marbly8Checked
open Lean PriorArt Certificate HierarchicalReceipt Common FullImportCheck

structure Registers where
  A : Array Nat
  B : Array Nat
  C : Array Nat
  D : Array Nat
  deriving FromJson
structure RomCopy where
  pc : Nat
  field : String
  k : Nat
  site : Nat
  deriving FromJson, Inhabited
structure Layout where
  regBases : Registers
  rom : Array RomCopy
  ramBase : Nat
  addressBitSites : Array Nat
  memoryBitSites : Array (Array Nat)
  template : Array Nat
  deriving FromJson
structure Word where
  op : Nat
  arg : Nat
  deriving DecidableEq, Repr, Inhabited
structure State where
  pc : Option Nat
  a : Nat
  b : Nat
  c : Nat
  d : Nat
  mem : Array Nat
  addr : Nat
  fault : Bool
  deriving DecidableEq, Repr, Inhabited

def bit (x i : Nat) : Nat := x / 2^i % 2
def wordAt (bits : Array Nat) (bases : Array Nat) : Nat :=
  (List.range bases.size).foldl (fun v i => v + bits[bases[i]!]!*2^i) 0

def romBit (l : Layout) (bits : Array Nat) (pc : Nat) (field : String) (k : Nat) : Nat :=
  match l.rom.find? (fun x => x.pc == pc && x.field == field && x.k == k) with
  | none => 0
  | some r => bits[r.site]!

def romWord (l : Layout) (bits : Array Nat) (pc : Nat) : Word :=
  ⟨(List.range 4).foldl (fun a k => a + romBit l bits pc "op" k * 2^k) 0,
    (List.range 8).foldl (fun a k => a + romBit l bits pc "arg" k * 2^k) 0⟩

def image (l : Layout) (bits : Array Nat) : Array Word :=
  (List.range 16).toArray.map (romWord l bits)

def positionPC (d : Compact) (p : Int) : Option Nat :=
  if p = -2 then none else
  let k := d.entries.toList.idxOf p.toNat
  if p≥0 && k<d.entries.size then some k else none

def readState (d : Compact) (l : Layout) (p : Int) (bits : Array Nat) : State :=
  let r := l.regBases
  ⟨positionPC d p,wordAt bits r.A,wordAt bits r.B,wordAt bits r.C,wordAt bits r.D,
    l.memoryBitSites.map (wordAt bits),
    (List.range 4).foldl (fun a i => a + bits[l.addressBitSites[2^i-1]!]!*2^(3-i)) 0,p == -3⟩

/-- Word semantics are independent of the walker. No semantic operation
is used by actual circuit execution. PC falls through except explicit
jump/branch or terminal, and RAM address is a real retained register. -/
def step (w : Word) (s : State) : State :=
  let t := if s.pc=some 15 then {s with pc:=none,fault:=true} else {s with pc := s.pc.map (·+1)}
  match w.op with
  | 0 => {s with pc := none,fault:=false}
  | 1 => {t with pc := some (w.arg%16),fault:=false}
  | 2 => {t with c := s.b}
  | 3 => {t with b := (s.a+s.b)%256}
  | 4 => {t with a := s.c}
  | 5 => {t with d := (s.d+255)%256}
  | 6 => if s.d=0 then t else {t with pc := some (w.arg%16),fault:=false}
  | 7 => {t with d := w.arg}
  | 8 => {t with b := w.arg}
  | 9 => {t with a := w.arg}
  | 10 => {t with addr := w.arg%16,b := s.mem[w.arg%16]!}
  | 11 => {t with addr := w.arg%16,mem := s.mem.set! (w.arg%16) s.b}
  | 12 => {t with b := s.c}
  | 13 => {t with c := s.a}
  | 14 => {t with b := (s.b+256-s.a)%256}
  | 15 => {t with d := s.b}
  | _ => s

def writeCell (bits : Array Nat) (i v : Nat) : Array Nat :=
  -- exactly the known 16-site RegCell ready bank.
  ([v,v,1,1,1,1,1,1,v,v,1,1,v,v,1,1] : List Nat).zipIdx.foldl
    (fun out (x,j) => out.set! (i+j) x) bits

def writeWord (bits : Array Nat) (bases : Array Nat) (v : Nat) : Array Nat :=
  (List.range bases.size).foldl (fun out i => writeCell out bases[i]! (bit v i)) bits

def canonical (l : Layout) (rom : Array Word) (s : State) : Array Nat :=
  let z := l.rom.foldl (fun a r =>
    let w := rom[r.pc]!
    let v := bit (if r.field="op" then w.op else w.arg) r.k
    (a.set! r.site v).set! (r.site+1) v) l.template
  let z := writeWord z l.regBases.A s.a
  let z := writeWord z l.regBases.B s.b
  let z := writeWord z l.regBases.C s.c
  let z := writeWord z l.regBases.D s.d
  let z := (List.range 16).foldl (fun a i => writeWord a l.memoryBitSites[i]! s.mem[i]!) z
  (List.range l.addressBitSites.size).foldl (fun a r =>
    let node := r%15+1
    let d := if node<2 then 0 else if node<4 then 1 else if node<8 then 2 else 3
    writeCell a l.addressBitSites[r]! (bit s.addr (3-d))) z

def readyCell (l : Layout) (base : Nat) : Bool :=
  (List.range 16).all (fun j => l.template[base+j]! == (#[0,0,1,1,1,1,1,1,0,0,1,1,0,0,1,1] : Array Nat)[j]!)

def registerWires (d : Compact) (base : Nat) : Bool :=
  (List.range 16).all fun i => (List.range 3).all fun p =>
    let w := RegisterCell.routes[i]![p]!
    if w<32 then d.wire[3*(base+i)+p]! == Int.ofNat (2*base+w) else true

def romWires (d : Compact) (base : Nat) : Bool :=
  -- local reader routes, ignoring its two external completion rails.
  let internal : List (Nat × Nat × Nat) :=
    [(0,0,1),(0,1,5),(0,2,2),(1,0,7),(1,1,7),(1,2,0),
     (2,1,5),(2,2,6),(3,1,1),(3,2,4)]
  internal.all fun (i,p,w) => d.wire[3*(base+i)+p]! == Int.ofNat (2*base+w)

/-- Recognize every caller marker in the post-ROM region from its actual
fixed local wires. The first sense-0 destination distinguishes a
four-site one-output marker from a six-site two-result marker. -/
def markerTemplate (d : Compact) (l : Layout) : Nat → Nat → Bool
  | 0,base => base==d.siteCount
  | fuel+1,base =>
    if base==d.siteCount then true
    else
      let two := d.wire[3*base]! == Int.ofNat (2*base+1)
      let n := if two then 6 else 4
      let required : List (Nat × Nat × Nat) :=
        if two then [(0,0,1),(0,2,2),(1,0,7),(1,1,7),(1,2,0),(2,1,5),(2,2,6),
          (3,0,11),(3,1,1),(3,2,4),(4,1,9),(4,2,10),(5,1,1),(5,2,8)]
        else [(0,0,5),(0,2,2),(1,0,7),(1,1,7),(1,2,0),(2,1,5),(2,2,6),(3,1,1),(3,2,4)]
      base+n≤d.siteCount &&
      (List.range n).all (fun i => l.template[base+i]! == (if i<2 then 0 else 1)) &&
      required.all (fun (i,p,w) => d.wire[3*(base+i)+p]! == Int.ofNat (2*base+w)) &&
      markerTemplate d l fuel (base+n)

def exactTemplate (d : Compact) (l : Layout) : Bool :=
  let flags := RegisterFlagLogicData.markerReady.toArray
  flags.size==332 &&
  (List.range 8).all (fun k => (List.range 332).all (fun i =>
    l.template[364*k+32+i]! == flags[i]!)) &&
  markerTemplate d l d.siteCount 15904

def exactLayout (d : Compact) (l : Layout) : Bool :=
  let r := l.regBases
  let indices := (List.range 8).toArray
  -- The current actual 364-site per-digit ALU, 16-site C/D cells,
  -- and exact 488-cell serial RAM. These are artifact-version-specific.
  r.A == indices.map (fun i => 364*(7-i)) &&
  r.B == indices.map (fun i => 364*(7-i)+16) &&
  r.C == indices.map (fun i => 2912+16*i) &&
  r.D == indices.map (fun i => 3040+16*i) &&
  l.ramBase==3168 &&
  l.addressBitSites == (List.range 360).toArray.map (fun i => 3168+16*i) &&
  l.memoryBitSites == (List.range 16).toArray.map (fun j => indices.map (fun i => 8928+16*(8*j+i))) &&
  l.rom.size==1232 &&
  (List.range l.rom.size).all (fun i => l.rom[i]!.site==10976+4*i) &&
  (List.range 16).all (fun pc =>
    let roots := l.rom.filter (fun x => x.pc==pc && x.field=="op" && x.k==0)
    roots.size==1 && d.entries[pc]! == 2*roots[0]!.site+3 &&
    (List.range 4).all (fun k => l.rom.any (fun r => r.pc==pc && r.field=="op" && r.k==k)) &&
    (List.range 8).all (fun k => l.rom.any (fun r => r.pc==pc && r.field=="arg" && r.k==k)))

def layoutCheck (d : Compact) (l : Layout) : Bool :=
  let regs := #[l.regBases.A,l.regBases.B,l.regBases.C,l.regBases.D]
  let banks := regs ++ l.memoryBitSites
  d.entries.size==16 && l.template.size==d.siteCount &&
  l.template.all (·<2) && l.memoryBitSites.size==16 && l.addressBitSites.size==360 &&
  banks.all (fun b => b.size==8 && b.all (fun i => i+16≤d.siteCount && readyCell l i && registerWires d i)) &&
  l.addressBitSites.all (fun i => i+16≤d.siteCount && readyCell l i && registerWires d i) &&
  l.rom.all (fun r => r.pc<16 && r.site+4≤d.siteCount &&
    ((r.field=="op" && r.k<4) || (r.field=="arg" && r.k<8)) &&
    l.template[r.site]! == 0 && l.template[r.site+1]! == 0 &&
    l.template[r.site+2]! == 1 && l.template[r.site+3]! == 1 && romWires d r.site) &&
  exactLayout d l && exactTemplate d l

def observedSpec (d : Compact) (l : Layout) (r : GameReceipt) : Bool :=
  layoutCheck d l &&
  let old := readState d l r.start r.initial
  let next := readState d l r.finish r.expected
  let rom := image l r.initial
  match old.pc with
  | none => false
  | some pc => decide (canonical l rom old = r.initial) &&
      decide (canonical l rom next = r.expected) &&
      decide (step rom[pc]! old = next) &&
      (if next.pc.isNone then r.finish == -2 else r.finish >= 0)

def checkInstruction (d : Compact) (l : Layout) (r : GameReceipt) : Bool :=
  observedSpec d l r && replayCheck d r

theorem observedSpec_sound {d : Compact} {l : Layout} {r : GameReceipt}
    (h : observedSpec d l r = true) :
    ∃ pc, (readState d l r.start r.initial).pc = some pc ∧
      canonical l (image l r.initial) (readState d l r.start r.initial) = r.initial ∧
      canonical l (image l r.initial) (readState d l r.finish r.expected) = r.expected ∧
      step (image l r.initial)[pc]! (readState d l r.start r.initial) =
        readState d l r.finish r.expected := by
  unfold observedSpec at h
  simp only [Bool.and_eq_true] at h
  cases eq : (readState d l r.start r.initial).pc with
  | none => simp [eq] at h
  | some pc =>
    simp [eq,Bool.and_eq_true] at h
    exact ⟨pc,rfl,h.2.1.1.1,h.2.1.1.2,h.2.1.2⟩

theorem instruction_honesty {d : Compact} {l : Layout} {r : GameReceipt}
    (h : checkInstruction d l r = true) :
    (∃ pc, (readState d l r.start r.initial).pc = some pc ∧
      canonical l (image l r.initial) (readState d l r.start r.initial) = r.initial ∧
      canonical l (image l r.initial) (readState d l r.finish r.expected) = r.expected ∧
      step (image l r.initial)[pc]! (readState d l r.start r.initial) =
        readState d l r.finish r.expected) ∧
    (∃ b : TypedElaboration.Blueprint (2*(decode d).sites.length) (decode d).exitCount,
      TypedElaboration.flatten b = decode d ∧
      FirstExit (Certificate.advance (TypedElaboration.flatten b)) (fun s => checkpoint d s = true)
        r.initialConfig r.finalConfig (r.events.toList.map RawEvent.decode).length ∧
      TypedElaboration.hierarchyReplay b (r.events.toList.map RawEvent.decode) r.initialConfig =
        some r.finalConfig) := by
  simp only [checkInstruction,Bool.and_eq_true] at h
  exact ⟨observedSpec_sound h.1,replayCheck_sound h.2⟩

def connected (a b : GameReceipt) : Bool := a.finish == b.start && decide (a.expected=b.initial)
def chainCheck (d : Compact) (l : Layout) : List GameReceipt → Bool
  | [] => true
  | [a] => checkInstruction d l a
  | a::b::rest => checkInstruction d l a && connected a b && chainCheck d l (b::rest)

inductive CheckedChain (d : Compact) (l : Layout) : List GameReceipt → Prop
  | nil : CheckedChain d l []
  | single (a) : checkInstruction d l a = true → CheckedChain d l [a]
  | cons (a b rest) : checkInstruction d l a = true →
      a.finish=b.start → a.expected=b.initial → CheckedChain d l (b::rest) → CheckedChain d l (a::b::rest)

theorem chain_sound (d : Compact) (l : Layout) (rs : List GameReceipt)
    (h : chainCheck d l rs=true) : CheckedChain d l rs := by
  match rs with
  | [] => exact .nil
  | [a] => exact .single a h
  | a::b::rest =>
    simp only [chainCheck,Bool.and_eq_true,connected,beq_iff_eq,decide_eq_true_eq] at h
    exact .cons a b rest h.1.1 h.1.2.1 h.1.2.2 (chain_sound d l (b::rest) h.2)

/-- Capacity exhaustion is deliberately outside the successful ISA
certificate domain. The concrete runner returns FAULT (-3), never HALT.
A final-slot jump or taken branch may still continue. -/
theorem capacity_not_checkpoint (d : Compact) (r : GameReceipt)
    (h : r.finish = -3) : checkpoint d r.finalConfig = false := by
  simp [checkpoint,GameReceipt.finalConfig,rawPosition,h]
theorem capacity_read_fault (d : Compact) (l : Layout) (bits : Array Nat) :
    (readState d l (-3) bits).fault=true := rfl

def fibonacciROM : Array Word :=
  #[⟨9,0⟩,⟨8,1⟩,⟨7,10⟩,⟨2,0⟩,⟨3,0⟩,⟨4,0⟩,⟨5,0⟩,⟨6,3⟩,
    ⟨11,13⟩,⟨8,0⟩,⟨10,13⟩,⟨0,0⟩,⟨0,0⟩,⟨0,0⟩,⟨0,0⟩,⟨0,0⟩]
def initialState : State := ⟨some 0,0,0,0,0,Array.replicate 16 0,0,false⟩
def finalState : State :=
  ⟨none,55,89,55,0,(Array.replicate 16 0).set! 13 89,13,false⟩

def fibonacciEndpoints (d : Compact) (l : Layout) (rs : List GameReceipt) : Bool :=
  match rs.head?,rs.getLast? with
  | some a,some b => rs.length==57 &&
      decide (image l a.initial=fibonacciROM) &&
      decide (readState d l a.start a.initial=initialState) &&
      b.finish == -2 && decide (readState d l b.finish b.expected=finalState)
  | _,_ => false

def fibonacciCheck (d : Compact) (l : Layout) (rs : List GameReceipt) : Bool :=
  fibonacciEndpoints d l rs && chainCheck d l rs

theorem fibonacci_check_sound {d : Compact} {l : Layout} {rs : List GameReceipt}
    (h : fibonacciCheck d l rs=true) :
    CheckedChain d l rs ∧
    ∃ a b, rs.head?=some a ∧ rs.getLast?=some b ∧ rs.length=57 ∧
      image l a.initial=fibonacciROM ∧
      readState d l a.start a.initial=initialState ∧ b.finish= -2 ∧
      readState d l b.finish b.expected=finalState := by
  simp only [fibonacciCheck,Bool.and_eq_true] at h
  refine ⟨chain_sound d l rs h.2,?_⟩
  unfold fibonacciEndpoints at h
  cases ha : rs.head? with
  | none => simp [ha] at h
  | some a =>
    cases hb : rs.getLast? with
    | none => simp [ha,hb] at h
    | some b =>
      simp [ha,hb,Bool.and_eq_true] at h
      exact ⟨a,b,rfl,rfl,h.1.1.1.1.1,h.1.1.1.1.2,h.1.1.1.2,h.1.1.2,h.1.2⟩

open OneBarrelReceiptAdapter

/-- One segment of native execution, with no reinitialization of helpers.
The actual room contact total includes pending debt carried forward. -/
def NativeStep (d : Compact) (r : GameReceipt) (schedule : Nat → Schedule) (x y : Native) : Prop :=
  let c := decode d
  let es := r.events.toList.map RawEvent.decode
  ∃ counts, Metered c es schedule x y counts ∧ FullMatches c r.finalConfig y ∧
    MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) schedule es.length x = some y ∧
    ((List.range c.sites.length).map counts).sum +
       ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =
      (es.map (fun e => cost (e.inlet == 1))).sum +
       ((List.range c.sites.length).map (fun i => debt (x.stages i 0))).sum

theorem instruction_native {d : Compact} {l : Layout} {r : GameReceipt}
    (h : checkInstruction d l r=true) {x : Native}
    (same : FullMatches (decode d) r.initialConfig x) (schedule : Nat → Schedule) :
    ∃ y, NativeStep d r schedule x y := by
  simp only [checkInstruction,Bool.and_eq_true] at h
  obtain ⟨_,y,counts,hist,m,run,balance⟩ := replayCheck_native h.2 same schedule
  exact ⟨y,counts,hist,m,run,balance⟩

inductive NativeChain (d : Compact) (schedule : Nat → Nat → Schedule) :
    Nat → List GameReceipt → Native → Native → Prop
  | done (k x) : NativeChain d schedule k [] x x
  | next (k r rest x y z) : NativeStep d r (schedule k) x y →
      NativeChain d schedule (k+1) rest y z → NativeChain d schedule k (r::rest) x z

def matchHead (d : Compact) : List GameReceipt → Native → Prop
  | [],_ => True
  | r::_,x => FullMatches (decode d) r.initialConfig x

theorem connected_config {a b : GameReceipt} (p : a.finish=b.start) (s : a.expected=b.initial) :
    a.finalConfig=b.initialConfig := by simp [GameReceipt.finalConfig,GameReceipt.initialConfig,p,s]

/-- Every accepted connected receipt chain runs natively with arbitrary
admissible schedules for each segment and any fully matching initial
native state. The same returned native value becomes the next segment
initial value; no hidden helper resets are permitted. -/
theorem native_chain {d : Compact} {l : Layout} {rs : List GameReceipt}
    (h : CheckedChain d l rs) (schedule : Nat → Nat → Schedule) (k : Nat) (x : Native)
    (same : matchHead d rs x) : ∃ y, NativeChain d schedule k rs x y := by
  induction h generalizing k x with
  | nil => exact ⟨x,.done k x⟩
  | single a ha =>
    obtain ⟨y,step⟩ := instruction_native ha same (schedule k)
    exact ⟨y,.next k a [] x y y step (.done (k+1) y)⟩
  | cons a b rest ha hp hs ht ih =>
    obtain ⟨y,step⟩ := instruction_native ha same (schedule k)
    have eq := connected_config hp hs
    have m : matchHead d (b::rest) y := by
      obtain ⟨_,_,m,_,_⟩ := step
      change FullMatches (decode d) b.initialConfig y
      rwa [←eq]
    obtain ⟨z,tail⟩ := ih (k+1) y m
    exact ⟨z,.next k a (b::rest) x y z step tail⟩

theorem fibonacci_native {d : Compact} {l : Layout} {rs : List GameReceipt}
    (h : fibonacciCheck d l rs=true) (schedule : Nat → Nat → Schedule) (x : Native)
    (same : matchHead d rs x) : ∃ y, NativeChain d schedule 0 rs x y :=
  native_chain (fibonacci_check_sound h).1 schedule 0 x same

theorem head_checked {d : Compact} {l : Layout} {rs : List GameReceipt}
    (h : CheckedChain d l rs) {a : GameReceipt} (ha : rs.head?=some a) :
    checkInstruction d l a=true := by
  cases h with
  | nil => simp at ha
  | single r h => simp at ha; subst a; exact h
  | cons r b rest h _ _ _ => simp at ha; subst a; exact h

theorem fibonacci_native_from_rest {d : Compact} {l : Layout} {rs : List GameReceipt}
    (h : fibonacciCheck d l rs=true) (schedule : Nat → Nat → Schedule) :
    ∃ a y, rs.head?=some a ∧ NativeChain d schedule 0 rs (prepare a.initialConfig) y := by
  obtain ⟨checked,a,b,ha,hb,hn,hrom,hi,hhalt,hf⟩ := fibonacci_check_sound h
  have hc := head_checked checked ha
  simp only [checkInstruction,Bool.and_eq_true] at hc
  have initial := replayCheck_prepare hc.2
  have mh : matchHead d rs (prepare a.initialConfig) := by
    cases rs with
    | nil => simp at ha
    | cons r rest => simp at ha; subst a; exact initial
  obtain ⟨y,run⟩ := fibonacci_native h schedule (prepare a.initialConfig) mh
  exact ⟨a,y,ha,run⟩

#print axioms fibonacci_native_from_rest
#print axioms fibonacci_native
#print axioms fibonacci_check_sound
#print axioms capacity_not_checkpoint
#print axioms instruction_native
#print axioms native_chain
#print axioms observedSpec_sound
#print axioms instruction_honesty
#print axioms chain_sound
end MarbleCore.Marbly8Checked
