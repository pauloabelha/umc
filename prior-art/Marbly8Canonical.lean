import Marbly8Halt

/-! A symbolic loader: every physical retained site is labelled by its
source datum or an immutable initialization constant.  The plan is
checked structurally, independent of any actual ROM or register values. -/
namespace MarbleCore.Marbly8Canonical
open PriorArt Certificate HierarchicalReceipt Common FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.ROMReader MarbleCore.Marbly8Halt

inductive Reg where | a | b | c | d
  deriving DecidableEq, Repr
inductive Source where
  | literal (n : Nat)
  | rom (pc : Nat) (field : String) (k : Nat)
  | reg (r : Reg) (k : Nat)
  | mem (addr k : Nat)
  | address (k : Nat)
  deriving DecidableEq, Repr

def evaluate (rom : Array Word) (s : State) : Source → Nat
  | .literal n => n
  | .rom pc field k => let w := rom[pc]!; bit (if field="op" then w.op else w.arg) k
  | .reg r k => bit (match r with | .a => s.a | .b => s.b | .c => s.c | .d => s.d) k
  | .mem a k => bit s.mem[a]! k
  | .address k => bit s.addr k

def cellPlan (v : Source) : List Source :=
  [v,v,.literal 1,.literal 1,.literal 1,.literal 1,.literal 1,.literal 1,
    v,v,.literal 1,.literal 1,v,v,.literal 1,.literal 1]

def writePlan (bits : Array Source) (i : Nat) (v : Source) : Array Source :=
  (cellPlan v).zipIdx.foldl (fun out (x,j) => out.set! (i+j) x) bits

def wordPlan (bits : Array Source) (bases : Array Nat) (v : Nat → Source) : Array Source :=
  (List.range bases.size).foldl (fun out i => writePlan out bases[i]! (v i)) bits

def plan (l : Layout) : Array Source :=
  let z := l.rom.foldl (fun a r =>
    let v := Source.rom r.pc r.field r.k
    (a.set! r.site v).set! (r.site+1) v) (l.template.map Source.literal)
  let z := wordPlan z l.regBases.A (.reg .a)
  let z := wordPlan z l.regBases.B (.reg .b)
  let z := wordPlan z l.regBases.C (.reg .c)
  let z := wordPlan z l.regBases.D (.reg .d)
  let z := (List.range 16).foldl (fun a i => wordPlan a l.memoryBitSites[i]! (.mem i)) z
  (List.range l.addressBitSites.size).foldl (fun a r =>
    let node := r%15+1
    let d := if node<2 then 0 else if node<4 then 1 else if node<8 then 2 else 3
    writePlan a l.addressBitSites[r]! (.address (3-d))) z

private theorem map_writePlan (rom : Array Word) (s : State) (bits : Array Source) (i : Nat) (v : Source) :
    (writePlan bits i v).map (evaluate rom s) =
    writeCell (bits.map (evaluate rom s)) i (evaluate rom s v) := by
  unfold writePlan writeCell
  have h := List.foldl_hom (fun a : Array Source => a.map (evaluate rom s))
    (g₁ := fun a (r : Source × Nat) => a.set! (i+r.2) r.1)
    (g₂ := fun a (r : Source × Nat) => a.set! (i+r.2) (evaluate rom s r.1))
    (l := (cellPlan v).zipIdx) (init := bits) (by
      intro a r
      exact (Array.map_setIfInBounds (f := evaluate rom s)).symm)
  change ((cellPlan v).zipIdx.foldl (fun a r => a.set! (i+r.2) r.1) bits).map (evaluate rom s) = _
  simp only at h
  rw [←h]
  have q := List.foldl_map (f := Prod.map (evaluate rom s) id)
    (g := fun a (r : Nat × Nat) => a.set! (i+r.2) r.1)
    (l := (cellPlan v).zipIdx) (init := bits.map (evaluate rom s))
  rw [List.map_zipIdx] at q
  exact q.symm

private theorem map_wordPlan (rom : Array Word) (s : State) (bits : Array Source)
    (bases : Array Nat) (v : Nat → Source) (x : Nat)
    (hv : ∀ i, evaluate rom s (v i) = bit x i) :
    (wordPlan bits bases v).map (evaluate rom s) =
    writeWord (bits.map (evaluate rom s)) bases x := by
  unfold wordPlan writeWord
  symm
  apply List.foldl_hom
  intro a i
  rw [map_writePlan,hv]

