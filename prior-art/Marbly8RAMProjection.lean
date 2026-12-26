import Marbly8Checked
import SerialGeneralNative

/-! Structural RAM projection binding the actual CPU's fixed wire region
to the proved serial baseline. No exterior B data copies are instantiated.
The projected outer read/write entries and completion rails are supplied
as concrete resolved addresses from static elaboration. Soundness here
is exact wire equality plus accepted ISA receipt; it does not prove
existence of all caller- or program-level traversals. -/
namespace MarbleCore.Marbly8RAMProjection
open Lean PriorArt Certificate FullImportCheck
open MarbleCore.Marbly8Checked

structure Projection where
  readEntries : Array Nat
  writeEntries : Array Nat
  exitEntries : Array Int
  rawEntries : Array Nat
  deriving FromJson

structure RawExit where
  name : String
  port : Int
  deriving FromJson

structure RawProjection where
  ramPortProjection : Array (Array Nat)
  ramExitProjection : Array RawExit
  rawLoadEntry : Nat
  rawStoreEntry : Nat
  setEntries : Array (Array Nat)
  deriving FromJson

def normalize (r : RawProjection) : Projection :=
  ⟨r.ramPortProjection.map (fun p => p[0]!),
    r.ramPortProjection.flatMap (fun p => #[p[1]!,p[2]!]),
    r.ramExitProjection.map (·.port),
    #[r.rawLoadEntry,r.rawStoreEntry] ++ r.setEntries.flatten⟩

def formatCheck (r : RawProjection) : Bool :=
  r.ramPortProjection.size == 8 && r.ramPortProjection.all (fun a => a.size==3) &&
  r.ramExitProjection.map (·.name) ==
    #["LOAD","STORE","SET00","SET01","SET10","SET11","SET20","SET21","SET30","SET31"] &&
  r.setEntries.size==4 && r.setEntries.all (fun a => a.size==2)

def shape : SerialRAMGenerator.Shape := ⟨4,8⟩

def encode (p : Certificate.Position) : Int :=
  match p with
  | .inlet s i => Int.ofNat (2*s+i)
  | .exit e => -2-Int.ofNat e

def project (l : Layout) (q : Projection) : Certificate.Position → Int
  | .exit e => q.exitEntries[e]!
  | .inlet i p =>
    if i<7808 then Int.ofNat (2*(l.ramBase+i)+p)
    else
      let b := (i-7808)/16
      let op := 2*((i-7808)%16)+p
      Int.ofNat (if op=3 then q.readEntries[b]! else
        q.writeEntries[2*b+(if op=19 then 0 else 1)]!)

def baselineEntries : List Certificate.Position :=
  [SerialRAMGenerator.loadEntry shape,SerialRAMGenerator.storeEntry shape] ++
    ((List.range 4).flatMap fun d =>
      [SerialRAMGenerator.setAddressBitEntry shape d 0,SerialRAMGenerator.setAddressBitEntry shape d 1])

def region (l : Layout) (q : Projection) : List Int :=
  ((SerialRAMGenerator.layout shape).sites.take 7808).flatMap
    (fun s => s.wires.map (project l q))

def regionCheck (d : Compact) (l : Layout) (q : Projection) : Bool :=
  q.readEntries.size==8 && q.writeEntries.size==16 &&
  q.exitEntries.size==10 && q.rawEntries.size==10 &&
  l.ramBase+7808≤d.siteCount &&
  q.readEntries.all (·<2*d.siteCount) &&
  q.writeEntries.all (·<2*d.siteCount) &&
  q.exitEntries.all (rawValid d.siteCount) &&
  q.rawEntries.toList.map Int.ofNat == baselineEntries.map (project l q) &&
  ((d.wire.toList.drop (3*l.ramBase)).take (3*7808) == region l q)

theorem region_sound {d : Compact} {l : Layout} {q : Projection} (h : regionCheck d l q = true) :
    ((d.wire.toList.drop (3*l.ramBase)).take (3*7808)) = region l q ∧
    q.rawEntries.toList.map Int.ofNat = baselineEntries.map (project l q) := by
  simp only [regionCheck,Bool.and_eq_true,beq_iff_eq] at h
  exact ⟨h.2,h.1.2⟩

def checkRAMInstruction (d : Compact) (l : Layout) (q : Projection) (r : GameReceipt) : Bool :=
  regionCheck d l q && checkInstruction d l r

theorem checked_ram_region {d : Compact} {l : Layout} {q : Projection} {r : GameReceipt}
    (h : checkRAMInstruction d l q r = true) :
    ((d.wire.toList.drop (3*l.ramBase)).take (3*7808)) = region l q ∧
    q.rawEntries.toList.map Int.ofNat = baselineEntries.map (project l q) ∧
    checkInstruction d l r = true := by
  simp only [checkRAMInstruction,Bool.and_eq_true] at h
  exact ⟨(region_sound h.1).1,(region_sound h.1).2,h.2⟩

open OneBarrelReceiptAdapter

/-- The same explicitly projected CPU RAM and actual accepted leaf receipt
carry the modeled native traversal for every admitted schedule; no
caller's output is manufactured by this adapter. -/
theorem checked_ram_native {d : Compact} {l : Layout} {q : Projection} {r : GameReceipt}
    (h : checkRAMInstruction d l q r = true) {x : Native}
    (same : FullMatches (decode d) r.initialConfig x) (schedule : Nat → Schedule) :
    ((d.wire.toList.drop (3*l.ramBase)).take (3*7808)) = region l q ∧
    ∃ y, NativeStep d r schedule x y := by
  obtain ⟨regionEq,_,checked⟩ := checked_ram_region h
  exact ⟨regionEq,instruction_native checked same schedule⟩

#print axioms region_sound
#print axioms checked_ram_region
#print axioms checked_ram_native
end MarbleCore.Marbly8RAMProjection
