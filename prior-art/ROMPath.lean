import Marbly8Halt

/-! Uniform, compositional path through a fixed ROM decode tree.
The witness describes only which encoded bits are selected, actual
reader addresses and declared target. No chronological leaf trace or
macro state result is supplied. -/
namespace MarbleCore.ROMPath
open Lean PriorArt Certificate HierarchicalReceipt Common ScopedHierarchy RippleSeries RippleMeter
open FullImportCheck MarbleCore.Marbly8Halt MarbleCore.ROMReader

structure Reader where
  base : Nat
  bit : Bool
  deriving FromJson, DecidableEq, Repr

def pathStart (target : Certificate.Position) : List Reader → Certificate.Position
  | [] => target
  | r::_ => entryAt r.base

def pathCheck (d : Compact) (target : Certificate.Position) (allow : Bool) : List Reader → Bool
  | [] => true
  | r::rest => shapeCheck d r.base && quietCheck d r.base allow &&
      decide (outgoing d r.base r.bit.toNat=pathStart target rest) &&
      pathCheck d target false rest

def readyPath (s : List Nat) : List Reader → Prop
  | [] => True
  | r::rest => (s.drop r.base).take 4=localState r.bit ∧ readyPath s rest

theorem path_meter {d : Compact} {target : Certificate.Position} {allow : Bool} {rs : List Reader}
    (h : pathCheck d target allow rs=true) {s : List Nat}
    (len : s.length=(decode d).sites.length) (rd : readyPath s rs) :
    meter (decode d) (8*rs.length) ⟨pathStart target rs,s⟩ =
      some ⟨⟨target,s⟩,4*rs.length,4*rs.length⟩ := by
  induction rs generalizing allow with
  | nil => rfl
  | cons r rest ih =>
    simp only [pathCheck,Bool.and_eq_true,decide_eq_true_eq] at h
    have read := reader_shape_sound h.1.1.1 len r.bit rd.1
    have met := reader_meter read
    rw [h.1.2] at met
    have tail := ih h.2 rd.2
    have res := meter_append _ _ _ _ _ _ met tail
    have n : 8+8*rest.length=8*(r::rest).length := by simp; omega
    have m : 4+4*rest.length=4*(r::rest).length := by simp; omega
    simpa only [n,m,pathStart] using res

theorem prefix_quiet_any {d : Compact} {state : List Nat} {base : Nat} {out : Nat → Certificate.Position}
    {b : Bool} (rd : ReaderAt (decode d) state base b out) (k : Fin 8)
    (allow : Bool) (quiet : quietCheck d base allow=true)
    (guard : k.val>0 ∨ allow=false) :
    ∃ r, meter (decode d) k.val ⟨entryAt base,state⟩=some r ∧
      checkpoint d r.finish=false := by
  obtain ⟨r,met,i,p,hp,neq⟩ := reader_prefix rd k
  refine ⟨r,met,?_⟩
  unfold quietCheck at quiet
  have jlt : 2*i.val+p.val<8 := by have := i.isLt; have := p.isLt; omega
  have all := List.all_eq_true.mp quiet (2*i.val+p.val) (List.mem_range.mpr jlt)
  have notRoot : (allow && (2*i.val+p.val==3))=false := by
    rcases guard with h|h
    · simp [show (2*i.val+p.val==3)=false by simp [neq h]]
    · simp [h]
  simp only [notRoot,Bool.false_or,Bool.not_eq_true'] at all
  rw [checkpoint,hp]
  change d.entries.contains (2*(base+i.val)+p.val)=false
  rwa [show 2*(base+i.val)+p.val=2*base+(2*i.val+p.val) by omega]

theorem path_prefix {d : Compact} {target : Certificate.Position} {allow : Bool} {rs : List Reader}
    (h : pathCheck d target allow rs=true) {s : List Nat}
    (len : s.length=(decode d).sites.length) (rd : readyPath s rs)
    (j : Nat) (small : j<8*rs.length) (guard : j>0 ∨ allow=false) :
    ∃ r, meter (decode d) j ⟨pathStart target rs,s⟩=some r ∧ checkpoint d r.finish=false := by
  induction rs generalizing allow j with
  | nil => simp at small
  | cons r rest ih =>
    simp only [pathCheck,Bool.and_eq_true,decide_eq_true_eq] at h
    have read := reader_shape_sound h.1.1.1 len r.bit rd.1
    by_cases low : j<8
    · exact prefix_quiet_any read ⟨j,low⟩ allow h.1.1.2 guard
    · have met := reader_meter read
      rw [h.1.2] at met
      have tailBound : j-8<8*rest.length := by simp at small; omega
      obtain ⟨r',tail,quiet⟩ := ih h.2 rd.2 (j-8) tailBound (Or.inr rfl)
      have res := meter_append _ _ _ _ _ _ met tail
      rw [show 8+(j-8)=j by omega] at res
      exact ⟨_,res,quiet⟩

theorem path_checkpoint {d : Compact} {target : Certificate.Position} {rs : List Reader}
    (h : pathCheck d target true rs=true) {s : List Nat}
    (len : s.length=(decode d).sites.length) (rd : readyPath s rs)
    (positive : rs.length>0) (endp : checkpoint d ⟨target,s⟩=true) :
    FirstExit (Certificate.advance (decode d)) (fun s => checkpoint d s=true)
      ⟨pathStart target rs,s⟩ ⟨target,s⟩ (8*rs.length) := by
  have met := path_meter h len rd
  refine ⟨by omega,MarbleCore.RegisterALUWord.meter_runs met,endp,?_⟩
  intro j jp jl
  obtain ⟨r,m,q⟩ := path_prefix h len rd j jl (Or.inl jp)
  exact ⟨r.finish,MarbleCore.RegisterALUWord.meter_runs m,by simpa using q⟩

#print axioms path_meter
#print axioms path_prefix
#print axioms path_checkpoint
end MarbleCore.ROMPath
