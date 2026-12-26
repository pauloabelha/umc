import QuietSegment
import CallMux
import ReadGroup

namespace MarbleCore.WriteGroup
open Lean PriorArt Certificate HierarchicalReceipt Common ScopedHierarchy RippleSeries RippleMeter
open FullImportCheck FrameAt QuietSegment MarbleCore.CallMarker

structure Group where
  dataBase : Nat
  bankBase : Nat
  count : Nat
  target : Bool
  returns : Array Int
  dataExits : Array Int
  deriving FromJson

def pos (g : Group) (p : Certificate.Position) := shiftPos g.bankBase (fun _ => .exit 1) p
def groupEntry (g : Group) (i : Nat) := pos g (callerEntry i)
def dataEntry (g : Group) := shiftPos g.dataBase (fun _ => .exit 1) (RegisterCell.entry (CallMux.writeOp g.target))
def result (g : Group) (i : Nat) := rawPosition g.returns[i]!
def dataOut (g : Group) (e : Nat) := rawPosition g.dataExits[e]!
def bankOut (g : Group) (e : Nat) : Certificate.Position :=
  if e=0 then .exit 1 else if e=1 then dataEntry g else result g (e-2)

def groupCheck (d : Compact) (g : Group) : Bool :=
  g.count>0 && g.dataBase+16≤g.bankBase &&
  g.returns.size==g.count && g.dataExits.size==4 &&
  decide (dataOut g (2+g.target.toNat)=pos g (scanEntry g.count)) &&
  cutShape d g.dataBase RegisterCell.circuit (dataOut g) &&
  cutShape d g.bankBase (bank g.count) (bankOut g)

def groupQuiet (d : Compact) (g : Group) : Bool :=
  quietRegion d g.dataBase 16 && quietRegion d g.bankBase (4*g.count)

structure Frame where
  pre : List Nat
  gap : List Nat
  tail : List Nat

def frameValid (g : Group) (f : Frame) : Prop :=
  f.pre.length=g.dataBase ∧ f.pre.length+16+f.gap.length=g.bankBase

def state (g : Group) (f : Frame) (b : Bool) (x : Option Nat) : List Nat :=
  f.pre ++ RegisterCell.readyState b ++ f.gap ++ store g.count x ++ f.tail

def cfg (g : Group) (f : Frame) (b : Bool) (x : Option Nat) (p : Certificate.Position) : Config :=
  ⟨p,state g f b x⟩

theorem bankShared (n : Nat) : OneBarrelReceiptAdapter.Shared (bank n) := by
  have aux (total n : Nat) : ∀ s ∈ (bankAux total n).sites, s.component=sl := by
    induction n with
    | zero => simp [bankAux]
    | succ n ih =>
      intro s hs
      simp only [bankAux,attach,List.mem_append] at hs
      rcases hs with h|h
      · exact ih s h
      · obtain ⟨v,hv,rfl⟩ := List.mem_map.mp h
        simp [marker] at hv
        rcases hv with h|h|h|h <;> subst v <;> rfl
  intro i s hs
  exact aux n n s (List.mem_of_getElem? hs)

theorem local_segment {d : Compact} {g : Group} (h : groupCheck d g=true)
    (quiet : groupQuiet d g=true) (f : Frame) (ok : frameValid g f) (b : Bool)
    (x x' : Option Nat) (p : Certificate.Position) (e n ns nl : Nat)
    (met : meter (bank g.count) n ⟨p,store g.count x⟩=
      some ⟨⟨.exit e,store g.count x'⟩,ns,nl⟩)
    (inlet : ∃ i j, p=.inlet i j) :
    Segment d (cfg g f b x (pos g p)) n
      ⟨cfg g f b x' (bankOut g e),ns,nl⟩ := by
  simp only [groupCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  simp only [groupQuiet,Bool.and_eq_true] at quiet
  obtain ⟨i,j,rfl⟩ := inlet
  have len : (f.pre++RegisterCell.readyState b++f.gap).length=g.bankBase := by
    simp [RegisterBank.readyState_size]; have := ok.2; omega
  have z := cut_segment h.2 (by simpa [bank] using quiet.2) (bankShared g.count)
    (f.pre++RegisterCell.readyState b++f.gap) f.tail len _ _ (by simp [bank]) n met
  simpa [cfg,state,pos,shiftPos,List.append_assoc] using z

theorem data_segment {d : Compact} {g : Group} (h : groupCheck d g=true)
    (quiet : groupQuiet d g=true) (f : Frame) (ok : frameValid g f) (b : Bool) (i : Nat) :
    Segment d (cfg g f b (some i) (dataEntry g)) (RegisterCell.visits b (CallMux.writeOp g.target))
      ⟨cfg g f g.target (some i) (pos g (scanEntry g.count)),
        RegisterCell.perKind b (CallMux.writeOp g.target),RegisterCell.perKind b (CallMux.writeOp g.target)⟩ := by
  simp only [groupCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  simp only [groupQuiet,Bool.and_eq_true] at quiet
  have z := cut_segment h.1.2 (by simpa [RegisterCell.circuit_size] using quiet.1) ReadGroup.regShared f.pre
    (f.gap++store g.count (some i)++f.tail) ok.1 _ _
    (by simp [RegisterCell.beginState,RegisterBank.readyState_size,RegisterCell.circuit_size]) _
    (CallMux.local_write b g.target)
  have eq := h.1.1.2
  generalize ht : g.target = target at z eq ⊢
  cases target <;> cases b <;> simp at eq <;> simp [cfg,state,dataEntry,shiftPos,List.append_assoc,RegisterCell.beginState,
      RegisterCell.finishState,RegisterCell.entry,RegisterCell.entryMap,RegisterCell.opCode,RegisterCell.positionCode,
      RegisterCell.exitPort,RegisterCell.newBit,CallMux.writeOp,ht] at z ⊢ <;>
    simpa [eq] using z

def visits (g : Group) (i : Nat) (old : Bool) := CallMux.count g.count i old g.target
def half (g : Group) (i : Nat) (old : Bool) := CallMux.half g.count i old g.target

theorem write_group_segment {d : Compact} {g : Group} (h : groupCheck d g=true)
    (quiet : groupQuiet d g=true) (f : Frame) (ok : frameValid g f)
    (i : Nat) (bound : i<g.count) (b : Bool) :
    Segment d (cfg g f b none (groupEntry g i)) (visits g i b)
      ⟨cfg g f g.target none (result g i),half g i b,half g i b⟩ := by
  have a := local_segment h quiet f ok b none (some i) (callerEntry i) 1 6 3 3
    (arm_bank g.count g.count i bound) ⟨_,_,rfl⟩
  have a' : bankOut g 1 = dataEntry g := rfl
  rw [a'] at a
  have w := data_segment h quiet f ok b i
  have inp : ∃ j p, scanEntry g.count=.inlet j p := by
    cases z : g.count with | zero => omega | succ n => exact ⟨_,_,rfl⟩
  have r := local_segment h quiet f ok g.target (some i) none (scanEntry g.count)
    (i+2) (8*(g.count-1-i)+2) (4*(g.count-1-i)+1) (4*(g.count-1-i)+1)
    (return_bank g.count g.count i bound) inp
  have rr : bankOut g (i+2)=result g i := by simp [bankOut]
  rw [rr] at r
  exact seg_append (seg_append a w) r

#print axioms write_group_segment
end MarbleCore.WriteGroup