private theorem plan_rom (l : Layout) (rom : Array Word) (s : State) :
    (l.rom.foldl (fun a r =>
      let v := Source.rom r.pc r.field r.k
      (a.set! r.site v).set! (r.site+1) v) (l.template.map Source.literal)).map (evaluate rom s)
    = l.rom.foldl (fun a r =>
      let w := rom[r.pc]!
      let v := bit (if r.field="op" then w.op else w.arg) r.k
      (a.set! r.site v).set! (r.site+1) v) l.template := by
  rw [←Array.foldl_toList,←Array.foldl_toList]
  have h := List.foldl_hom (fun a : Array Source => a.map (evaluate rom s))
    (g₁ := fun a (r : RomCopy) => (a.set! r.site (.rom r.pc r.field r.k)).set! (r.site+1) (.rom r.pc r.field r.k))
    (g₂ := fun a (r : RomCopy) => let w := rom[r.pc]!; let v := bit (if r.field="op" then w.op else w.arg) r.k; (a.set! r.site v).set! (r.site+1) v)
    (l := l.rom.toList) (init := l.template.map Source.literal) (by
      intro a r
      simp only [Array.set!,Array.map_setIfInBounds,evaluate])
  simp only at h
  rw [←h,Array.map_map]
  simp [Function.comp_def,evaluate]

theorem canonical_plan (l : Layout) (rom : Array Word) (s : State) :
    (plan l).map (evaluate rom s) = canonical l rom s := by
  unfold plan canonical
  rw [←List.foldl_hom (f := fun a : Array Source => a.map (evaluate rom s))
    (g₁ := fun a r => let node := r%15+1
        let d := if node<2 then 0 else if node<4 then 1 else if node<8 then 2 else 3
        writePlan a l.addressBitSites[r]! (.address (3-d)))
    (g₂ := fun a r => let node := r%15+1
        let d := if node<2 then 0 else if node<4 then 1 else if node<8 then 2 else 3
        writeCell a l.addressBitSites[r]! (bit s.addr (3-d)))
    (by intro a r; simp only [map_writePlan,evaluate])]
  rw [←List.foldl_hom (f := fun a : Array Source => a.map (evaluate rom s))
    (g₁ := fun a i => wordPlan a l.memoryBitSites[i]! (.mem i))
    (g₂ := fun a i => writeWord a l.memoryBitSites[i]! s.mem[i]!)
    (by intro a i; exact (map_wordPlan rom s a _ _ _ (by intro; rfl)).symm)]
  rw [map_wordPlan rom s _ _ _ s.d (by intro; rfl),
      map_wordPlan rom s _ _ _ s.c (by intro; rfl),
      map_wordPlan rom s _ _ _ s.b (by intro; rfl),
      map_wordPlan rom s _ _ _ s.a (by intro; rfl),
      plan_rom]
/-- A local-ready slice is proven by evaluating a symbolic ownership check. -/
def sliceCheck (p : Array Source) (base : Nat) (expected : List Source) : Bool :=
  decide ((p.extract base (base+expected.length)).toList = expected)

theorem slice_sound {l : Layout} {base : Nat} {expected : List Source}
    (h : sliceCheck (plan l) base expected = true) (rom : Array Word) (s : State) :
    ((canonical l rom s).toList.drop base).take expected.length =
      expected.map (evaluate rom s) := by
  unfold sliceCheck at h
  simp only [decide_eq_true_eq,Array.toList_extract,List.extract,Nat.add_sub_cancel_left] at h
  rw [←canonical_plan,Array.toList_map,←List.map_drop,←List.map_take,h]

def readerPlan (r : RomCopy) : List Source :=
  [.rom r.pc r.field r.k,.rom r.pc r.field r.k,.literal 1,.literal 1]

def readerCheck (p : Array Source) (r : RomCopy) : Bool :=
  sliceCheck p r.site (readerPlan r)

