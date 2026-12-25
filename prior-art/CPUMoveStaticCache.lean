import CPUMoveBody

namespace MarbleCore.CPUMoveStaticCache
open PriorArt FullImportCheck Certificate
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.CPUStaticGroup
open MarbleCore.CPUCanonicalGroup MarbleCore.CPUMoveBody

def regName : Reg → String | .a=>"A" | .b=>"B" | .c=>"C" | .d=>"D"
def regFromName : String → Option Reg
  | "A" => some .a | "B" => some .b | "C" => some .c | "D" => some .d | _ => none

def cacheOne (d : Compact) (l : Layout) (g : Group) : Bool :=
  match regFromName g.register with
  | none => false
  | some r =>
    if g.op=="R" then readCanonicalCheck d l g r g.digit
    else if g.op=="W0" then writeCanonicalCheck d l g r g.digit false
    else if g.op=="W1" then writeCanonicalCheck d l g r g.digit true
    else false

def cacheCheck (d : Compact) (l : Layout) (gs : Array Group) : Bool :=
  (List.range gs.size).all fun i => cacheOne d l gs[i]!

def tag (g : Group) (r : Reg) (k : Nat) (op : String) : Bool :=
  decide (g.register=regName r) && decide (g.digit=k) && decide (g.op=op)

theorem cached_read {d : Compact} {l : Layout} {gs : Array Group}
    (cache : cacheCheck d l gs=true) {i : Nat} (hi : i<gs.size) {r : Reg} {k : Nat}
    (t : tag gs[i]! r k "R"=true) : readCanonicalCheck d l gs[i]! r k=true := by
  have c := List.all_eq_true.mp cache i (List.mem_range.mpr hi)
  simp only [tag,Bool.and_eq_true,decide_eq_true_eq] at t
  simp [cacheOne,t.1.1,t.1.2,t.2,regName,regFromName] at c
  cases r <;> exact c

theorem cached_write {d : Compact} {l : Layout} {gs : Array Group}
    (cache : cacheCheck d l gs=true) {i : Nat} (hi : i<gs.size) {r : Reg} {k : Nat} {b : Bool}
    (t : tag gs[i]! r k (if b then "W1" else "W0")=true) :
    writeCanonicalCheck d l gs[i]! r k b=true := by
  have c := List.all_eq_true.mp cache i (List.mem_range.mpr hi)
  simp only [tag,Bool.and_eq_true,decide_eq_true_eq] at t
  cases r <;> cases b <;> simp_all [cacheOne,regName,regFromName]

def fastWrite (_d : Compact) (gs : Array Group) (p : BitPlan) (dst : Reg) (k : Nat) (b : Bool) : Bool :=
  decide ((if b then p.write1 else p.write0)<gs.size) &&
  decide (writerCaller p b<(writer gs p b).n) &&
  tag (writer gs p b) dst k (if b then "W1" else "W0") &&
  decide (writeResult (writer gs p b) (writerCaller p b)=rawPosition p.finish)

def fastRead (d : Compact) (l : Layout) (gs : Array Group) (p : BitPlan) (src : Input) (k : Nat) : Bool :=
  match src with
  | .reg r =>
    decide (p.readGroup<gs.size) && decide (p.readCaller<gs[p.readGroup]!.n) &&
    tag gs[p.readGroup]! r k "R" &&
    decide (readEntry gs[p.readGroup]! p.readCaller=rawPosition p.start) &&
    decide (readResult gs[p.readGroup]! p.readCaller false=writeEntry (writer gs p false) (writerCaller p false)) &&
    decide (readResult gs[p.readGroup]! p.readCaller true=writeEntry (writer gs p true) (writerCaller p true))
  | .imm pc => readBitCheck d l gs p (.imm pc) k

def fastBit (d : Compact) (l : Layout) (gs : Array Group) (p : BitPlan)
    (src : Input) (dst : Reg) (k : Nat) : Bool :=
  fastRead d l gs p src k && fastWrite d gs p dst k false && fastWrite d gs p dst k true

def fastBody (d : Compact) (l : Layout) (gs : Array Group) (p : BodyPlan)
    (src : Input) (dst : Reg) : Bool :=
  decide (decodeBody p.pc p.op=some (src,dst)) && decide (p.pc<d.entries.size) &&
  decide (p.bits.size=8) && decide (prefixEnd p 8=p.finish) && decide (p.finish=fallthrough d p.pc) &&
  (List.range 8).all (fun k => fastBit d l gs p.bits[k]! src dst k &&
    decide (p.bits[k]!.start=prefixEnd p k))

theorem fastWrite_sound {d : Compact} {l : Layout} {gs : Array Group}
    (cache : cacheCheck d l gs=true) {p : BitPlan} {dst : Reg} {k : Nat} {b : Bool}
    (h : fastWrite d gs p dst k b=true) : writeBitCheck d l gs p dst k b=true := by
  simp only [fastWrite,writeBitCheck,Bool.and_eq_true,decide_eq_true_eq] at h ⊢
  exact ⟨⟨⟨h.1.1.1,h.1.1.2⟩,cached_write cache h.1.1.1 h.1.2⟩,h.2⟩

theorem fastRead_sound {d : Compact} {l : Layout} {gs : Array Group}
    (cache : cacheCheck d l gs=true) {p : BitPlan} {src : Input} {k : Nat}
    (h : fastRead d l gs p src k=true) : readBitCheck d l gs p src k=true := by
  cases src with
  | imm _ => exact h
  | reg r =>
    simp only [fastRead,readBitCheck,Bool.and_eq_true,decide_eq_true_eq] at h ⊢
    exact ⟨⟨⟨⟨⟨h.1.1.1.1.1,h.1.1.1.1.2⟩,
      cached_read cache h.1.1.1.1.1 h.1.1.1.2⟩,h.1.1.2⟩,h.1.2⟩,h.2⟩

theorem fastBit_sound {d : Compact} {l : Layout} {gs : Array Group}
    (cache : cacheCheck d l gs=true) {p : BitPlan} {src : Input} {dst : Reg} {k : Nat}
    (h : fastBit d l gs p src dst k=true) : bitCheck d l gs p src dst k=true := by
  simp only [fastBit,bitCheck,Bool.and_eq_true] at h ⊢
  exact ⟨⟨fastRead_sound cache h.1.1,fastWrite_sound cache h.1.2⟩,fastWrite_sound cache h.2⟩

theorem fastBody_sound {d : Compact} {l : Layout} {gs : Array Group}
    (cache : cacheCheck d l gs=true) {p : BodyPlan} {src : Input} {dst : Reg}
    (h : fastBody d l gs p src dst=true) : bodyCheck d l gs p src dst=true := by
  simp only [fastBody,bodyCheck,Bool.and_eq_true,decide_eq_true_eq] at h ⊢
  refine ⟨h.1, List.all_eq_true.mpr ?_⟩
  intro k hk
  have a := List.all_eq_true.mp h.2 k hk
  simp only [Bool.and_eq_true] at a ⊢
  exact ⟨fastBit_sound cache a.1,a.2⟩

#print axioms fastBody_sound
end MarbleCore.CPUMoveStaticCache
