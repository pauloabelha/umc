import Marbly8Canonical
namespace MarbleCore.Marbly8Canonical
open PriorArt Certificate HierarchicalReceipt Common FullImportCheck
open MarbleCore.Marbly8Checked

/-- Multi-source region ownership, allowing replicas of a logical bit to
be updated together. Every targeted source must occur only in the
declared actual physical interval. -/
def regionOwnCheck (p : Array Source) (base : Nat) (expected : List Source)
    (target : Source → Bool) : Bool :=
  sliceCheck p base expected &&
    ((p.extract 0 base).toList ++ (p.extract (base+expected.length) p.size).toList).all
      (fun x => !target x)

theorem canonical_region_patch {l : Layout} {base : Nat} {expected : List Source}
    {target : Source → Bool}
    (h : regionOwnCheck (plan l) base expected target=true) {rom : Array Word} {s s' : State}
    (unchanged : ∀ x, target x=false → evaluate rom s x=evaluate rom s' x) :
    (canonical l rom s').toList =
      (canonical l rom s).toList.take base ++ expected.map (evaluate rom s') ++
        (canonical l rom s).toList.drop (base+expected.length) := by
  let p := (plan l).toList
  simp only [regionOwnCheck,Bool.and_eq_true] at h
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
      exact unchanged x (by simpa only [Bool.not_eq_true'] using List.all_eq_true.mp h.2 x (List.mem_append_left _ hx)))
  have sameB : (p.drop (base+expected.length)).map (evaluate rom s)=
      (p.drop (base+expected.length)).map (evaluate rom s') :=
    List.map_congr_left (by
      intro x hx
      exact unchanged x (by simpa only [Bool.not_eq_true'] using List.all_eq_true.mp h.2 x (List.mem_append_right _ hx)))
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

def isAddress : Source → Bool
  | .address _ => true
  | _ => false

def addressRegionPlan (l : Layout) : List Source :=
  (List.range l.addressBitSites.size).flatMap (fun i => cellPlan (addressSource i))

def addressOwnCheck (l : Layout) : Bool :=
  regionOwnCheck (plan l) l.ramBase (addressRegionPlan l) isAddress

theorem canonical_address_patch {l : Layout} (h : addressOwnCheck l=true)
    (rom : Array Word) (s : State) (v : Nat) :
    (canonical l rom {s with addr:=v}).toList =
      (canonical l rom s).toList.take l.ramBase ++
      (addressRegionPlan l).map (evaluate rom {s with addr:=v}) ++
      (canonical l rom s).toList.drop (l.ramBase+(addressRegionPlan l).length) :=
  canonical_region_patch h (by intro x h; cases x <;> simp_all [isAddress,evaluate])

def isAB : Source → Bool
  | .reg .a _ | .reg .b _ => true
  | _ => false

/-- Actual 364-site ALU digit: A and B are literal adjacent cells; the
remaining 332 sites are the verified flag/auxiliary template. -/
def aluRegionPlan : List Source :=
  (List.range 8).flatMap (fun k =>
    cellPlan (.reg .a (7-k)) ++ cellPlan (.reg .b (7-k)) ++
      RegisterFlagLogicData.markerReady.map Source.literal)

def aluOwnCheck (l : Layout) : Bool :=
  regionOwnCheck (plan l) 0 aluRegionPlan isAB

theorem canonical_AB_patch {l : Layout} (h : aluOwnCheck l=true)
    (rom : Array Word) (s : State) (a b : Nat) :
    (canonical l rom {s with a:=a,b:=b}).toList =
      aluRegionPlan.map (evaluate rom {s with a:=a,b:=b}) ++
      (canonical l rom s).toList.drop aluRegionPlan.length := by
  have e := canonical_region_patch h (rom:=rom) (s:=s) (s':={s with a:=a,b:=b})
    (by intro x h; cases x with
        | reg r _ => cases r <;> simp_all [isAB,evaluate]
        | _ => rfl)
  simpa using e

#print axioms canonical_region_patch
#print axioms canonical_address_patch
#print axioms canonical_AB_patch
end MarbleCore.Marbly8Canonical