def bankCheck (p : Array Source) (bases : Array Nat) (v : Nat → Source) : Bool :=
  (List.range bases.size).all (fun k => sliceCheck p bases[k]! (cellPlan (v k)))

def addressSource (r : Nat) : Source :=
  let node := r%15+1
  let d := if node<2 then 0 else if node<4 then 1 else if node<8 then 2 else 3
  .address (3-d)

def registersCheck (p : Array Source) (l : Layout) : Bool :=
  bankCheck p l.regBases.A (.reg .a) && bankCheck p l.regBases.B (.reg .b) &&
  bankCheck p l.regBases.C (.reg .c) && bankCheck p l.regBases.D (.reg .d)

def memoryCheck (p : Array Source) (l : Layout) : Bool :=
  (List.range 16).all (fun i => bankCheck p l.memoryBitSites[i]! (.mem i)) &&
  (List.range l.addressBitSites.size).all (fun i =>
    sliceCheck p l.addressBitSites[i]! (cellPlan (addressSource i)))

/-- Literal auxiliary slots are independent of all runtime values. -/
def auxiliaryCheck (p : Array Source) (l : Layout) : Bool :=
  (List.range 8).all (fun i =>
    sliceCheck p (364*i+32) (RegisterFlagLogicData.markerReady.map Source.literal)) &&
    sliceCheck p 15904 ((l.template.extract 15904 l.template.size).toList.map Source.literal)

def checkCanonical (d : Compact) (l : Layout) : Bool :=
  let p := plan l
  p.size == d.siteCount && l.rom.all (readerCheck p) &&
    registersCheck p l && memoryCheck p l && auxiliaryCheck p l &&
    decide d.entries.toList.Nodup

theorem canonical_length {d : Compact} {l : Layout}
    (h : checkCanonical d l=true) (rom : Array Word) (s : State) :
    (canonical l rom s).toList.length=(decode d).sites.length := by
  simp only [checkCanonical,Bool.and_eq_true,beq_iff_eq,decide_eq_true_eq] at h
  simp [←canonical_plan,decode,h.1.1.1.1.1]

theorem reader_ready {l : Layout} {d : Compact} {r : RomCopy}
    (h : checkCanonical d l=true) (hr : r ∈ l.rom)
    (rom : Array Word) (s : State) :
    ((canonical l rom s).toList.drop r.site).take 4 =
      localState (evaluate rom s (.rom r.pc r.field r.k) == 1) := by
  simp only [checkCanonical,Bool.and_eq_true] at h
  obtain ⟨i,hi,eq⟩ := Array.mem_iff_getElem.mp hr
  have hc := (Array.all_eq_true.mp h.1.1.1.1.2) i hi
  rw [eq] at hc
  have q := slice_sound hc rom s
  change ((canonical l rom s).toList.drop r.site).take 4 = [_,_,1,1] at q
  have bitRange : evaluate rom s (.rom r.pc r.field r.k)=0 ∨
      evaluate rom s (.rom r.pc r.field r.k)=1 := by
    unfold evaluate bit
    exact Nat.mod_two_eq_zero_or_one _
  change ((canonical l rom s).toList.drop r.site).take 4 =
    [_,_,1,1]
  rcases bitRange with z|z <;> simp [q,z]

theorem bank_sound {l : Layout} {bases : Array Nat} {v : Nat → Source}
    (h : bankCheck (plan l) bases v = true) (k : Nat) (hk : k<bases.size)
    (rom : Array Word) (s : State) :
    ((canonical l rom s).toList.drop bases[k]!).take 16 =
      [evaluate rom s (v k),evaluate rom s (v k),1,1,1,1,1,1,
       evaluate rom s (v k),evaluate rom s (v k),1,1,
       evaluate rom s (v k),evaluate rom s (v k),1,1] :=
  slice_sound (List.all_eq_true.mp h k (List.mem_range.mpr hk)) rom s

