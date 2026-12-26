import AddressBody
import QuietSegment

namespace MarbleCore.RAMQuiet
open PriorArt Certificate Common FullImportCheck RippleMeter OneBarrelReceiptAdapter
open RAMRegions RegionEmbedding MarbleCore.QuietSegment

def pcAreaCheck (d : Compact) : Bool :=
  d.entries.all (fun p => 2*10976≤p && p<2*15904)

theorem decodedShared (d : Compact) : Shared (decode d) := by
  intro i s lookup
  unfold decode at lookup
  have h := List.getElem?_eq_some_iff.mp lookup
  obtain ⟨ok,e⟩:=h
  rw [←e]
  simp

/-- The concrete PC entries lie only in the ROM region. A structural
body whose every proper prefix is outside that region is a genuine
quiet Segment, not just a final-state equality. -/
theorem segment_of_visits {d : Compact} {s : Config} {n : Nat} {r : Result}
    (pc : pcAreaCheck d=true) (m : meter (decode d) n s=some r)
    (vis : Visits (decode d) s n SafeSite) :
    Segment d s n r := by
  refine ⟨m,?_⟩
  intro j hj
  obtain ⟨t,i,p,run,pos,safe⟩ := vis j hj
  obtain ⟨u,met,k,b,up,_,bp⟩ := meter_prefix_local (decodedShared d) m j hj
  have eu : u.finish=t := by
    have eqRun:=MarbleCore.RegisterALUWord.meter_runs met
    rw [run] at eqRun
    exact (Option.some.inj eqRun).symm
  have eq : Position.inlet k b=.inlet i p := by rw [←up,eu,pos]
  have pr : p<2 := by injection eq with _ hb; omega
  refine ⟨t,run,?_⟩
  simp only [checkpoint,pos]
  by_cases h : d.entries.contains (2*i+p)=true
  · obtain ⟨ix,ixb,atEq⟩ := Array.mem_iff_getElem.mp (Array.contains_iff_mem.mp h)
    have bb := Array.all_eq_true.mp pc ix ixb
    rw [atEq] at bb
    simp only [Bool.and_eq_true,decide_eq_true_eq] at bb
    unfold SafeSite at safe
    omega
  · cases hc : d.entries.contains (2*i+p) <;> simp_all


#print axioms segment_of_visits
end MarbleCore.RAMQuiet
