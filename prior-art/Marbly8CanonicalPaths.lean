import Marbly8Canonical
import Marbly8JNZ

namespace MarbleCore.Marbly8Canonical
open PriorArt Certificate HierarchicalReceipt Common FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.ROMReader MarbleCore.Marbly8Halt
open MarbleCore.ROMPath MarbleCore.Marbly8Fetch MarbleCore.Marbly8JMP MarbleCore.Marbly8JNZ
open MarbleCore.ReadGroup

theorem readyPath_of_member {s : List Nat} {rs : List Reader}
    (h : ∀ r ∈ rs, (s.drop r.base).take 4=localState r.bit) : readyPath s rs := by
  induction rs with
  | nil => trivial
  | cons r rs ih =>
    exact ⟨h r (by simp),ih (by intro x hx; exact h x (by simp [hx]))⟩

theorem fetch_ready {d : Compact} {l : Layout} {q : FetchProof}
    (h : checkCanonical d l=true) (fc : fetchCheck d l q=true)
    (rom : Array Word) (s : State) (op : rom[q.pc]!.op=q.op) :
    readyPath (canonical l rom s).toList q.readers := by
  simp only [fetchCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at fc
  apply readyPath_of_member
  intro r hr
  obtain ⟨k,hk,eq⟩ := List.mem_iff_getElem.mp hr
  have mem : (r,k)∈q.readers.zipIdx := by
    apply List.mem_zipIdx_iff_getElem?.mpr
    simp [List.getElem?_eq_getElem hk,eq]
  have p := List.all_eq_true.mp fc.1.2 (r,k) mem
  simp only [Bool.and_eq_true,beq_iff_eq] at p
  have z := op_reader_ready h p.1 rom s
  rwa [op,←p.2] at z

theorem jump_ready {d : Compact} {l : Layout} {q : JumpProof}
    (h : checkCanonical d l=true) (jc : jumpCheck d l q=true)
    (rom : Array Word) (s : State) (op : rom[q.pc]!.op=1)
    (arg : rom[q.pc]!.arg%16=q.target) :
    readyPath (canonical l rom s).toList q.readers := by
  simp only [jumpCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at jc
  apply readyPath_of_member
  intro r hr
  obtain ⟨k,hk,eq⟩ := List.mem_iff_getElem.mp hr
  have kl : k<8 := by rwa [jc.1.1.1.2] at hk
  have mem : (r,k)∈q.readers.zipIdx := by
    apply List.mem_zipIdx_iff_getElem?.mpr
    simp [List.getElem?_eq_getElem hk,eq]
  have p := List.all_eq_true.mp jc.1.2 (r,k) mem
  by_cases lt : k<4
  · simp only [lt,if_true,Bool.and_eq_true,beq_iff_eq] at p
    have z := op_reader_ready h p.1 rom s
    have eqb : (bit 1 k==1) = (k==0) := by
      have cases : k=0∨k=1∨k=2∨k=3 := by omega
      rcases cases with rfl|rfl|rfl|rfl <;> decide
    rwa [op,eqb,←p.2] at z
  · simp only [lt,if_false,Bool.and_eq_true,beq_iff_eq] at p
    have z := arg_reader_ready h p.1 rom s
    have modEq := bit_mod16 rom[q.pc]!.arg (k-4) (by omega)
    rwa [←modEq,arg,←p.2] at z

theorem branch_arg_ready {d : Compact} {l : Layout} {q : BranchProof}
    {target : Nat} {rs : List Reader}
    (h : checkCanonical d l=true) (ac : argCheck d l q target rs=true)
    (rom : Array Word) (s : State) (arg : rom[q.pc]!.arg%16=target) :
    readyPath (canonical l rom s).toList rs := by
  simp only [argCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at ac
  apply readyPath_of_member
  intro r hr
  obtain ⟨k,hk,eq⟩ := List.mem_iff_getElem.mp hr
  have kl : k<4 := by rwa [ac.1.1.1.2] at hk
  have mem : (r,k)∈rs.zipIdx := by
    apply List.mem_zipIdx_iff_getElem?.mpr
    simp [List.getElem?_eq_getElem hk,eq]
  have p := List.all_eq_true.mp ac.1.2 (r,k) mem
  simp only [Bool.and_eq_true,beq_iff_eq] at p
  have z := arg_reader_ready h p.1 rom s
  have modEq := bit_mod16 rom[q.pc]!.arg k kl
  rwa [←modEq,arg,←p.2] at z

/-- A caller bank's initial state is audited symbolically, not presumed
from its place in the high-address marker region. -/
def groupCanonicalCheck (l : Layout) (g : Group) (k : Nat) : Bool :=
  g.count>0 && g.dataBase+16≤g.bankBase &&
  sliceCheck (plan l) g.dataBase (cellPlan (.reg .d k)) &&
  sliceCheck (plan l) g.bankBase
    ((MarbleCore.ReadMarker.store g.count none ++ MarbleCore.ReadMarker.store g.count none).map Source.literal)

theorem group_ready {l : Layout} {g : Group} {k : Nat}
    (h : groupCanonicalCheck l g k=true) (rom : Array Word) (s : State) :
    groupReady (canonical l rom s).toList g (bit s.d k==1) := by
  simp only [groupCanonicalCheck,Bool.and_eq_true,decide_eq_true_eq] at h
  let z := (canonical l rom s).toList
  let v := bit s.d k == 1
  have cell := slice_sound h.1.2 rom s
  have data : (z.drop g.dataBase).take 16=RegisterCell.readyState v := by
    have zz : bit s.d k=0 ∨ bit s.d k=1 := by
      unfold bit; exact Nat.mod_two_eq_zero_or_one _
    change (z.drop g.dataBase).take 16 = _ at cell
    rcases zz with x|x <;> simpa [cellPlan,evaluate,v,x,RegisterCell.readyState] using cell
  have banks := slice_sound h.2 rom s
  have banks' : (z.drop g.bankBase).take (6*g.count+6*g.count)=
      MarbleCore.ReadMarker.store g.count none ++ MarbleCore.ReadMarker.store g.count none := by
    simpa [z,List.map_map,Function.comp_def,evaluate] using banks
  have dl : g.dataBase+16≤z.length := by
    have hl := congrArg List.length data
    simp only [List.length_take,List.length_drop,MarbleCore.RegisterBank.readyState_size] at hl
    omega
  have bl : g.bankBase+6*g.count+6*g.count≤z.length := by
    have hl := congrArg List.length banks'
    simp only [List.length_take,List.length_drop,List.length_append,MarbleCore.ReadMarker.store_length] at hl
    have := h.1.1.1
    omega
  let f : Frame := ⟨z.take g.dataBase,(z.drop (g.dataBase+16)).take (g.bankBase-(g.dataBase+16)),
    z.drop (g.bankBase+6*g.count+6*g.count)⟩
  refine ⟨f,?_,?_⟩
  · simp [frameValid,f,Nat.min_eq_left (by omega : g.dataBase≤z.length),
      Nat.min_eq_left (by have := h.1.1.2; omega : g.bankBase-(g.dataBase+16)≤z.length-(g.dataBase+16))]
    have := h.1.1.2
    omega
  · change state g f v none none=z
    unfold state f
    simp only [List.append_assoc]
    rw [←List.append_assoc (MarbleCore.ReadMarker.store g.count none)]
    rw [←banks',←data]
    have e : g.bankBase+(6*g.count+6*g.count)=g.bankBase+6*g.count+6*g.count := by omega
    rw [←e,←List.drop_drop (i:=6*g.count+6*g.count) (j:=g.bankBase), List.take_append_drop]
    have e' : g.dataBase+16+(g.bankBase-(g.dataBase+16))=g.bankBase := by have := h.1.1.2; omega
    rw [←e',←List.drop_drop (i:=g.bankBase-(g.dataBase+16)) (j:=g.dataBase+16)]
    simp only [Nat.add_sub_cancel_left,List.take_append_drop]
    rw [←List.drop_drop (i:=16) (j:=g.dataBase),List.take_append_drop,List.take_append_drop]

def groupsCanonicalCheck (l : Layout) (gs : List Group) : Bool :=
  gs.zipIdx.all (fun (g,k) => groupCanonicalCheck l g k)

theorem scanReady_from_groups {l : Layout} (gs : List Group) (cs : List Nat)
    (same : gs.length=cs.length) (rom : Array Word) (s : State) (offset : Nat)
    (h : ∀ (g : Group) (k : Nat), (g,k)∈gs.zipIdx → groupCanonicalCheck l g (offset+k)=true) :
    scanReady (canonical l rom s).toList (gs.zip cs |>.map (fun (g,i) => ⟨g,i⟩))
      ((List.range gs.length).map (fun k => bit s.d (offset+k)==1)) := by
  induction gs generalizing cs offset with
  | nil => cases cs <;> simp_all [scanReady]
  | cons g rest ih =>
    cases cs with
    | nil => simp at same
    | cons c cs =>
      have eq : rest.length=cs.length := by simpa using same
      have step : groupCanonicalCheck l g offset=true := by
        simpa using h g 0 (List.mem_zipIdx_iff_getElem?.mpr rfl)
      have tail := ih cs eq (offset+1) (by
        intro x k hk
        have mem : (x,k+1)∈(g::rest).zipIdx := by
          apply List.mem_zipIdx_iff_getElem?.mpr
          simpa using (List.mem_zipIdx_iff_getElem?.mp hk : rest[k]?=some x)
        simpa [Nat.add_assoc,Nat.add_comm,Nat.add_left_comm] using h x (k+1) mem)
      have z : (List.range (rest.length+1)).map (fun k => bit s.d (offset+k)==1)=
          (bit s.d offset==1) :: (List.range rest.length).map (fun k => bit s.d (offset+1+k)==1) := by
        rw [List.range_succ_eq_map]
        simp [List.map_map,Function.comp_def,Nat.add_comm,Nat.add_left_comm]
      simpa only [List.length_cons,List.zip_cons_cons,List.map_cons,z,scanReady] using
        And.intro (group_ready step rom s) tail

theorem branch_scan_ready {l : Layout} (gs : List Group) (q : BranchProof)
    (same : gs.length=q.callers.length) (h : groupsCanonicalCheck l gs=true)
    (rom : Array Word) (s : State) :
    scanReady (canonical l rom s).toList (calls gs q)
      ((List.range gs.length).map (fun k => bit s.d k==1)) := by
  simpa [calls] using scanReady_from_groups gs q.callers same rom s 0
    (by intro g k hk; simpa using List.all_eq_true.mp h (g,k) hk)

theorem bit_bool_nat (x k : Nat) : (bit x k==1).toNat=bit x k := by
  have h : bit x k=0 ∨ bit x k=1 := Nat.mod_two_eq_zero_or_one _
  rcases h with h|h <;> simp [h]

theorem value_byte (x : Nat) (h : x<256) :
    value ((List.range 8).map (fun k => bit x k==1)) = x := by
  change value [bit x 0==1,bit x 1==1,bit x 2==1,bit x 3==1,
    bit x 4==1,bit x 5==1,bit x 6==1,bit x 7==1]=x
  simp only [value,bit_bool_nat]
  simp [bit]
  omega

#print axioms value_byte
#print axioms group_ready
#print axioms branch_scan_ready
#print axioms fetch_ready
#print axioms jump_ready
#print axioms branch_arg_ready
end MarbleCore.Marbly8Canonical
