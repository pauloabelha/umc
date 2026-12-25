import Marbly8CanonicalAddress
import WordReady
import Marbly8RAMProjection
set_option maxRecDepth 4096
set_option maxHeartbeats 1000000
namespace MarbleCore.Marbly8Canonical
open PriorArt Certificate HierarchicalReceipt Common FullImportCheck
open MarbleCore.Marbly8Checked

def isRAM : Source → Bool
  | .address _ | .mem _ _ => true
  | _ => false

def ramRegionPlan (l : Layout) : List Source :=
  addressRegionPlan l ++ (List.range 16).flatMap (fun a =>
    (List.range 8).flatMap (fun k => cellPlan (.mem a k)))

def ramOwnCheck (l : Layout) : Bool :=
  l.addressBitSites.size==360 &&
  regionOwnCheck (plan l) l.ramBase (ramRegionPlan l) isRAM

theorem canonical_RAM_patch {l : Layout} (h : ramOwnCheck l=true)
    (rom : Array Word) (s : State) (a : Nat) (mem : Array Nat) :
    (canonical l rom {s with addr:=a,mem:=mem}).toList =
      (canonical l rom s).toList.take l.ramBase ++
      (ramRegionPlan l).map (evaluate rom {s with addr:=a,mem:=mem}) ++
      (canonical l rom s).toList.drop (l.ramBase+(ramRegionPlan l).length) := by
  simp only [ramOwnCheck,Bool.and_eq_true] at h
  exact canonical_region_patch h.2 (by intro x h; cases x <;> simp_all [isRAM,evaluate])

open MarbleCore.Marbly8RAMProjection MarbleCore.RAMDecoderBody MarbleCore.RAMRegions
open MarbleCore.WordReady MarbleCore.CallerBody MarbleCore.SerialRAMGenerator

def ramSymbol (r : Nat) : Source :=
  if r<360 then addressSource r
  else if r<488 then .mem ((r-360)/8) ((r-360)%8)
  else .reg .b (r-488)

def ramBits (rom : Array Word) (s : State) : List Bool :=
  (List.range 496).map (fun r => evaluate rom s (ramSymbol r)==1)

theorem ramBits_at (rom : Array Word) (s : State) (r : Nat) (hr : r<496) :
    (ramBits rom s)[r]?=some (evaluate rom s (ramSymbol r)==1) := by
  simp [ramBits,hr]

theorem ramBits_bang (rom : Array Word) (s : State) (r : Nat) (hr : r<496) :
    (ramBits rom s)[r]! = (evaluate rom s (ramSymbol r)==1) := by
  have q := ramBits_at rom s r hr
  rw [getElem!_pos _ _ (by simpa only [ramBits,List.length_map,List.length_range] using hr)]
  obtain ⟨_,q⟩ := List.getElem?_eq_some_iff.mp q
  exact q

private theorem cell_eval (rom : Array Word) (s : State) (v : Source)
    (h : evaluate rom s v=0 ∨ evaluate rom s v=1) :
    (cellPlan v).map (evaluate rom s) =
    RegisterCell.readyState (evaluate rom s v == 1) := by
  rcases h with z|z
  all_goals
    simp only [cellPlan,List.map_cons,List.map_nil,z]
    rfl

private theorem address_eval (rom : Array Word) (s : State) (i : Nat) :
    evaluate rom s (addressSource i) =
    bit s.addr (3-SerialRAMGenerator.depth (i%15)) := by
  have eq : ∀ h : Fin 15, SerialRAMGenerator.depth h.val =
      (if h.val+1<2 then 0 else if h.val+1<4 then 1 else if h.val+1<8 then 2 else 3) := by decide
  rw [eq ⟨i%15,Nat.mod_lt _ (by decide)⟩]
  unfold addressSource
  simp [evaluate]

def ramCellsCheck (l : Layout) : Bool :=
  let p:=plan l
  (List.range 488).all (fun r => sliceCheck p (l.ramBase+16*r) (cellPlan (ramSymbol r)))

theorem canonical_ramReady {l : Layout} (h : ramCellsCheck l=true)
    (rom : Array Word) (s : State) (pos : Position) :
    RamReady l (ramBits rom s) ⟨pos,(canonical l rom s).toList⟩ := by
  intro r hr
  have q := slice_sound (List.all_eq_true.mp h r (List.mem_range.mpr hr)) rom s
  have range : evaluate rom s (ramSymbol r)=0 ∨ evaluate rom s (ramSymbol r)=1 := by
    unfold ramSymbol
    by_cases ht : r<360
    · rw [if_pos ht,address_eval]; exact Nat.mod_two_eq_zero_or_one _
    · rw [if_neg ht,if_pos hr]; exact Nat.mod_two_eq_zero_or_one _
  rw [cell_eval _ _ _ range] at q
  rw [ramBits_bang rom s r (by omega)]
  exact q

