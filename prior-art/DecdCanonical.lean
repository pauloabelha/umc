import Marbly8Decd
import Marbly8Canonical

set_option maxRecDepth 30000
set_option maxHeartbeats 2000000
namespace MarbleCore.DecdCanonical
open PriorArt Certificate Common RippleMeter FullImportCheck Marbly8Checked Marbly8Canonical
open DecdBody DecdStage Marbly8Decd

theorem slice_split {s stored : List Nat} {base : Nat}
    (h : (s.drop base).take stored.length=stored) (hbase : base≤s.length) :
    ∃ l r : List Nat, l.length=base ∧ s=l++stored++r := by
  refine ⟨s.take base,s.drop (base+stored.length),by simp [Nat.min_eq_left hbase],?_⟩
  calc
    s = s.take base ++ s.drop base := (List.take_append_drop _ _).symm
    _ = s.take base ++ ((s.drop base).take stored.length ++ (s.drop base).drop stored.length) := by simp only [List.take_append_drop]
    _ = s.take base ++ stored ++ s.drop (base+stored.length) := by rw [List.drop_drop,h,List.append_assoc]


theorem read_ready_slice {footer : List Nat} {endData : Nat} {g : ReadGroup.Group}
    (lo : endData≤g.bankBase) (hi : g.bankBase-endData≤footer.length)
    (h : (footer.drop (g.bankBase-endData)).take (12*g.count)=
      ReadMarker.store g.count none++ReadMarker.store g.count none) :
    ReadReady footer endData g := by
  have len : (ReadMarker.store g.count none++ReadMarker.store g.count none).length=12*g.count := by simp; omega
  obtain ⟨l,r,ll,fr⟩ := slice_split (by rwa [len]) hi
  exact ⟨l,r,by omega,by simpa [List.append_assoc] using fr⟩

theorem write_ready_slice {footer : List Nat} {endData : Nat} {g : WriteGroup.Group}
    (lo : endData≤g.bankBase) (hi : g.bankBase-endData≤footer.length)
    (h : (footer.drop (g.bankBase-endData)).take (4*g.count)=CallMarker.store g.count none) :
    WriteReady footer endData g := by
  have len : (CallMarker.store g.count none).length=4*g.count := by simp
  obtain ⟨l,r,ll,fr⟩ := slice_split (by rwa [len]) hi
  exact ⟨l,r,by omega,fr⟩

/-- A symbolic check of the initial retained marker bits, independent
of the ROM or register values. -/
def markerPlanCheck (l : Layout) (a : Stage) : Bool :=
  3168≤a.r.bankBase && 3168≤a.w0.bankBase && 3168≤a.w1.bankBase &&
  a.r.bankBase≤(plan l).size && a.w0.bankBase≤(plan l).size && a.w1.bankBase≤(plan l).size &&
  sliceCheck (plan l) a.r.bankBase
      ((ReadMarker.store a.r.count none++ReadMarker.store a.r.count none).map Source.literal) &&
  sliceCheck (plan l) a.w0.bankBase ((CallMarker.store a.w0.count none).map Source.literal) &&
  sliceCheck (plan l) a.w1.bankBase ((CallMarker.store a.w1.count none).map Source.literal)

def wordPlanD : List Source := (List.range 8).flatMap (fun k => cellPlan (.reg .d k))
def wordBits (x : Nat) : List Bool := (List.range 8).map (fun k => bit x k==1)

theorem wordBits_length (x : Nat) : (wordBits x).length=8 := by simp [wordBits]

theorem wordPlanD_eval (rom : Array Word) (s : State) :
    wordPlanD.map (evaluate rom s)=bitsState (wordBits s.d) := by
  simp only [wordPlanD,wordBits,bitsState,List.map_flatMap,List.flatMap_map]
  apply congrArg (fun f => List.flatMap f (List.range 8))
  funext k
  have range : bit s.d k=0 ∨ bit s.d k=1 := Nat.mod_two_eq_zero_or_one _
  rcases range with h|h <;> simp [cellPlan,evaluate,RegisterCell.readyState,RegisterCell.bit,h]

theorem boolBit (x : Nat) : ((x%2)==1).toNat=x%2 := by
  rcases Nat.mod_two_eq_zero_or_one x with h|h <;> simp [h]
