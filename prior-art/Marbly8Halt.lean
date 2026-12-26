import ROMReader
import Marbly8Checked

namespace MarbleCore.Marbly8Halt
open PriorArt Certificate HierarchicalReceipt Common ScopedHierarchy RippleSeries RippleMeter
open FullImportCheck MarbleCore.Marbly8Checked MarbleCore.ROMReader

/-- Decode the two actual outgoing wires of this four-site reader.
No caller-supplied continuation can steer execution. -/
def outgoing (d : Compact) (base k : Nat) : Position :=
  rawPosition d.wire[3*(base+(if k=0 then 3 else 2))]!

def shapeCheck (d : Compact) (base : Nat) : Bool :=
  base+4≤d.siteCount &&
  decide (((decode d).sites.drop base).take 4 =
    localReader.sites.map (shifted base (outgoing d base)))

/-- General arbitrary-frame extraction from checked literal graph slice
and actual ready retained bits, no outside state restrictions. -/
theorem reader_shape_sound {d : Compact} {base : Nat} (h : shapeCheck d base=true)
    {state : List Nat} (len : state.length=(decode d).sites.length) (b : Bool)
    (readyState : (state.drop base).take 4=localState b) :
    ReaderAt (decode d) state base b (outgoing d base) := by
  simp only [shapeCheck,Bool.and_eq_true,decide_eq_true_eq] at h
  have cn : (decode d).sites.length=d.siteCount := by simp [decode]
  let pre := (decode d).sites.take base
  let post := (decode d).sites.drop (base+4)
  let left := state.take base
  let right := state.drop (base+4)
  refine ⟨pre,post,left,right,?_,?_,?_,?_⟩
  · simp [pre,cn,Nat.min_eq_left (by omega : base≤d.siteCount)]
  · simp [left,len,cn,Nat.min_eq_left (by omega : base≤d.siteCount)]
  · have hp : pre.length=base := by simp [pre,cn,Nat.min_eq_left (by omega : base≤d.siteCount)]
    have eq : (decode d).sites =
        pre ++ ((decode d).sites.drop base).take 4 ++ post := by
      rw [List.append_assoc]
      change _ = (decode d).sites.take base ++ (((decode d).sites.drop base).take 4 ++ _)
      dsimp [post]
      rw [← List.drop_drop]
      exact (by rw [List.take_append_drop,List.take_append_drop])
    have q := h.2
    have heq := eq.trans (by rw [q])
    simp [ROMFrame,hp]
    cases hd : decode d with
    | mk sites exits =>
      simp only [Circuit.mk.injEq,and_true]
      simpa [hd,List.append_assoc] using heq
  · have eq : state=left++(state.drop base).take 4++right := by
      rw [List.append_assoc]
      change _ = state.take base ++ ((state.drop base).take 4 ++ _)
      dsimp [right]
      rw [←List.drop_drop]
      exact (by rw [List.take_append_drop,List.take_append_drop])
    exact eq.trans (by rw [readyState])

structure HaltPath where
  pc : Nat
  a : Nat
  b : Nat
  c : Nat
  d : Nat
  deriving Lean.FromJson

def hasOpReader (l : Layout) (pc k base : Nat) : Bool :=
  l.rom.any (fun r => r.pc==pc && r.k==k && r.field=="op" && r.site==base)

/-- Validate the literal zero-branch of fetch/decode in every PC.
This is independent of the loaded program image and all RAM/register
values. Four read sites and their physical next-wire addresses suffice. -/
def haltCheck (d : Compact) (l : Layout) (q : HaltPath) : Bool :=
  q.pc<d.entries.size && d.entries[q.pc]! == 2*(q.a+1)+1 &&
  shapeCheck d q.a && shapeCheck d q.b && shapeCheck d q.c && shapeCheck d q.d &&
  hasOpReader l q.pc 0 q.a && hasOpReader l q.pc 1 q.b &&
  hasOpReader l q.pc 2 q.c && hasOpReader l q.pc 3 q.d &&
  decide (outgoing d q.a 0=entryAt q.b) &&
  decide (outgoing d q.b 0=entryAt q.c) &&
  decide (outgoing d q.c 0=entryAt q.d) &&
  decide (outgoing d q.d 0=.exit 0)

def zeroReady (q : HaltPath) (state : List Nat) : Prop :=
  (state.drop q.a).take 4=localState false ∧
  (state.drop q.b).take 4=localState false ∧
  (state.drop q.c).take 4=localState false ∧
  (state.drop q.d).take 4=localState false