theorem register_ready {d : Compact} {l : Layout} (h : checkCanonical d l=true)
    (r : Reg) (k : Nat) (hk : k<(match r with
      | .a => l.regBases.A | .b => l.regBases.B | .c => l.regBases.C | .d => l.regBases.D).size)
    (rom : Array Word) (s : State) :
    ((canonical l rom s).toList.drop ((match r with
      | .a => l.regBases.A | .b => l.regBases.B | .c => l.regBases.C | .d => l.regBases.D)[k]!)).take 16 =
      (cellPlan (.reg r k)).map (evaluate rom s) := by
  simp only [checkCanonical,Bool.and_eq_true,registersCheck] at h
  have a := h.1.1.1.2
  cases r with
  | a => exact bank_sound a.1.1.1 k hk rom s
  | b => exact bank_sound a.1.1.2 k hk rom s
  | c => exact bank_sound a.1.2 k hk rom s
  | d => exact bank_sound a.2 k hk rom s

theorem memory_ready {d : Compact} {l : Layout} (h : checkCanonical d l=true)
    (i k : Nat) (hi : i<16) (hk : k<l.memoryBitSites[i]!.size)
    (rom : Array Word) (s : State) :
    ((canonical l rom s).toList.drop (l.memoryBitSites[i]![k]!)).take 16 =
      (cellPlan (.mem i k)).map (evaluate rom s) := by
  simp only [checkCanonical,Bool.and_eq_true,memoryCheck] at h
  exact bank_sound (List.all_eq_true.mp h.1.1.2.1 i (List.mem_range.mpr hi)) k hk rom s

theorem address_ready {d : Compact} {l : Layout} (h : checkCanonical d l=true)
    (i : Nat) (hi : i<l.addressBitSites.size) (rom : Array Word) (s : State) :
    ((canonical l rom s).toList.drop l.addressBitSites[i]!).take 16 =
      (cellPlan (addressSource i)).map (evaluate rom s) := by
  simp only [checkCanonical,Bool.and_eq_true,memoryCheck] at h
  exact slice_sound (List.all_eq_true.mp h.1.1.2.2 i (List.mem_range.mpr hi)) rom s

theorem entry_nodup {d : Compact} {l : Layout} (h : checkCanonical d l=true) :
    d.entries.toList.Nodup := by
  simp only [checkCanonical,Bool.and_eq_true,decide_eq_true_eq] at h
  exact h.2

theorem op_reader_ready {l : Layout} {d : Compact} {pc k base : Nat}
    (h : checkCanonical d l=true) (hr : hasOpReader l pc k base=true)
    (rom : Array Word) (s : State) :
    ((canonical l rom s).toList.drop base).take 4 =
      localState (bit rom[pc]!.op k == 1) := by
  unfold hasOpReader at hr
  obtain ⟨i,hi,hr⟩ := Array.any_eq_true.mp hr
  simp only [Bool.and_eq_true,beq_iff_eq] at hr
  have q := reader_ready h (Array.getElem_mem hi) rom s
  rw [hr.1.1.1,hr.1.1.2,hr.1.2,hr.2] at q
  simpa [evaluate] using q

theorem arg_reader_ready {l : Layout} {d : Compact} {pc k base : Nat}
    (h : checkCanonical d l=true)
    (hr : l.rom.any (fun x=>x.pc==pc && x.field=="arg" && x.k==k && x.site==base)=true)
    (rom : Array Word) (s : State) :
    ((canonical l rom s).toList.drop base).take 4 =
      localState (bit rom[pc]!.arg k == 1) := by
  obtain ⟨i,hi,hr⟩ := Array.any_eq_true.mp hr
  simp only [Bool.and_eq_true,beq_iff_eq] at hr
  have q := reader_ready h (Array.getElem_mem hi) rom s
  rw [hr.1.1.1,hr.1.1.2,hr.1.2,hr.2] at q
  simpa [evaluate] using q

theorem bit_mod16 (x k : Nat) (h : k<4) :
    bit (x%16) k = bit x k := by
  have z : k=0 ∨ k=1 ∨ k=2 ∨ k=3 := by omega
  rcases z with rfl|rfl|rfl|rfl <;> simp [bit] <;> omega

