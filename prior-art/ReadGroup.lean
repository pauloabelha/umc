import QuietSegment
import ReadMux

/-! Shared Registry read on the actual CPU graph: one data cell at its
existing low-address site; two high-address marker banks, no repeated
or host-side data storage. The supplied structural certificate identifies
only static region identities and actual return rails. -/
namespace MarbleCore.ReadGroup
open Lean PriorArt Certificate HierarchicalReceipt Common ScopedHierarchy RippleSeries RippleMeter
open FullImportCheck FrameAt MarbleCore.ReadMarker

structure Group where
  dataBase : Nat
  bankBase : Nat
  count : Nat
  result0 : Array Int
  result1 : Array Int
  dataExits : Array Int
  deriving FromJson

def bankAddr (g : Group) (side : Bool) := g.bankBase + (if side then 6*g.count else 0)
def pos (g : Group) (side : Bool) (p : Certificate.Position) :=
  shiftPos (bankAddr g side) (fun _ => .exit 1) p
def groupEntry (g : Group) (i : Nat) := pos g false (callerEntry i)
def dataEntry (g : Group) := shiftPos g.dataBase (fun _ => .exit 1) (RegisterCell.entry .read)
def result (g : Group) (i : Nat) (b : Bool) := rawPosition (if b then g.result1[i]! else g.result0[i]!)
def dataOut (g : Group) (e : Nat) := rawPosition g.dataExits[e]!
def bankOut (g : Group) (side : Bool) (e : Nat) : Certificate.Position :=
  if e=0 then .exit 1
  else
    let i := (e-1)/3
    match (e-1)%3 with
    | 0 => pos g (!side) (clearEntry i)
    | 1 => if side then dataEntry g else pos g true (callerEntry i)
    | _ => result g i (!side)

def groupCheck (d : Compact) (g : Group) : Bool :=
  g.count>0 && g.dataBase+16≤g.bankBase &&
  g.result0.size==g.count && g.result1.size==g.count && g.dataExits.size==4 &&
  decide (dataOut g 0=pos g false (scanEntry g.count)) &&
  decide (dataOut g 1=pos g true (scanEntry g.count)) &&
  cutShape d g.dataBase RegisterCell.circuit (dataOut g) &&
  cutShape d (bankAddr g false) (bank g.count) (bankOut g false) &&
  cutShape d (bankAddr g true) (bank g.count) (bankOut g true)

theorem out_hit (g : Group) (i : Nat) (side : Bool) :
    bankOut g side (3*i+1)=pos g (!side) (clearEntry i) := by
  simp [bankOut]
theorem out_arm (g : Group) (i : Nat) (side : Bool) :
    bankOut g side (3*i+2)=(if side then dataEntry g else pos g true (callerEntry i)) := by
  have e : (3*i+1)/3=i := by omega
  have m : (3*i+1)%3=1 := by omega
  simp [bankOut,e,m]
theorem out_clear (g : Group) (i : Nat) (side : Bool) :
    bankOut g side (3*i+3)=result g i (!side) := by
  have e : (3*i+2)/3=i := by omega
  have m : (3*i+2)%3=2 := by omega
  simp [bankOut,e,m]

structure Frame where
  pre : List Nat
  gap : List Nat
  tail : List Nat

def frameValid (g : Group) (f : Frame) : Prop :=
  f.pre.length=g.dataBase ∧ f.pre.length+16+f.gap.length=g.bankBase

def state (g : Group) (f : Frame) (b : Bool) (x y : Option Nat) : List Nat :=
  f.pre ++ RegisterCell.readyState b ++ f.gap ++ store g.count x ++ store g.count y ++ f.tail

def cfg (g : Group) (f : Frame) (b : Bool) (x y : Option Nat) (p : Certificate.Position) : Config :=
  ⟨p,state g f b x y⟩

theorem state_length0 (g : Group) (f : Frame) (b : Bool) (ok : frameValid g f) :
    (f.pre ++ RegisterCell.readyState b ++ f.gap).length=bankAddr g false := by
  simp [bankAddr,RegisterBank.readyState_size]; have := ok.2; omega

theorem state_length1 (g : Group) (f : Frame) (b : Bool) (x : Option Nat) (ok : frameValid g f) :
    (f.pre ++ RegisterCell.readyState b ++ f.gap ++ store g.count x).length=bankAddr g true := by
  simp [bankAddr,RegisterBank.readyState_size]; have := ok.2; omega