theorem halt_decode {d : Compact} {l : Layout} {q : HaltPath}
    (h : haltCheck d l q=true) {state : List Nat}
    (len : state.length=(decode d).sites.length) (rd : zeroReady q state) :
    Decode (decode d) state 4 (entryAt q.a) (.exit 0) := by
  simp only [haltCheck,Bool.and_eq_true,decide_eq_true_eq] at h
  have ha := h.1.1.1.1.1.1.1.1.1.1.1.2
  have hb := h.1.1.1.1.1.1.1.1.1.1.2
  have hc := h.1.1.1.1.1.1.1.1.1.2
  have hd := h.1.1.1.1.1.1.1.1.2
  have rA := reader_shape_sound ha len false rd.1
  have rB := reader_shape_sound hb len false rd.2.1
  have rC := reader_shape_sound hc len false rd.2.2.1
  have rD := reader_shape_sound hd len false rd.2.2.2
  have outA := h.1.1.1.2
  have outB := h.1.1.2
  have outC := h.1.2
  have outD := h.2
  have z : Decode (decode d) state 1 (entryAt q.d) (.exit 0) := by
    refine .next q.d false (outgoing d q.d) _ 0 rD ?_
    rw [show false.toNat=0 by rfl,outD]; exact .done _
  have y : Decode (decode d) state 2 (entryAt q.c) (.exit 0) := by
    refine .next q.c false (outgoing d q.c) _ 1 rC ?_
    rwa [show false.toNat=0 by rfl,outC]
  have x : Decode (decode d) state 3 (entryAt q.b) (.exit 0) := by
    refine .next q.b false (outgoing d q.b) _ 2 rB ?_
    rwa [show false.toNat=0 by rfl,outB]
  refine .next q.a false (outgoing d q.a) _ 3 rA ?_
  rwa [show false.toNat=0 by rfl,outA]

theorem halt_uniform {d : Compact} {l : Layout} {q : HaltPath}
    (h : haltCheck d l q=true) {state : List Nat}
    (len : state.length=(decode d).sites.length) (rd : zeroReady q state) :
    FirstExit (Certificate.advance (decode d)) (fun s => ready s=true)
      ⟨entryAt q.a,state⟩ ⟨.exit 0,state⟩ 32 ∧
    meter (decode d) 32 ⟨entryAt q.a,state⟩=some ⟨⟨.exit 0,state⟩,16,16⟩ :=
  ⟨decode_halt (halt_decode h len rd),decode_meter (halt_decode h len rd)⟩

/-- The PC observer recognizes the root of the first reader only.
Other inlets of every traversed reader, including later entry ports,
must not be exposed PC checkpoints. This is checked on actual wires. -/
def quietCheck (d : Compact) (base : Nat) (allowRoot : Bool) : Bool :=
  (List.range 8).all (fun j => (allowRoot && j==3) || !(d.entries.contains (2*base+j)))

def protectedHaltCheck (d : Compact) (l : Layout) (q : HaltPath) : Bool :=
  haltCheck d l q && quietCheck d q.a true && quietCheck d q.b false &&
    quietCheck d q.c false && quietCheck d q.d false

theorem prefix_quiet {d : Compact} {state : List Nat} {base : Nat} {out : Nat → Position}
    (rd : ReaderAt (decode d) state base false out) (k : Fin 8)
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

