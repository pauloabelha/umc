import Dispatcher
import ReadGroup
import Marbly8JMP

namespace MarbleCore.Marbly8JNZ
open Lean PriorArt Certificate Common HierarchicalReceipt RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Fetch MarbleCore.ROMPath MarbleCore.ReadGroup
open MarbleCore.QuietSegment MarbleCore.Dispatcher MarbleCore.Marbly8JMP

structure Call where
  group : Group
  caller : Nat

def scanStart (no : Certificate.Position) : List Call → Certificate.Position
  | [] => no
  | c::_ => groupEntry c.group c.caller

def scanCheck (d : Compact) (yes no : Certificate.Position) : List Call → Bool
  | [] => true
  | c::rest => groupCheck d c.group && groupQuiet d c.group && c.caller<c.group.count &&
      decide (result c.group c.caller false=scanStart no rest) &&
      decide (result c.group c.caller true=yes) &&
      scanCheck d yes no rest

def groupReady (s : List Nat) (g : Group) (b : Bool) : Prop :=
  ∃ f, frameValid g f ∧ state g f b none none=s

def scanReady (s : List Nat) : List Call → List Bool → Prop
  | [],[] => True
  | c::rest,b::bs => groupReady s c.group b ∧ scanReady s rest bs
  | _,_ => False

def scanVisits : List Call → List Bool → Nat
  | c::rest,b::bs => visits c.group c.caller + (if b then 0 else scanVisits rest bs)
  | _,_ => 0
def scanHalf : List Call → List Bool → Nat
  | c::rest,b::bs => half c.group c.caller + (if b then 0 else scanHalf rest bs)
  | _,_ => 0

def anySet (bs : List Bool) : Bool := bs.any id

theorem scan_body {d : Compact} {yes no : Certificate.Position} {calls : List Call}
    (h : scanCheck d yes no calls=true) {s : List Nat} {bs : List Bool} (rd : scanReady s calls bs) :
    Segment d ⟨scanStart no calls,s⟩ (scanVisits calls bs)
      ⟨⟨if anySet bs then yes else no,s⟩,scanHalf calls bs,scanHalf calls bs⟩ := by
  induction calls generalizing bs with
  | nil =>
    cases bs with
    | nil => exact ⟨rfl,by intro j lt; simp [scanVisits] at lt⟩
    | cons _ _ => contradiction
  | cons c rest ih =>
    cases bs with
    | nil => contradiction
    | cons b bs =>
      simp only [scanCheck,Bool.and_eq_true,decide_eq_true_eq] at h
      obtain ⟨⟨f,ok,eq⟩,restReady⟩ := rd
      have a := read_group_segment h.1.1.1.1.1 h.1.1.1.1.2 f ok c.caller h.1.1.1.2 b
      simp only [cfg,eq] at a
      cases b with
      | true =>
        rw [h.1.2] at a
        simpa [scanStart,scanVisits,scanHalf,anySet] using a
      | false =>
        rw [h.1.1.2] at a
        have tail := ih h.2 restReady
        have all := seg_append a tail
        simpa [scanStart,scanVisits,scanHalf,anySet] using all

def value : List Bool → Nat
  | [] => 0
  | b::bs => b.toNat+2*value bs

theorem any_correct (bs : List Bool) : anySet bs=true ↔ value bs≠0 := by
  induction bs with
  | nil => simp [anySet,value]
  | cons b bs ih =>
    cases b with
    | false =>
      change anySet bs=true ↔ 0+2*value bs≠0
      rw [ih]
      omega
    | true =>
      simp [anySet,value]

structure BranchProof where
  pc : Nat
  fetch : FetchProof
  callers : List Nat
  yes : Int
  no : Int
  argPaths : List (List Reader)
  deriving FromJson

def calls (groups : List Group) (q : BranchProof) : List Call :=
  (groups.zip q.callers).map (fun (g,i) => ⟨g,i⟩)

def fallthrough (d : Compact) (pc : Nat) : Certificate.Position :=
  if pc+1<d.entries.size then pcPosition d (pc+1) else .exit 1

def argCheck (d : Compact) (l : Layout) (q : BranchProof) (target : Nat) (rs : List Reader) : Bool :=
  target<16 && target<d.entries.size && rs.length==4 &&
  decide (pathStart (pcPosition d target) rs=rawPosition q.yes) &&
  rs.zipIdx.all (fun (r,k) =>
    l.rom.any (fun x=>x.pc==q.pc && x.field=="arg" && x.k==k && x.site==r.base) &&
    r.bit==(bit target k==1)) &&
  pathCheck d (pcPosition d target) false rs

def branchCheck (d : Compact) (l : Layout) (groups : List Group) (q : BranchProof) : Bool :=
  q.pc<d.entries.size && q.fetch.pc==q.pc && q.fetch.op==6 && fetchCheck d l q.fetch &&
  groups.length==8 && q.callers.length==8 &&
  decide (groups.map Group.dataBase=l.regBases.D.toList) &&
  decide (rawPosition q.no=fallthrough d q.pc) &&
  decide (rawPosition q.fetch.target=scanStart (rawPosition q.no) (calls groups q)) &&
  scanCheck d (rawPosition q.yes) (rawPosition q.no) (calls groups q) &&
  q.argPaths.length==16 && q.argPaths.zipIdx.all (fun (rs,target) => argCheck d l q target rs)