theorem halt_ready {l : Layout} {d : Compact} {q : HaltPath}
    (h : checkCanonical d l=true) (hc : haltCheck d l q=true)
    (rom : Array Word) (s : State) (z : rom[q.pc]!.op=0) :
    zeroReady q (canonical l rom s).toList := by
  simp only [haltCheck,Bool.and_eq_true,decide_eq_true_eq] at hc
  unfold zeroReady
  have a := op_reader_ready h hc.1.1.1.1.1.1.1.2 rom s
  have b := op_reader_ready h hc.1.1.1.1.1.1.2 rom s
  have c := op_reader_ready h hc.1.1.1.1.1.2 rom s
  have d := op_reader_ready h hc.1.1.1.1.2 rom s
  simp [z,bit] at a b c d
  exact ⟨a,b,c,d⟩

theorem canonical_halt {l : Layout} {d : Compact} {q : HaltPath}
    (h : checkCanonical d l=true) (hc : protectedHaltCheck d l q=true)
    (rom : Array Word) (s : State) (z : rom[q.pc]!.op=0) :
    FirstExit (Certificate.advance (decode d)) (fun s => checkpoint d s=true)
      ⟨entryAt q.a,(canonical l rom s).toList⟩
      ⟨.exit 0,(canonical l rom s).toList⟩ 32 := by
  have ht := hc
  simp only [protectedHaltCheck,Bool.and_eq_true] at ht
  have hh := ht.1.1.1.1
  exact halt_checkpoint_uniform hc (canonical_length h rom s) (halt_ready h hh rom s z)

theorem flags_ready {d : Compact} {l : Layout} (h : checkCanonical d l=true)
    (i : Nat) (hi : i<8) (rom : Array Word) (s : State) :
    ((canonical l rom s).toList.drop (364*i+32)).take RegisterFlagLogicData.markerReady.length =
      RegisterFlagLogicData.markerReady := by
  simp only [checkCanonical,Bool.and_eq_true,auxiliaryCheck] at h
  have q := slice_sound (List.all_eq_true.mp h.1.2.1 i (List.mem_range.mpr hi)) rom s
  simpa [List.map_map,Function.comp_def,evaluate] using q

theorem markers_ready {d : Compact} {l : Layout} (h : checkCanonical d l=true)
    (rom : Array Word) (s : State) :
    ((canonical l rom s).toList.drop 15904).take (l.template.extract 15904 l.template.size).size =
      (l.template.extract 15904 l.template.size).toList := by
  simp only [checkCanonical,Bool.and_eq_true,auxiliaryCheck] at h
  have q := slice_sound h.1.2.2 rom s
  simpa [List.map_map,Function.comp_def,evaluate] using q

/-- An ownership certificate says all occurrences of a given Source lie
within a single ready slice.  It is checked on the symbolic image. -/
def ownsCheck (p : Array Source) (base : Nat) (expected : List Source)
    (target : Source) : Bool :=
  sliceCheck p base expected &&
    ((p.extract 0 base).toList ++ (p.extract (base+expected.length) p.size).toList).all
      (fun x => decide (x ≠ target))

theorem canonical_ext {l : Layout} {rom rom' : Array Word} {s s' : State}
    (h : ∀ x∈(plan l).toList, evaluate rom s x=evaluate rom' s' x) :
    canonical l rom s=canonical l rom' s' := by
  rw [←canonical_plan,←canonical_plan]
  have eq := List.map_congr_left h
  rw [←Array.toList_map,←Array.toList_map] at eq
  exact Array.toList_inj.mp eq