theorem halt_checkpoint_uniform {d : Compact} {l : Layout} {q : HaltPath}
    (h : protectedHaltCheck d l q=true) {state : List Nat}
    (len : state.length=(decode d).sites.length) (rd : zeroReady q state) :
    FirstExit (Certificate.advance (decode d)) (fun s => checkpoint d s=true)
      ⟨entryAt q.a,state⟩ ⟨.exit 0,state⟩ 32 := by
  simp only [protectedHaltCheck,Bool.and_eq_true] at h
  have hc := h.1.1.1.1
  have qa := h.1.1.1.2
  have qb := h.1.1.2
  have qc := h.1.2
  have qd := h.2
  have full := halt_uniform hc len rd
  simp only [haltCheck,Bool.and_eq_true,decide_eq_true_eq] at hc
  have ra := reader_shape_sound hc.1.1.1.1.1.1.1.1.1.1.1.2 len false rd.1
  have rb := reader_shape_sound hc.1.1.1.1.1.1.1.1.1.1.2 len false rd.2.1
  have rc := reader_shape_sound hc.1.1.1.1.1.1.1.1.1.2 len false rd.2.2.1
  have rD := reader_shape_sound hc.1.1.1.1.1.1.1.1.2 len false rd.2.2.2
  have ma := reader_meter ra
  have mb := reader_meter rb
  have mc := reader_meter rc
  simp only [Bool.toNat_false,hc.1.1.1.2] at ma
  simp only [Bool.toNat_false,hc.1.1.2] at mb
  simp only [Bool.toNat_false,hc.1.2] at mc
  have mab := meter_append _ _ _ _ _ _ ma mb
  have mabc := meter_append _ _ _ _ _ _ mab mc
  refine ⟨by decide,full.1.result,rfl,?_⟩
  intro j jp jl
  by_cases ha : j<8
  · obtain ⟨r,met,quiet⟩ := prefix_quiet ra ⟨j,ha⟩ true qa (Or.inl jp)
    exact ⟨r.finish,MarbleCore.RegisterALUWord.meter_runs met,by simpa using quiet⟩
  · by_cases hb : j<16
    · let k : Fin 8 := ⟨j-8,by omega⟩
      obtain ⟨r,met,quiet⟩ := prefix_quiet rb k false qb (Or.inr rfl)
      have res := meter_append _ _ _ _ _ _ ma met
      have nj : 8+k.val=j := by simp [k]; omega
      rw [nj] at res
      have run := MarbleCore.RegisterALUWord.meter_runs res
      exact ⟨r.finish,by simpa using run,by simpa using quiet⟩
    · by_cases hC : j<24
      · let k : Fin 8 := ⟨j-16,by omega⟩
        obtain ⟨r,met,quiet⟩ := prefix_quiet rc k false qc (Or.inr rfl)
        have res := meter_append _ _ _ _ _ _ mab met
        have nj : 8+8+k.val=j := by simp [k]; omega
        rw [nj] at res
        have run := MarbleCore.RegisterALUWord.meter_runs res
        exact ⟨r.finish,by simpa using run,by simpa using quiet⟩
      · let k : Fin 8 := ⟨j-24,by omega⟩
        obtain ⟨r,met,quiet⟩ := prefix_quiet rD k false qd (Or.inr rfl)
        have res := meter_append _ _ _ _ _ _ mabc met
        have nj : 8+8+8+k.val=j := by simp [k]; omega
        rw [nj] at res
        have run := MarbleCore.RegisterALUWord.meter_runs res
        exact ⟨r.finish,by simpa using run,by simpa using quiet⟩

#print axioms halt_checkpoint_uniform
open OneBarrelReceiptAdapter

theorem halt_native {d : Compact} {l : Layout} {q : HaltPath}
    (h : haltCheck d l q=true) (valid : check d=true) {state : List Nat}
    (len : state.length=(decode d).sites.length) (rd : zeroReady q state)
    {x : Native} (same : FullMatches (decode d) ⟨entryAt q.a,state⟩ x)
    (schedule : Nat → Schedule) :
    ∃ es y counts, es.length=32 ∧
      replay (decode d) es ⟨entryAt q.a,state⟩=some ⟨.exit 0,state⟩ ∧
      Metered (decode d) es schedule x y counts ∧
      FullMatches (decode d) ⟨.exit 0,state⟩ y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire (decode d)) schedule es.length x=some y ∧
      ((List.range (decode d).sites.length).map counts).sum +
        ((List.range (decode d).sites.length).map (fun i => debt (y.stages i 0))).sum =
      224+((List.range (decode d).sites.length).map (fun i => debt (x.stages i 0))).sum := by
  have met := (halt_uniform h len rd).2
  obtain ⟨es,cap⟩ := MarbleCore.RegisterALUWord.capture_complete (MarbleCore.RegisterALUWord.meter_runs met)
  obtain ⟨rr,n⟩ := RegisterCell.capture_replays cap
  have mr := MarbleCore.RegisterALUWord.meter_replay rr
  rw [n] at mr
  have eq := Option.some.inj (met.symm.trans mr)
  simp only [Result.mk.injEq,true_and] at eq
  have charge : (es.map (fun e => cost (e.inlet == 1))).sum=224 := by
    rw [MarbleCore.RegisterALUWord.contacts_sum,n,←eq.2]
  obtain ⟨b,flat⟩ := import_certificate valid
  have sh : Shared (decode d) := by rw [←flat]; exact flatten_shared b
  obtain ⟨y,counts,hist,m⟩ := replay_metered sh rr same.1 schedule
  have total := sum_balance hist (List.range (decode d).sites.length)
  rw [actual_budget rr,charge] at total
  exact ⟨es,y,counts,n,rr,hist,⟨m,(replay_length rr).trans same.2⟩,metered_run hist,total⟩

#print axioms halt_native
#print axioms reader_shape_sound
#print axioms halt_decode
#print axioms halt_uniform
end MarbleCore.Marbly8Halt