theorem branch_arg {d : Compact} {l : Layout} {gs : List Group} {q : BranchProof}
    (h : branchCheck d l gs q=true) (target : Fin 16) :
    argCheck d l q target.val q.argPaths[target.val]! = true := by
  simp only [branchCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  have qlen : q.argPaths.length=16 := h.1.2
  have lt : target.val<q.argPaths.length := by rw [qlen]; exact target.isLt
  have z : target.val<(q.argPaths.zipIdx 0).length := by simpa using lt
  have mem := List.getElem_mem (l:=q.argPaths.zipIdx 0) z
  rw [List.getElem_zipIdx,Nat.zero_add] at mem
  have ok := List.all_eq_true.mp h.2 _ mem
  simpa [getElem!_pos q.argPaths target.val lt] using ok

theorem arg_body {d : Compact} {l : Layout} {q : BranchProof} {target : Nat} {rs : List Reader}
    (h : argCheck d l q target rs=true) {s : List Nat}
    (len : s.length=(decode d).sites.length) (rd : readyPath s rs) :
    Segment d ⟨rawPosition q.yes,s⟩ 32 ⟨⟨pcPosition d target,s⟩,16,16⟩ := by
  simp only [argCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  have p := decode_path_body h.2 len rd
  rw [h.1.1.1.2,h.1.1.2] at p
  exact p

theorem fallthrough_boundary (d : Compact) (pc : Nat) (s : List Nat) :
    cpuBoundary d ⟨fallthrough d pc,s⟩=true := by
  unfold fallthrough
  split
  · simp [cpuBoundary,pc_checkpoint d _ (by assumption) s]
  · simp [cpuBoundary,checkpoint]

def branchVisits (cs : List Call) (bs : List Bool) := scanVisits cs bs + (if anySet bs then 32 else 0)
def branchHalf (cs : List Call) (bs : List Bool) := scanHalf cs bs + (if anySet bs then 16 else 0)

/-- Exact actual fetched instruction followed by actual D-read scan and
optional target decoder; state is untouched. All-zero last-slot
fallthrough is observable FAULT, never HALT. The assumptions are the
explicit physically ready ROM and RegCell encodings, not trace premises. -/
theorem branch_uniform {d : Compact} {l : Layout} {groups : List Group} {q : BranchProof}
    (h : branchCheck d l groups q=true)
    {target : Nat} {ars : List Reader} (arg : argCheck d l q target ars=true)
    {s : List Nat} (len : s.length=(decode d).sites.length)
    (fetchReady : readyPath s q.fetch.readers) (bs : List Bool)
    (scanReadyState : scanReady s (calls groups q) bs)
    (argReady : anySet bs=true → readyPath s ars) :
    let dest := if anySet bs then pcPosition d target else fallthrough d q.pc
    FirstExit (Certificate.advance (decode d)) (fun z => cpuBoundary d z=true)
      ⟨pcPosition d q.pc,s⟩ ⟨dest,s⟩ (32+branchVisits (calls groups q) bs) ∧
    meter (decode d) (32+branchVisits (calls groups q) bs) ⟨pcPosition d q.pc,s⟩=
      some ⟨⟨dest,s⟩,16+branchHalf (calls groups q) bs,16+branchHalf (calls groups q) bs⟩ := by
  simp only [branchCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  have fetchOk := h.1.1.1.1.1.1.1.1.2
  have pcEq := h.1.1.1.1.1.1.1.1.1.1.2
  have noEq := h.1.1.1.1.2
  have startEq := h.1.1.1.2
  have scanOk := h.1.1.2
  have scan := scan_body scanOk scanReadyState
  rw [←startEq] at scan
  dsimp only
  cases b : anySet bs with
  | false =>
    simp only [b,Bool.false_eq_true,if_false,noEq] at scan
    have theorem' := dispatch fetchOk len fetchReady scan (fallthrough_boundary d q.pc s)
    simpa [b,branchVisits,branchHalf,pcPosition,pcEq] using theorem'
  | true =>
    simp only [b,if_true] at scan
    have targetBody := arg_body arg len (argReady b)
    have body := seg_append scan targetBody
    have argBounds := arg
    simp only [argCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at argBounds
    have ep : cpuBoundary d ⟨pcPosition d target,s⟩=true := by
      simp [cpuBoundary,pc_checkpoint d target argBounds.1.1.1.1.2 s]
    have theorem' := dispatch fetchOk len fetchReady body ep
    simpa [b,branchVisits,branchHalf,pcPosition,pcEq] using theorem'

#print axioms branch_arg
#print axioms scan_body
#print axioms branch_uniform
end MarbleCore.Marbly8JNZ