theorem canonical_patch {l : Layout} {base : Nat} {expected : List Source} {target : Source}
    (h : ownsCheck (plan l) base expected target=true) {rom : Array Word} {s s' : State}
    (unchanged : ∀ x, x≠target → evaluate rom s x=evaluate rom s' x) :
    (canonical l rom s').toList =
      (canonical l rom s).toList.take base ++ expected.map (evaluate rom s') ++
        (canonical l rom s).toList.drop (base+expected.length) := by
  let p := (plan l).toList
  simp only [ownsCheck,Bool.and_eq_true] at h
  have sl := h.1
  simp only [sliceCheck,decide_eq_true_eq,Array.toList_extract,List.extract,Nat.add_sub_cancel_left] at sl
  have s1 : ((plan l).extract 0 base).toList = p.take base := by
    simp [Array.toList_extract,p]
  have s2 : ((plan l).extract (base+expected.length) (plan l).size).toList =
      p.drop (base+expected.length) := by
    rw [Array.toList_extract]
    change (p.drop (base+expected.length)).take ((plan l).size-(base+expected.length))=_
    apply List.take_of_length_le
    simp [p]
  rw [s1,s2] at h
  have sameA : (p.take base).map (evaluate rom s)=(p.take base).map (evaluate rom s') :=
    List.map_congr_left (by
      intro x hx
      exact unchanged x (of_decide_eq_true (List.all_eq_true.mp h.2 x (List.mem_append_left _ hx))))
  have sameB : (p.drop (base+expected.length)).map (evaluate rom s)=
      (p.drop (base+expected.length)).map (evaluate rom s') :=
    List.map_congr_left (by
      intro x hx
      exact unchanged x (of_decide_eq_true (List.all_eq_true.mp h.2 x (List.mem_append_right _ hx))))
  have decomp : p = p.take base ++ expected ++ p.drop (base+expected.length) := by
    calc
      p = p.take base ++ p.drop base := (List.take_append_drop base p).symm
      _ = p.take base ++ ((p.drop base).take expected.length ++ (p.drop base).drop expected.length) := by
        rw [List.take_append_drop expected.length (p.drop base)]
      _ = _ := by rw [sl,List.drop_drop,List.append_assoc]
  rw [←canonical_plan,←canonical_plan,Array.toList_map,Array.toList_map,
      ←List.map_take,←List.map_drop]
  change p.map (evaluate rom s') = _ ++ _ ++ _
  rw [sameA,sameB]
  simpa only [List.map_append] using congrArg (List.map (evaluate rom s')) decomp

def regValue (s : State) : Reg → Nat
  | .a => s.a | .b => s.b | .c => s.c | .d => s.d

def setReg (s : State) (r : Reg) (v : Nat) : State :=
  match r with
  | .a => {s with a:=v} | .b => {s with b:=v} | .c => {s with c:=v} | .d => {s with d:=v}

/-- Changing one logical register bit, preserving every other source
bit, is precisely replacement of its statically owned cell. -/
theorem canonical_register_patch {l : Layout} {r : Reg} {k base : Nat}
    (h : ownsCheck (plan l) base (cellPlan (.reg r k)) (.reg r k)=true)
    (rom : Array Word) (s : State) (value : Nat)
    (unchanged : ∀ j, j≠k → bit (regValue s r) j=bit value j) :
    (canonical l rom (setReg s r value)).toList =
      (canonical l rom s).toList.take base ++ RegisterCell.readyState (bit value k==1) ++
      (canonical l rom s).toList.drop (base+16) := by
  have eq := canonical_patch h (rom:=rom) (s:=s) (s':=setReg s r value) (by
    intro x hx
    cases x with
    | literal _ => rfl
    | rom _ _ _ => rfl
    | reg rr j =>
      cases r <;> cases rr <;> simp_all [evaluate,regValue,setReg]
    | mem _ _ => cases r <;> rfl
    | address _ => cases r <;> rfl)
  have b : bit value k=0 ∨ bit value k=1 := by
    unfold bit
    exact Nat.mod_two_eq_zero_or_one _
  cases r <;> rcases b with z|z <;> simpa [cellPlan,setReg,evaluate,RegisterCell.readyState,z] using eq

/-- Toggle exactly the requested bit if its previous value differs. -/
def setBitValue (x k : Nat) (b : Bool) : Nat :=
  if x.testBit k=b then x else x ^^^ 2^k

theorem bit_testBit (x k : Nat) : (x.testBit k).toNat=bit x k := by
  rw [Nat.testBit_eq_decide_div_mod_eq]
  have h : bit x k=0 ∨ bit x k=1 := Nat.mod_two_eq_zero_or_one _
  change (decide (bit x k=1)).toNat=bit x k
  rcases h with h|h <;> simp [h]

theorem setBitValue_other (x k j : Nat) (b : Bool) (ne : j≠k) :
    bit x j=bit (setBitValue x k b) j := by
  rw [←bit_testBit,←bit_testBit]
  unfold setBitValue
  split
  · rfl
  · simp [Nat.testBit_xor,Ne.symm ne]

theorem setBitValue_at (x k : Nat) (b : Bool) :
    bit (setBitValue x k b) k=b.toNat := by
  rw [←bit_testBit]
  unfold setBitValue
  split
  · rename_i h; rw [h]
  · rename_i h
    simp only [Nat.testBit_xor,Nat.testBit_two_pow,decide_true]
    cases hx : x.testBit k <;> cases b <;> simp_all

theorem canonical_register_bit {l : Layout} {r : Reg} {k base : Nat}
    (h : ownsCheck (plan l) base (cellPlan (.reg r k)) (.reg r k)=true)
    (rom : Array Word) (s : State) (b : Bool) :
    (canonical l rom (setReg s r (setBitValue (regValue s r) k b))).toList =
      (canonical l rom s).toList.take base ++ RegisterCell.readyState b ++
        (canonical l rom s).toList.drop (base+16) := by
  rw [canonical_register_patch h rom s _ (fun j hj => setBitValue_other _ _ _ _ hj),
      setBitValue_at]
  cases b <;> rfl

def regBases (l : Layout) : Reg → Array Nat
  | .a => l.regBases.A | .b => l.regBases.B | .c => l.regBases.C | .d => l.regBases.D

def registerOwnCheck (l : Layout) : Bool :=
  let p := plan l
  [.a,.b,.c,.d].all (fun r : Reg =>
    (List.range (regBases l r).size).all (fun k =>
      ownsCheck p (regBases l r)[k]! (cellPlan (.reg r k)) (.reg r k)))

theorem register_owns {l : Layout} (h : registerOwnCheck l=true)
    (r : Reg) (k : Nat) (hk : k<(regBases l r).size) :
    ownsCheck (plan l) (regBases l r)[k]! (cellPlan (.reg r k)) (.reg r k)=true := by
  exact List.all_eq_true.mp (List.all_eq_true.mp h r (by cases r <;> simp)) k (List.mem_range.mpr hk)

/-- Logical partial byte update used by a per-bit instruction proof. -/
def writeLowBits : Nat → Nat → Nat → Nat
  | 0,x,_ => x
  | n+1,x,y => setBitValue (writeLowBits n x y) n (y.testBit n)

theorem writeLowBits_at (n x y j : Nat) :
    bit (writeLowBits n x y) j=if j<n then bit y j else bit x j := by
  induction n with
  | zero => simp [writeLowBits]
  | succ n ih =>
    by_cases e : j=n
    · subst j
      simp [writeLowBits,setBitValue_at,bit_testBit]
    · rw [writeLowBits,←setBitValue_other _ _ _ _ e,ih]
      by_cases lt : j<n <;> simp [lt,show (j<n+1) ↔ j<n by omega]

theorem writeLowBits_byte (x y : Nat) (hx : x<256) (hy : y<256) :
    writeLowBits 8 x y=y := by
  apply Nat.eq_of_testBit_eq
  intro i
  have e := writeLowBits_at 8 x y i
  by_cases h : i<8
  · simp [h,←bit_testBit] at e
    cases hl : (writeLowBits 8 x y).testBit i <;> cases hr : y.testBit i <;> simp_all
  · simp [h,←bit_testBit] at e
    have a : x.testBit i=false := by
      have p : 256 ≤ 2^i := Nat.pow_le_pow_right (by decide : 0<2) (by omega : 8≤i)
      apply Nat.testBit_lt_two_pow
      omega
    have b : y.testBit i=false := by
      have p : 256 ≤ 2^i := Nat.pow_le_pow_right (by decide : 0<2) (by omega : 8≤i)
      apply Nat.testBit_lt_two_pow
      omega
    cases hl : (writeLowBits 8 x y).testBit i <;> simp_all

/-- Exact final-image criterion: no need to reason about the loader's
write ordering again. Each symbolic source label at each physical site
must evaluate to the actual observed final retained state. -/
theorem canonical_of_sites {l : Layout} {rom : Array Word} {s : State} {z : List Nat}
    (hsize : z.length=(plan l).size)
    (h : ∀ i (hi : i<(plan l).size), z[i]?=some (evaluate rom s (plan l)[i])) :
    z=(canonical l rom s).toList := by
  rw [←canonical_plan,Array.toList_map]
  apply List.ext_getElem?
  intro i
  by_cases hi : i<(plan l).size
  · rw [h i hi,List.getElem?_map,Array.getElem?_toList,Array.getElem?_eq_getElem hi]
    rfl
  · have a : z[i]?=none := List.getElem?_eq_none_iff.mpr (by omega)
    have b : (plan l)[i]?=none := Array.getElem?_eq_none_iff.mpr (by omega)
    simp [a,List.getElem?_map,Array.getElem?_toList,b]

/-- The projected loader has no PC or fault data bits; these are
observed separately in the position checkpoint, so terminal kinds do
not alter retained data. -/
theorem canonical_control_irrelevant (l : Layout) (rom : Array Word) (s : State)
    (pc : Option Nat) (fault : Bool) :
    canonical l rom {s with pc:=pc,fault:=fault}=canonical l rom s := by
  apply canonical_ext
  intro x _
  cases x <;> rfl

def memOwnCheck (l : Layout) : Bool :=
  let p := plan l
  (List.range l.memoryBitSites.size).all (fun addr =>
    (List.range l.memoryBitSites[addr]!.size).all (fun k =>
      ownsCheck p l.memoryBitSites[addr]![k]! (cellPlan (.mem addr k)) (.mem addr k)))

theorem mem_owns {l : Layout} (h : memOwnCheck l=true)
    (a k : Nat) (ha : a<l.memoryBitSites.size) (hk : k<l.memoryBitSites[a]!.size) :
    ownsCheck (plan l) l.memoryBitSites[a]![k]! (cellPlan (.mem a k)) (.mem a k)=true :=
  List.all_eq_true.mp (List.all_eq_true.mp h a (List.mem_range.mpr ha)) k (List.mem_range.mpr hk)

theorem canonical_mem_patch {l : Layout} {a k base : Nat}
    (h : ownsCheck (plan l) base (cellPlan (.mem a k)) (.mem a k)=true)
    (rom : Array Word) (s : State) (ha : a<s.mem.size) (b : Bool) :
    (canonical l rom {s with mem := s.mem.set! a (setBitValue s.mem[a]! k b)}).toList =
      (canonical l rom s).toList.take base ++ RegisterCell.readyState b ++
      (canonical l rom s).toList.drop (base+16) := by
  have evalNew : (s.mem.set! a (setBitValue s.mem[a]! k b))[a]!
      = setBitValue s.mem[a]! k b := by
    rw [getElem!_pos _ _ (by simpa [Array.set!,Array.size_setIfInBounds] using ha)]
    unfold Array.set!
    simp [ha]
  have others (q : Nat) (ne : q≠a) :
      (s.mem.set! a (setBitValue s.mem[a]! k b))[q]! = s.mem[q]! := by
    simp only [Array.getElem!_eq_getD,Array.getD_eq_getD_getElem?,Array.set!,Array.getElem?_setIfInBounds,if_neg (Ne.symm ne)]
  have eq := canonical_patch h (rom:=rom) (s:=s)
    (s':={s with mem:=s.mem.set! a (setBitValue s.mem[a]! k b)}) (by
      intro x nx
      cases x with
      | mem q j =>
        by_cases same : q=a
        · subst q
          have ne : j≠k := by intro z; subst j; exact nx rfl
          simp only [evaluate,evalNew]
          exact setBitValue_other _ _ _ _ ne
        · simp only [evaluate,others q same]
      | _ => rfl)
  simp only [cellPlan,List.map_cons,List.map_nil,evaluate] at eq
  rw [evalNew,setBitValue_at] at eq
  cases b <;> exact eq

#print axioms canonical_of_sites
#print axioms canonical_control_irrelevant
#print axioms canonical_mem_patch
#print axioms writeLowBits_at
#print axioms writeLowBits_byte
#print axioms canonical_register_bit
#print axioms register_owns
#print axioms canonical_ext
#print axioms canonical_patch
#print axioms canonical_register_patch
#print axioms canonical_plan
#print axioms canonical_halt
#print axioms flags_ready
#print axioms markers_ready
#print axioms reader_ready
#print axioms register_ready
#print axioms memory_ready
#print axioms address_ready
#print axioms entry_nodup
end MarbleCore.Marbly8Canonical