theorem canonical_addressReady (rom : Array Word) (s : State) :
    AddressReady shape s.addr (ramBits rom s) := by
  constructor
  · simp only [ramBits,List.length_map,List.length_range]; rfl
  · intro ctx d p hc hd hp
    have idx := node_bound shape ctx _ hc (heap_internal hd hp)
    have bound : node shape ctx (heap d p)<360 := idx
    rw [ramBits_at _ _ _ (by omega)]
    simp only [ramSymbol,if_pos bound]
    rw [address_eval]
    have n : node shape ctx (heap d p) %15=heap d p := by
      have hh := heap_internal (k:=shape.k) hd hp
      change heap d p<15 at hh
      unfold node
      change (ctx*15+heap d p)%15=heap d p
      omega
    rw [n,heap_depth d p hp]
    rfl

theorem canonical_ram_source (rom : Array Word) (s : State) (a i : Nat)
    (ha : a<16) (hi : i<8) :
    (ramBits rom s)[mem shape a i]! = (bit s.mem[a]! i==1) := by
  have hm : mem shape a i = 360+8*a+i := rfl
  rw [ramBits_bang _ _ _ (by omega),hm]
  unfold ramSymbol
  rw [if_neg (by omega),if_pos (by omega)]
  have u : (360+8*a+i-360)/8=a := by omega
  have v : (360+8*a+i-360)%8=i := by omega
  rw [u,v]
  rfl

def digitPlan (i : Nat) : List Source :=
  cellPlan (.reg .a i) ++ cellPlan (.reg .b i) ++
    RegisterFlagLogicData.markerReady.map Source.literal

def digitsCheck (l : Layout) : Bool :=
  let p := plan l
  (List.range 8).all (fun i => sliceCheck p (BWriteCall.digitBase i) (digitPlan i))

theorem canonical_digits {l : Layout} (h : digitsCheck l=true)
    (rom : Array Word) (s : State) (pos : Position) :
    Digits (fun i => bit s.a i==1) (fun i => bit s.b i==1) ⟨pos,(canonical l rom s).toList⟩ := by
  intro i hi
  have z := slice_sound (List.all_eq_true.mp h i (List.mem_range.mpr hi)) rom s
  have len : (digitPlan i).length=364 := by
    simp only [digitPlan,List.length_append,List.length_map,cellPlan,List.length_cons,List.length_nil]
    decide
  rw [len] at z
  simp only [digitPlan,List.map_append,List.map_map,Function.comp_def] at z
  have a : evaluate rom s (.reg .a i)=0 ∨ evaluate rom s (.reg .a i)=1 := Nat.mod_two_eq_zero_or_one _
  have b : evaluate rom s (.reg .b i)=0 ∨ evaluate rom s (.reg .b i)=1 := Nat.mod_two_eq_zero_or_one _
  rw [cell_eval _ _ _ a,cell_eval _ _ _ b] at z
  simpa [RegisterFlagLogic.pairReady,evaluate] using z

def markerChecks (l : Layout) (gs : Array Group) : Bool :=
  let p := plan l
  (List.range 8).all (fun i => [false,true].all (fun v =>
    let m := BWriteCall.group gs i v
    sliceCheck p (oneBase m) ((CallMarker.store m.callers.size none).map Source.literal))) &&
  (List.range 8).all (fun i => (List.range 2).all (fun v =>
    let m := BReadCall.group gs i
    sliceCheck p (twoBase m v) ((ReadMarker.store m.callers.size none).map Source.literal)))

theorem canonical_writeMarkers {l : Layout} {gs : Array Group}
    (h : markerChecks l gs=true) (rom : Array Word) (s : State) (pos : Position) :
    WriteMarkers gs ⟨pos,(canonical l rom s).toList⟩ := by
  simp only [markerChecks,Bool.and_eq_true] at h
  intro i hi v
  have ck := List.all_eq_true.mp (List.all_eq_true.mp h.1 i (List.mem_range.mpr hi))
    v (by cases v <;> simp)
  have eq := slice_sound ck rom s
  simpa [List.map_map,Function.comp_def,evaluate] using eq

theorem canonical_readMarkers {l : Layout} {gs : Array Group}
    (h : markerChecks l gs=true) (rom : Array Word) (s : State) (pos : Position) :
    ReadMarkers gs ⟨pos,(canonical l rom s).toList⟩ := by
  simp only [markerChecks,Bool.and_eq_true] at h
  intro i hi v hv
  have ck := List.all_eq_true.mp (List.all_eq_true.mp h.2 i (List.mem_range.mpr hi))
    v (List.mem_range.mpr hv)
  have eq := slice_sound ck rom s
  simpa [List.map_map,Function.comp_def,evaluate,BReadCall.width] using eq

#print axioms canonical_RAM_patch
#print axioms canonical_ramReady
#print axioms canonical_addressReady
#print axioms canonical_ram_source
#print axioms canonical_digits
#print axioms canonical_writeMarkers
#print axioms canonical_readMarkers
end MarbleCore.Marbly8Canonical