theorem bits_value (x : Nat) : value (wordBits x)=x%256 := by
  simp [wordBits,value,bit,List.range,List.range.loop,boolBit]
  omega

def canonicalPathCheck (d : Compact) (l : Layout) (p : Path) : Bool :=
  pathCheck d l p && checkCanonical d l &&
  sliceCheck (plan l) 3040 wordPlanD &&
  p.stages.all (markerPlanCheck l)

theorem canonical_split {l : Layout} {d : Compact} {p : Path}
    (h : canonicalPathCheck d l p=true) (rom : Array Word) (s : State) :
    let st := (canonical l rom s).toList
    let header := st.take 3040
    let footer := st.drop 3168
    header.length=3040 ∧ st=header++bitsState (wordBits s.d)++footer ∧
    MarkerReady footer (header.length+16*8) p.stages := by
  simp only [canonicalPathCheck,Bool.and_eq_true] at h
  let st := (canonical l rom s).toList
  have lengthTemplate : st.length=(plan l).size := by
    unfold st
    rw [←canonical_plan,Array.toList_map,List.length_map]
    simp
  have slice := slice_sound h.1.2 rom s
  rw [wordPlanD_eval] at slice
  have lenPlan : wordPlanD.length=128 := by decide
  rw [lenPlan] at slice
  have lower : 3040≤st.length := by
    have ne : (st.drop 3040).take 128 ≠ [] := by
      rw [slice]
      have ll := bitsState_length (wordBits s.d)
      rw [wordBits_length] at ll
      intro e; rw [e] at ll; contradiction
    have : ¬ st.length≤3040 := by intro k; simp [List.drop_eq_nil_of_le k] at ne
    omega
  have hh : (st.take 3040).length=3040 := by simp [Nat.min_eq_left lower]
  refine ⟨hh,?_,?_⟩
  · change st=st.take 3040++bitsState (wordBits s.d)++st.drop 3168
    rw [←slice,List.append_assoc]
    change st=st.take 3040++((st.drop 3040).take 128++st.drop (3040+128))
    rw [←List.drop_drop,List.take_append_drop,List.take_append_drop]
  · intro a ha
    have hc := List.all_eq_true.mp h.2 a ha
    simp only [markerPlanCheck,Bool.and_eq_true,decide_eq_true_eq] at hc
    have hr := slice_sound hc.1.1.2 rom s
    have hw0 := slice_sound hc.1.2 rom s
    have hw1 := slice_sound hc.2 rom s
    simp [List.map_map,Function.comp_def,evaluate] at hr hw0 hw1
    have hiR : 3168≤a.r.bankBase := hc.1.1.1.1.1.1.1.1
    have hi0 : 3168≤a.w0.bankBase := hc.1.1.1.1.1.1.1.2
    have hi1 : 3168≤a.w1.bankBase := hc.1.1.1.1.1.1.2
    have bR : a.r.bankBase≤st.length := by rw [lengthTemplate]; exact hc.1.1.1.1.1.2
    have b0 : a.w0.bankBase≤st.length := by rw [lengthTemplate]; exact hc.1.1.1.1.2
    have b1 : a.w1.bankBase≤st.length := by rw [lengthTemplate]; exact hc.1.1.1.2
    rw [hh]
    change ReadReady (st.drop 3168) 3168 a.r ∧
      WriteReady (st.drop 3168) 3168 a.w0 ∧ WriteReady (st.drop 3168) 3168 a.w1
    refine ⟨read_ready_slice hiR (by simp; omega) ?_,
      write_ready_slice hi0 (by simp; omega) ?_,write_ready_slice hi1 (by simp; omega) ?_⟩
    · rw [List.drop_drop,show 3168+(a.r.bankBase-3168)=a.r.bankBase by omega]
      simpa [show 6*a.r.count+6*a.r.count=12*a.r.count by omega] using hr
    · rw [List.drop_drop,show 3168+(a.w0.bankBase-3168)=a.w0.bankBase by omega]
      exact hw0
    · rw [List.drop_drop,show 3168+(a.w1.bankBase-3168)=a.w1.bankBase by omega]
      exact hw1


open ROMPath Marbly8Fetch

theorem ready_of_all (st : List Nat) (rs : List Reader)
    (h : ∀ r ∈ rs, (st.drop r.base).take 4=MarbleCore.ROMReader.localState r.bit) :
    readyPath st rs := by
  induction rs with
  | nil => trivial
  | cons r rs ih => exact ⟨h _ (by simp),ih (fun a ha => h _ (by simp [ha]))⟩

