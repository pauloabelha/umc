import CPUFramedSlice
import QuietSegment
namespace MarbleCore.CPUCallQuiet
open PriorArt Certificate Common RippleSeries RippleMeter FullImportCheck
open OneBarrelReceiptAdapter MarbleCore.QuietSegment MarbleCore.CPUFramedSlice

theorem slice_segment {d : Compact} {base : Nat} {g : Circuit} {out : Nat → Position}
    (shape : shapeCheck d base g out=true) (quiet : quietRegion d base g.sites.length=true)
    (shared : Shared g) {left right old new : List Nat} (leftLen : left.length=base)
    (oldLen : old.length=g.sites.length)
    (_len : (left++old++right).length=(decode d).sites.length)
    {p : Position} {e n ns nl : Nat}
    (h : meter g n ⟨p,old⟩=some ⟨⟨.exit e,new⟩,ns,nl⟩) :
    Segment d ⟨shiftPos base out p,left++old++right⟩ n
      ⟨⟨out e,left++new++right⟩,ns,nl⟩ :=
  cut_segment shape quiet shared left right leftLen _ _ oldLen n h

#print axioms slice_segment
end MarbleCore.CPUCallQuiet