theorem local_meter {d : Compact} {g : Group} (h : groupCheck d g=true)
    (f : Frame) (ok : frameValid g f) (b : Bool) (side : Bool) (x x' y : Option Nat)
    (p : Certificate.Position) (e n ns nl : Nat)
    (met : meter (bank g.count) n ⟨p,store g.count x⟩=
      some ⟨⟨.exit e,store g.count x'⟩,ns,nl⟩)
    (inlet : ∃ i j, p=.inlet i j) :
    meter (decode d) n
      (cfg g f b (if side then y else x) (if side then x else y) (pos g side p)) =
      some ⟨cfg g f b (if side then y else x') (if side then x' else y) (bankOut g side e),ns,nl⟩ := by
  simp only [groupCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  obtain ⟨i,j,rfl⟩ := inlet
  cases side with
  | false =>
    have z := cut_meter_frame h.1.2 (f.pre++RegisterCell.readyState b++f.gap)
      (store g.count y++f.tail) (state_length0 g f b ok) _ _ (by simp [bank]) n met
    simpa [cfg,state,pos,shiftPos,List.append_assoc] using z
  | true =>
    have z := cut_meter_frame h.2 (f.pre++RegisterCell.readyState b++f.gap++store g.count y)
      f.tail (state_length1 g f b y ok) _ _ (by simp [bank]) n met
    simpa [cfg,state,pos,shiftPos,List.append_assoc] using z

theorem data_meter {d : Compact} {g : Group} (h : groupCheck d g=true)
    (f : Frame) (ok : frameValid g f) (b : Bool) (i : Nat) :
    meter (decode d) 12 (cfg g f b (some i) (some i) (dataEntry g)) =
      some ⟨cfg g f b (some i) (some i) (pos g b (scanEntry g.count)),6,6⟩ := by
  simp only [groupCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  have z := cut_meter_frame h.1.1.2 f.pre
    (f.gap++store g.count (some i)++store g.count (some i)++f.tail) ok.1 _ _
    (by simp [RegisterCell.beginState,RegisterBank.readyState_size,RegisterCell.circuit_size]) 12
    (MarbleCore.ReadMux.local_read b)
  cases b <;> simpa [cfg,state,dataEntry,shiftPos,List.append_assoc,RegisterCell.beginState,RegisterCell.finishState,
    RegisterCell.entry,RegisterCell.entryMap,RegisterCell.opCode,RegisterCell.positionCode,RegisterCell.exitPort,
    RegisterCell.newBit,h.1.1.1.1.2,h.1.1.1.2] using z

def visits (g : Group) (i : Nat) := 36+12*(g.count-1-i)
def half (g : Group) (i : Nat) := 18+6*(g.count-1-i)

theorem read_group_meter {d : Compact} {g : Group} (h : groupCheck d g=true)
    (f : Frame) (ok : frameValid g f) (i : Nat) (bound : i<g.count) (b : Bool) :
    meter (decode d) (visits g i) (cfg g f b none none (groupEntry g i)) =
      some ⟨cfg g f b none none (result g i b),half g i,half g i⟩ := by
  have a := local_meter h f ok b false none (some i) none (callerEntry i) (3*i+2) 6 3 3
    (arm_bank g.count g.count i bound) ⟨_,_,rfl⟩
  have a' := local_meter h f ok b true none (some i) (some i) (callerEntry i) (3*i+2) 6 3 3
    (arm_bank g.count g.count i bound) ⟨_,_,rfl⟩
  have r := data_meter h f ok b i
  have inp : ∃ j p, scanEntry g.count=.inlet j p := by
    cases z : g.count with | zero => omega | succ n => exact ⟨_,_,rfl⟩
  have s := local_meter h f ok b b (some i) none (some i) (scanEntry g.count) (3*i+1)
    (12*(g.count-1-i)+2) (6*(g.count-1-i)+1) (6*(g.count-1-i)+1)
    (return_bank g.count g.count i bound) inp
  have c := local_meter h f ok b (!b) (some i) none none (clearEntry i) (3*i+3) 10 5 5
    (clear_bank g.count g.count i bound) ⟨_,_,rfl⟩
  rw [out_arm] at a a'
  rw [out_hit] at s
  rw [out_clear] at c
  cases b
  all_goals
    have aa := meter_append _ _ _ _ _ _ a a'
    have aar := meter_append _ _ _ _ _ _ aa r
    have aars := meter_append _ _ _ _ _ _ aar s
    have all := meter_append _ _ _ _ _ _ aars c
    have n : 6+6+12+(12*(g.count-1-i)+2)+10=visits g i := by simp [visits]; omega
    have m : 3+3+6+(6*(g.count-1-i)+1)+5=half g i := by simp [half]; omega
    simpa [n,m,groupEntry] using all

open MarbleCore.QuietSegment OneBarrelReceiptAdapter

def groupQuiet (d : Compact) (g : Group) : Bool :=
  quietRegion d g.dataBase 16 &&
  quietRegion d (bankAddr g false) (6*g.count) &&
  quietRegion d (bankAddr g true) (6*g.count)

theorem bankShared (n : Nat) : Shared (bank n) := by
  have aux (total n : Nat) : ∀ s ∈ (bankAux total n).sites, s.component=sl := by
    induction n with
    | zero => simp [bankAux]
    | succ n ih =>
      intro s hs
      simp only [bankAux,attach,List.mem_append] at hs
      rcases hs with h|h
      · exact ih s h
      · obtain ⟨v,hv,rfl⟩ := List.mem_map.mp h
        have q : v.component=sl := by
          simp [marker] at hv
          rcases hv with h|h|h|h|h|h <;> subst v <;> rfl
        exact q
  intro i s hs
  exact aux n n s (List.mem_of_getElem? hs)

theorem regShared : Shared RegisterCell.circuit := by
  rw [←RegisterCell.flatten_exact]
  exact flatten_shared _

theorem local_segment {d : Compact} {g : Group} (h : groupCheck d g=true)
    (quiet : groupQuiet d g=true) (f : Frame) (ok : frameValid g f) (b : Bool) (side : Bool) (x x' y : Option Nat)
    (p : Certificate.Position) (e n ns nl : Nat)
    (met : meter (bank g.count) n ⟨p,store g.count x⟩=
      some ⟨⟨.exit e,store g.count x'⟩,ns,nl⟩)
    (inlet : ∃ i j, p=.inlet i j) :
    Segment d
      (cfg g f b (if side then y else x) (if side then x else y) (pos g side p)) n
      ⟨cfg g f b (if side then y else x') (if side then x' else y) (bankOut g side e),ns,nl⟩ := by
  simp only [groupCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  simp only [groupQuiet,Bool.and_eq_true] at quiet
  obtain ⟨i,j,rfl⟩ := inlet
  cases side with
  | false =>
    have z := cut_segment h.1.2 (by simpa [bank] using quiet.1.2) (bankShared g.count)  (f.pre++RegisterCell.readyState b++f.gap)
      (store g.count y++f.tail) (state_length0 g f b ok) _ _ (by simp [bank]) n met
    simpa [cfg,state,pos,shiftPos,List.append_assoc] using z
  | true =>
    have z := cut_segment h.2 (by simpa [bank] using quiet.2) (bankShared g.count)  (f.pre++RegisterCell.readyState b++f.gap++store g.count y)
      f.tail (state_length1 g f b y ok) _ _ (by simp [bank]) n met
    simpa [cfg,state,pos,shiftPos,List.append_assoc] using z

theorem data_segment {d : Compact} {g : Group} (h : groupCheck d g=true)
    (quiet : groupQuiet d g=true) (f : Frame) (ok : frameValid g f) (b : Bool) (i : Nat) :
    Segment d (cfg g f b (some i) (some i) (dataEntry g)) 12
      ⟨cfg g f b (some i) (some i) (pos g b (scanEntry g.count)),6,6⟩ := by
  simp only [groupCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  simp only [groupQuiet,Bool.and_eq_true] at quiet
  have z := cut_segment h.1.1.2 quiet.1.1 regShared f.pre
    (f.gap++store g.count (some i)++store g.count (some i)++f.tail) ok.1 _ _
    (by simp [RegisterCell.beginState,RegisterBank.readyState_size,RegisterCell.circuit_size]) 12
    (MarbleCore.ReadMux.local_read b)
  cases b <;> simpa [cfg,state,dataEntry,shiftPos,List.append_assoc,RegisterCell.beginState,RegisterCell.finishState,
    RegisterCell.entry,RegisterCell.entryMap,RegisterCell.opCode,RegisterCell.positionCode,RegisterCell.exitPort,
    RegisterCell.newBit,h.1.1.1.1.2,h.1.1.1.2] using z


theorem read_group_segment {d : Compact} {g : Group} (h : groupCheck d g=true)
    (quiet : groupQuiet d g=true) (f : Frame) (ok : frameValid g f) (i : Nat) (bound : i<g.count) (b : Bool) :
    Segment d (cfg g f b none none (groupEntry g i)) (visits g i)
      ⟨cfg g f b none none (result g i b),half g i,half g i⟩ := by
  have a := local_segment h quiet f ok b false none (some i) none (callerEntry i) (3*i+2) 6 3 3
    (arm_bank g.count g.count i bound) ⟨_,_,rfl⟩
  have a' := local_segment h quiet f ok b true none (some i) (some i) (callerEntry i) (3*i+2) 6 3 3
    (arm_bank g.count g.count i bound) ⟨_,_,rfl⟩
  have r := data_segment h quiet f ok b i
  have inp : ∃ j p, scanEntry g.count=.inlet j p := by
    cases z : g.count with | zero => omega | succ n => exact ⟨_,_,rfl⟩
  have s := local_segment h quiet f ok b b (some i) none (some i) (scanEntry g.count) (3*i+1)
    (12*(g.count-1-i)+2) (6*(g.count-1-i)+1) (6*(g.count-1-i)+1)
    (return_bank g.count g.count i bound) inp
  have c := local_segment h quiet f ok b (!b) (some i) none none (clearEntry i) (3*i+3) 10 5 5
    (clear_bank g.count g.count i bound) ⟨_,_,rfl⟩
  rw [out_arm] at a a'
  rw [out_hit] at s
  rw [out_clear] at c
  cases b
  all_goals
    have aa := seg_append a a'
    have aar := seg_append aa r
    have aars := seg_append aar s
    have all := seg_append aars c
    have n : 6+6+12+(12*(g.count-1-i)+2)+10=visits g i := by simp [visits]; omega
    have m : 3+3+6+(6*(g.count-1-i)+1)+5=half g i := by simp [half]; omega
    simpa [n,m,groupEntry] using all

#print axioms read_group_segment
#print axioms read_group_meter
end MarbleCore.ReadGroup
