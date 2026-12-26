import ROMPath

namespace MarbleCore.Marbly8JMP
open Lean PriorArt Certificate HierarchicalReceipt Common ScopedHierarchy RippleSeries RippleMeter
open FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8Halt MarbleCore.ROMPath MarbleCore.ROMReader

structure JumpProof where
  pc : Nat
  target : Nat
  readers : List Reader
  deriving FromJson

def pcPosition (d : Compact) (pc : Nat) : Certificate.Position :=
  rawPosition (Int.ofNat d.entries[pc]!)

def jumpCheck (d : Compact) (l : Layout) (q : JumpProof) : Bool :=
  q.pc<d.entries.size && q.target<d.entries.size && q.target<16 &&
  q.readers.length==8 &&
  decide (pathStart (pcPosition d q.target) q.readers=pcPosition d q.pc) &&
  q.readers.zipIdx.all (fun (r,k) =>
    if k<4 then hasOpReader l q.pc k r.base && r.bit==(k==0)
    else l.rom.any (fun x=>x.pc==q.pc && x.field=="arg" && x.k==k-4 && x.site==r.base) &&
      r.bit==(bit q.target (k-4)==1)) &&
  pathCheck d (pcPosition d q.target) true q.readers

theorem pc_checkpoint (d : Compact) (pc : Nat) (h : pc<d.entries.size) (s : List Nat) :
    checkpoint d ⟨pcPosition d pc,s⟩=true := by
  have mem : d.entries[pc]! ∈ d.entries := by
    rw [getElem!_pos d.entries pc h]
    exact Array.getElem_mem h
  have eq : 2*(d.entries[pc]! / 2)+d.entries[pc]!%2=d.entries[pc]! := by omega
  simp [pcPosition,rawPosition,checkpoint,eq,mem]

/-- This exact static path works for every retained state encoding the
eight selected ROM bits, including arbitrary unrelated data values. -/
theorem jump_uniform {d : Compact} {l : Layout} {q : JumpProof} (h : jumpCheck d l q=true)
    {state : List Nat} (len : state.length=(decode d).sites.length) (rd : readyPath state q.readers) :
    FirstExit (Certificate.advance (decode d)) (fun s => checkpoint d s=true)
      ⟨pcPosition d q.pc,state⟩ ⟨pcPosition d q.target,state⟩ 64 ∧
    meter (decode d) 64 ⟨pcPosition d q.pc,state⟩=some ⟨⟨pcPosition d q.target,state⟩,32,32⟩ := by
  simp only [jumpCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  have size : q.readers.length=8 := h.1.1.1.2
  have start := h.1.1.2
  have targetBound := h.1.1.1.1.1.2
  have path := path_meter h.2 len rd
  have first := path_checkpoint h.2 len rd (by omega) (pc_checkpoint d q.target targetBound state)
  rw [size,start] at path first
  exact ⟨first,path⟩

open OneBarrelReceiptAdapter

theorem jump_native {d : Compact} {l : Layout} {q : JumpProof}
    (h : jumpCheck d l q=true) (valid : check d=true) {state : List Nat}
    (len : state.length=(decode d).sites.length) (rd : readyPath state q.readers)
    {x : Native} (same : FullMatches (decode d) ⟨pcPosition d q.pc,state⟩ x)
    (schedule : Nat → Schedule) :
    ∃ es y counts, es.length=64 ∧
      replay (decode d) es ⟨pcPosition d q.pc,state⟩=some ⟨pcPosition d q.target,state⟩ ∧
      Metered (decode d) es schedule x y counts ∧
      FullMatches (decode d) ⟨pcPosition d q.target,state⟩ y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire (decode d)) schedule es.length x=some y ∧
      ((List.range (decode d).sites.length).map counts).sum +
        ((List.range (decode d).sites.length).map (fun i => debt (y.stages i 0))).sum =
      448+((List.range (decode d).sites.length).map (fun i => debt (x.stages i 0))).sum := by
  have met := (jump_uniform h len rd).2
  obtain ⟨es,cap⟩ := MarbleCore.RegisterALUWord.capture_complete (MarbleCore.RegisterALUWord.meter_runs met)
  obtain ⟨rr,n⟩ := RegisterCell.capture_replays cap
  have mr := MarbleCore.RegisterALUWord.meter_replay rr
  rw [n] at mr
  have eq := Option.some.inj (met.symm.trans mr)
  simp only [Result.mk.injEq,true_and] at eq
  have charge : (es.map (fun e => cost (e.inlet == 1))).sum=448 := by
    rw [MarbleCore.RegisterALUWord.contacts_sum,n,←eq.2]
  obtain ⟨b,flat⟩ := import_certificate valid
  have sh : Shared (decode d) := by rw [←flat]; exact flatten_shared b
  obtain ⟨y,counts,hist,m⟩ := replay_metered sh rr same.1 schedule
  have total := sum_balance hist (List.range (decode d).sites.length)
  rw [actual_budget rr,charge] at total
  exact ⟨es,y,counts,n,rr,hist,⟨m,(replay_length rr).trans same.2⟩,metered_run hist,total⟩

#print axioms jump_uniform
#print axioms jump_native
end MarbleCore.Marbly8JMP
