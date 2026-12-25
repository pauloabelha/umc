import CommandBody
import RAMQuiet

namespace MarbleCore.CommandStatic
open Lean PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions RAMDecoderBody CallerBody WordReady

def groupName (o : Nat) : String :=
  if o=0 then "LOAD" else if o=1 then "STORE" else
  s!"SET{(o-2)/2}{(o-2)%2}"

def group (groups : Array Group) (o : Nat) : Group := getGroup groups (groupName o)
def start (o : Nat) : Certificate.Position :=
  if o=0 then SerialRAMGenerator.loadEntry shape else if o=1 then SerialRAMGenerator.storeEntry shape
  else SerialRAMGenerator.setAddressBitEntry shape ((o-2)/2) ((o-2)%2)

def links (_d : Compact) (l : Layout) (q : Projection) (groups : Array Group) (o : Nat) : Prop :=
  let m:=group groups o
  oneOut m 1=actualPos l q (start o) ∧
  actualPos l q (.exit o)=CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.scanEntry m.callers.size) ∧
  l.ramBase+7808≤oneBase m
instance (d : Compact) (l : Layout) (q : Projection) (groups : Array Group) (o : Nat) :
    Decidable (links d l q groups o) := by unfold links; infer_instance

def separateBank (groups : Array Group) (o i : Nat) (v : Bool) (side : Nat) : Prop :=
  let m:=group groups o
  let w:=BWriteCall.group groups i v
  let r:=BReadCall.group groups i
  disj (oneBase m) (4*m.callers.size) (oneBase w) (4*w.callers.size) ∧
  disj (oneBase m) (4*m.callers.size) (twoBase r side) (BReadCall.width r)
instance (groups : Array Group) (o i : Nat) (v : Bool) (side : Nat) :
    Decidable (separateBank groups o i v side) := by unfold separateBank; infer_instance

def check (d : Compact) (l : Layout) (q : Projection) (groups : Array Group) : Bool :=
  (List.range 10).all (fun o => let m:=group groups o;
    oneCheck (decode d) m && safeBankCheck m &&
    decide (links d l q groups o) &&
    (List.range 8).all (fun i => [false,true].all (fun v =>
      (List.range 2).all (fun side => decide (separateBank groups o i v side)))))

theorem sound {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (h : check d l q groups=true) (o : Nat) (ho : o<10) :
    oneCheck (decode d) (group groups o)=true ∧ safeBankCheck (group groups o)=true ∧ links d l q groups o := by
  unfold check at h
  have z:=List.all_eq_true.mp h o (List.mem_range.mpr ho)
  simp only [Bool.and_eq_true,decide_eq_true_eq] at z
  exact ⟨z.1.1.1,z.1.1.2,z.1.2⟩

theorem separate_sound {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (h : check d l q groups=true) (o i : Nat) (ho : o<10) (hi : i<8) (v : Bool) (side : Nat) (hs : side<2) :
    separateBank groups o i v side := by
  unfold check at h
  have z:=List.all_eq_true.mp h o (List.mem_range.mpr ho)
  simp only [Bool.and_eq_true] at z
  exact of_decide_eq_true (List.all_eq_true.mp (List.all_eq_true.mp
    (List.all_eq_true.mp z.2 i (List.mem_range.mpr hi)) v (by cases v <;> simp)) side (List.mem_range.mpr hs))

#print axioms sound
#print axioms separate_sound
end MarbleCore.CommandStatic
