import DecdStage
import Dispatcher

namespace MarbleCore.Marbly8Decd
open Lean PriorArt Certificate Common RippleSeries RippleMeter FullImportCheck
open DecdBody DecdStage Marbly8Fetch Marbly8Checked ROMPath

def checkStages (d : Compact) (base : Nat) (finish : Certificate.Position) : List Stage → Bool
  | [] => true
  | a::as =>
    checkStage d base finish (entry finish (as.map digit)) a &&
      checkStages d (base+16) finish as

def MarkerReady (footer : List Nat) (endData : Nat) (as : List Stage) : Prop :=
  ∀ a ∈ as, Markers footer endData a

theorem body_checked {d : Compact} {header footer : List Nat} {width : Nat}
    {finish : Certificate.Position} {preBits : List Bool} {as : List Stage}
    (h : checkStages d (header.length+16*preBits.length) finish as=true)
    (marks : MarkerReady footer (header.length+16*width) as) :
    Body (decode d) (fun q => checkpoint d q=true) (Ready header footer width) finish preBits (as.map digit) := by
  induction as generalizing preBits with
  | nil => exact .nil _
  | cons a as ih =>
    simp only [checkStages,Bool.and_eq_true] at h
    refine .cons (stage_local h.1 (marks _ (by simp))) (ih ?_ ?_)
    · simpa [Nat.mul_add,Nat.add_assoc,Nat.add_comm,Nat.add_left_comm] using h.2
    · intro a ha; exact marks a (by simp [ha])

structure Path where
  fetch : FetchProof
  finish : Int
  stages : List Stage
  deriving FromJson

def pathCheck (d : Compact) (l : Layout) (p : Path) : Bool :=
  fetchCheck d l p.fetch && p.fetch.op==5 &&
    p.stages.length==8 &&
    l.regBases.D == #[3040,3056,3072,3088,3104,3120,3136,3152] &&
    p.finish == (if p.fetch.pc+1<d.entries.size then Int.ofNat d.entries[p.fetch.pc+1]! else -3) &&
    decide (rawPosition p.fetch.target=entry (rawPosition p.finish) (p.stages.map digit)) &&
    checkStages d 3040 (rawPosition p.finish) p.stages

theorem decd_body {d : Compact} {header footer : List Nat} {bs : List Bool}
    {l : Layout} {p : Path} (h : pathCheck d l p=true)
    (hlen : header.length=3040) (blen : bs.length=8)
    (marks : MarkerReady footer (header.length+16*8) p.stages) :
    let n := 2*cost (p.stages.map digit) bs
    let r : Result := ⟨⟨rawPosition p.finish,header++bitsState (decrement bs)++footer⟩,
      cost (p.stages.map digit) bs,cost (p.stages.map digit) bs⟩
    QuietSegment.Segment d ⟨rawPosition p.fetch.target,header++bitsState bs++footer⟩ n r := by
  simp only [pathCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  have hl : bs.length=(p.stages.map digit).length := by simp [blen,h.1.1.1.1.2]
  have body := body_checked (preBits:=[]) (header:=header) (footer:=footer) (width:=8) (by simpa [hlen] using h.2) marks
  have rd : Ready header footer 8 ([]++bs) (header++bitsState bs++footer) := ⟨blen,rfl⟩
  obtain ⟨t,rt,met,seg⟩ := ripple_meter body hl rd
  rw [rt.2] at met seg
  rw [←h.1.2] at met seg
  refine ⟨met,?_⟩
  intro j lt
  by_cases jp : 0<j
  · obtain ⟨u,ur,uc⟩ := seg.interior j jp lt
    exact ⟨u,ur,by simpa using uc⟩
  · have eq : j=0 := by omega
    subst j
    cases hx : p.stages with
    | nil => simp [hx,cost] at lt
    | cons a as =>
      have fact : ¬checkpoint d ⟨rawPosition p.fetch.target,header++bitsState bs++footer⟩=true := by
        rw [h.1.2,hx]
        have hc := h.2
        rw [hx] at hc
        simp only [checkStages,Bool.and_eq_true] at hc
        have hm := marks a (by simp [hx])
        have head := stage_local (preBits:=[]) (header:=header) (width:=8)
          (by simpa [hlen] using hc.1) hm
        exact head.readInternal _
      exact ⟨_,rfl,by simpa using fact⟩


theorem finish_boundary {d : Compact} {l : Layout} {p : Path}
    (h : pathCheck d l p=true) (s : List Nat) :
    Dispatcher.cpuBoundary d ⟨rawPosition p.finish,s⟩=true := by
  simp only [pathCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  rw [h.1.1.2]
  split
  next t =>
    have hm : d.entries[p.fetch.pc+1]! ∈ d.entries := by
      rw [getElem!_pos d.entries _ t]
      exact Array.getElem_mem _
    have he : 2*(d.entries[p.fetch.pc+1]! / 2) + d.entries[p.fetch.pc+1]! % 2 = d.entries[p.fetch.pc+1]! := by omega
    simp [Dispatcher.cpuBoundary,checkpoint,rawPosition,he,hm]
  next t => simp [Dispatcher.cpuBoundary,rawPosition]

theorem decd_uniform {d : Compact} {header footer : List Nat} {bs : List Bool}
    {l : Layout} {p : Path} (h : pathCheck d l p=true)
    (hlen : header.length=3040) (blen : bs.length=8)
    (marks : MarkerReady footer (header.length+16*8) p.stages)
    (len : (header++bitsState bs++footer).length=(decode d).sites.length)
    (rd : readyPath (header++bitsState bs++footer) p.fetch.readers) :
    let start : Config := ⟨rawPosition (Int.ofNat d.entries[p.fetch.pc]!),header++bitsState bs++footer⟩
    let finish : Config := ⟨rawPosition p.finish,header++bitsState (decrement bs)++footer⟩
    let half := cost (p.stages.map digit) bs
    FirstExit (Certificate.advance (decode d)) (fun q => Dispatcher.cpuBoundary d q=true)
      start finish (32+2*half) ∧
    meter (decode d) (32+2*half) start=some ⟨finish,16+half,16+half⟩ ∧
    value (decrement bs)=(value bs+256-1)%256 := by
  have body := decd_body h hlen blen marks
  have hc := h
  simp only [pathCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at hc
  have z := Dispatcher.dispatch hc.1.1.1.1.1.1 len rd body (finish_boundary h _)
  exact ⟨z.1,z.2,by simpa [blen] using decrement_value bs⟩

#print axioms decd_uniform
#print axioms body_checked
#print axioms decd_body
end MarbleCore.Marbly8Decd