theorem canonical_fetch_ready {d : Compact} {l : Layout} {p : Path}
    (h : canonicalPathCheck d l p=true) (rom : Array Word) (s : State)
    (op : rom[p.fetch.pc]!.op=5) :
    readyPath (canonical l rom s).toList p.fetch.readers := by
  simp only [canonicalPathCheck,Bool.and_eq_true] at h
  have hc := h.1.1.1
  simp only [Marbly8Decd.pathCheck,Bool.and_eq_true,beq_iff_eq,decide_eq_true_eq] at hc
  have fc := hc.1.1.1.1.1.1
  simp only [fetchCheck,Bool.and_eq_true,beq_iff_eq,decide_eq_true_eq] at fc
  apply ready_of_all
  intro r mr
  obtain ⟨i,hi,er⟩ := List.mem_iff_getElem.mp mr
  have hz : i<p.fetch.readers.zipIdx.length := by simpa using hi
  have hm := List.getElem_mem hz
  rw [List.getElem_zipIdx hz,er,Nat.zero_add] at hm
  have a := List.all_eq_true.mp fc.1.2 _ hm
  simp only [Bool.and_eq_true,beq_iff_eq] at a
  have z := op_reader_ready h.1.1.2 a.1 rom s
  rw [op,←hc.1.1.1.1.1.2] at z
  simpa [←a.2] using z


theorem canonical_decd {d : Compact} {l : Layout} {p : Path}
    (h : canonicalPathCheck d l p=true) (rom : Array Word) (s : State)
    (op : rom[p.fetch.pc]!.op=5) :
    let st := (canonical l rom s).toList
    let start : Config := ⟨rawPosition (Int.ofNat d.entries[p.fetch.pc]!),st⟩
    let finish : Config := ⟨rawPosition p.finish,st.take 3040++bitsState (decrement (wordBits s.d))++st.drop 3168⟩
    let half := cost (p.stages.map digit) (wordBits s.d)
    FirstExit (Certificate.advance (decode d)) (fun q => Dispatcher.cpuBoundary d q=true)
      start finish (32+2*half) ∧
    meter (decode d) (32+2*half) start=some ⟨finish,16+half,16+half⟩ ∧
    value (decrement (wordBits s.d))=(s.d%256+256-1)%256 := by
  have hc := h
  simp only [canonicalPathCheck,Bool.and_eq_true] at hc
  obtain ⟨hl,hs,hm⟩ := canonical_split h rom s
  have len := canonical_length hc.1.1.2 rom s
  have rd := canonical_fetch_ready h rom s op
  have len' : ((canonical l rom s).toList.take 3040++bitsState (wordBits s.d)++
      (canonical l rom s).toList.drop 3168).length=(decode d).sites.length := by
    rw [←hs]; exact len
  have rd' : readyPath ((canonical l rom s).toList.take 3040++bitsState (wordBits s.d)++
      (canonical l rom s).toList.drop 3168) p.fetch.readers := by rw [←hs]; exact rd
  have z := decd_uniform hc.1.1.1 hl (wordBits_length s.d) hm len' rd'
  exact ⟨by simpa only [←hs] using z.1,by simpa only [←hs] using z.2.1,
    by simpa [bits_value] using z.2.2⟩


open OneBarrelReceiptAdapter
theorem canonical_decd_native {d : Compact} {l : Layout} {p : Path}
    (valid : FullImportCheck.check d=true)
    (h : canonicalPathCheck d l p=true) (rom : Array Word) (s : State)
    (op : rom[p.fetch.pc]!.op=5)
    (x : Native)
    (same : FullMatches (decode d)
      ⟨rawPosition (Int.ofNat d.entries[p.fetch.pc]!), (canonical l rom s).toList⟩ x)
    (schedule : Nat → Schedule) :
    let st := (canonical l rom s).toList
    let start : Config := ⟨rawPosition (Int.ofNat d.entries[p.fetch.pc]!),st⟩
    let finish : Config := ⟨rawPosition p.finish,st.take 3040++bitsState (decrement (wordBits s.d))++st.drop 3168⟩
    let k := 16+cost (p.stages.map digit) (wordBits s.d)
    ∃ es y counts, es.length=32+2*cost (p.stages.map digit) (wordBits s.d) ∧
      HierarchicalReceipt.replay (decode d) es start=some finish ∧
      RegisterCell.senseCount es=k ∧ RegisterCell.lineCount es=k ∧
      Metered (decode d) es schedule x y counts ∧ FullMatches (decode d) finish y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire (decode d)) schedule es.length x=some y ∧
      ((List.range (decode d).sites.length).map counts).sum +
        ((List.range (decode d).sites.length).map (fun i => debt (y.stages i 0))).sum =
      14*k+((List.range (decode d).sites.length).map (fun i => debt (x.stages i 0))).sum := by
  obtain ⟨es,y,counts,len,rep,ns,nl,met,matchF,run,charge⟩ :=
    Dispatcher.dispatch_native valid (canonical_decd h rom s op).2.1 same schedule
  refine ⟨es,y,counts,len,rep,ns,nl,met,matchF,run,?_⟩
  dsimp at charge ⊢
  rw [charge]
  omega


theorem value_inj {a b : List Bool} (len : a.length=b.length) (h : value a=value b) : a=b := by
  induction a generalizing b with
  | nil => cases b <;> simp_all
  | cons x xs ih =>
    cases b with
    | nil => simp at len
    | cons y ys =>
      have eq : x=y := by
        cases x <;> cases y <;> simp_all [value] <;> omega
      subst y
      simp only [List.length_cons,Nat.succ.injEq] at len
      have v : value xs=value ys := by simp [value] at h; omega
      rw [ih len v]

theorem decrement_wordBits (x : Nat) :
    decrement (wordBits x)=wordBits ((x%256+256-1)%256) := by
  apply value_inj
  · rw [decrement_length,wordBits_length,wordBits_length]
  · rw [decrement_value,bits_value,wordBits_length,bits_value]
    simp

def isD : Source → Bool
  | .reg .d _ => true
  | _ => false

def dIsolationCheck (l : Layout) : Bool :=
  ((plan l).toList.take 3040).all (fun x => !isD x) &&
  ((plan l).toList.drop 3168).all (fun x => !isD x)

theorem evaluate_other (rom : Array Word) (s : State) (v : Nat) (x : Source)
    (h : isD x=false) :
    evaluate rom s x=evaluate rom {s with d:=v} x := by
  cases x with
  | reg r k => cases r <;> simp [isD,evaluate] at h ⊢
  | literal | rom | mem | address => rfl

theorem d_frame_same {l : Layout} (h : dIsolationCheck l=true) (rom : Array Word)
    (s : State) (v : Nat) :
    (canonical l rom s).toList.take 3040=(canonical l rom {s with d:=v}).toList.take 3040 ∧
    (canonical l rom s).toList.drop 3168=(canonical l rom {s with d:=v}).toList.drop 3168 := by
  simp only [dIsolationCheck,Bool.and_eq_true] at h
  rw [←canonical_plan,←canonical_plan]
  simp only [Array.toList_map,←List.map_take,←List.map_drop]
  exact ⟨List.map_congr_left (fun x hx => evaluate_other rom s v x (by
    have z := List.all_eq_true.mp h.1 x hx; simpa using z)),
    List.map_congr_left (fun x hx => evaluate_other rom s v x (by
    have z := List.all_eq_true.mp h.2 x hx; simpa using z))⟩

theorem canonical_endpoint {l : Layout} {d : Compact} {p : Path}
    (h : canonicalPathCheck d l p=true) (isolate : dIsolationCheck l=true)
    (rom : Array Word) (s : State) :
    let st := (canonical l rom s).toList
    st.take 3040++bitsState (decrement (wordBits s.d))++st.drop 3168 =
      (canonical l rom {s with d := (s.d%256+256-1)%256}).toList := by
  have eq := d_frame_same isolate rom s ((s.d%256+256-1)%256)
  have ep := (canonical_split h rom {s with d := (s.d%256+256-1)%256}).2.1
  dsimp only at ep ⊢
  rw [eq.1,eq.2,decrement_wordBits]
  exact ep.symm

theorem canonical_decd_step {d : Compact} {l : Layout} {p : Path}
    (h : canonicalPathCheck d l p=true) (isolate : dIsolationCheck l=true)
    (rom : Array Word) (s : State) (op : rom[p.fetch.pc]!.op=5) :
    let start : Config := ⟨rawPosition (Int.ofNat d.entries[p.fetch.pc]!), (canonical l rom s).toList⟩
    let finish : Config := ⟨rawPosition p.finish,
      (canonical l rom {s with d := (s.d%256+256-1)%256}).toList⟩
    let half := cost (p.stages.map digit) (wordBits s.d)
    FirstExit (Certificate.advance (decode d)) (fun q => Dispatcher.cpuBoundary d q=true)
      start finish (32+2*half) ∧
    meter (decode d) (32+2*half) start=some ⟨finish,16+half,16+half⟩ := by
  have z := canonical_decd h rom s op
  exact ⟨by simpa only [canonical_endpoint h isolate rom s] using z.1,
    by simpa only [canonical_endpoint h isolate rom s] using z.2.1⟩


def isaPosition (d : Compact) (s : State) : Certificate.Position :=
  match s.pc with
  | some pc => rawPosition (Int.ofNat d.entries[pc]!)
  | none => if s.fault then .exit 1 else .exit 0

theorem canonical_step_eq (l : Layout) (rom : Array Word) (w : Word) (s : State)
    (op : w.op=5) :
    canonical l rom (step w s) =
      canonical l rom {s with d := (s.d%256+256-1)%256} := by
  have e : (s.d+255)%256=(s.d%256+256-1)%256 := by
    rw [show s.d%256+256-1=s.d%256+255 by omega]
    rw [Nat.add_mod s.d 255 256]
  rw [←e]
  unfold step
  rw [op]
  split <;> rfl

theorem isa_finish {d : Compact} {l : Layout} {p : Path}
    (h : canonicalPathCheck d l p=true) (entries : d.entries.size=16)
    (w : Word) (s : State) (op : w.op=5) (pc : s.pc=some p.fetch.pc) :
    isaPosition d (step w s)=rawPosition p.finish := by
  simp only [canonicalPathCheck,Bool.and_eq_true] at h
  have hc := h.1.1.1
  simp only [Marbly8Decd.pathCheck,Bool.and_eq_true,beq_iff_eq,decide_eq_true_eq] at hc
  have fc := hc.1.1.1.1.1.1
  simp only [fetchCheck,Bool.and_eq_true,beq_iff_eq,decide_eq_true_eq] at fc
  have bound := fc.1.1.1.1.1.1
  rw [entries] at bound
  rw [hc.1.1.2]
  unfold step
  rw [op,pc,entries]
  by_cases last : p.fetch.pc=15
  · simp [last,isaPosition,rawPosition]
  · have lt : p.fetch.pc+1<16 := by omega
    simp [last,lt,isaPosition]

theorem canonical_isa_decd {d : Compact} {l : Layout} {p : Path}
    (h : canonicalPathCheck d l p=true) (isolate : dIsolationCheck l=true)
    (entries : d.entries.size=16)
    (rom : Array Word) (s : State) (pc : s.pc=some p.fetch.pc)
    (op : rom[p.fetch.pc]!.op=5) :
    let start : Config := ⟨isaPosition d s, (canonical l rom s).toList⟩
    let next := step rom[p.fetch.pc]! s
    let finish : Config := ⟨isaPosition d next,(canonical l rom next).toList⟩
    let half := cost (p.stages.map digit) (wordBits s.d)
    FirstExit (Certificate.advance (decode d)) (fun q => Dispatcher.cpuBoundary d q=true)
      start finish (32+2*half) ∧
    meter (decode d) (32+2*half) start=some ⟨finish,16+half,16+half⟩ := by
  have z := canonical_decd_step h isolate rom s op
  have endpoint := isa_finish h entries rom[p.fetch.pc]! s op pc
  have state := canonical_step_eq l rom rom[p.fetch.pc]! s op
  have source : isaPosition d s=rawPosition (Int.ofNat d.entries[p.fetch.pc]!) := by simp [isaPosition,pc]
  dsimp only
  rw [source,endpoint,state]
  exact z

#print axioms canonical_isa_decd
#print axioms canonical_decd_step
#print axioms canonical_endpoint
#print axioms canonical_decd_native
#print axioms canonical_decd
#print axioms canonical_fetch_ready
#print axioms canonical_split
end MarbleCore.DecdCanonical
