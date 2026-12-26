import Marbly8UniformBase

namespace MarbleCore.Marbly8Uniform
open Lean PriorArt Certificate Common HierarchicalReceipt RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Canonical MarbleCore.Marbly8Halt
open MarbleCore.Marbly8JMP MarbleCore.Marbly8JNZ MarbleCore.Marbly8Fetch
open MarbleCore.Dispatcher

/-- Static certificate tables. No source state, trace or expected
result is in this metadata. Every table row is tied to the genuine
site graph and to an unambiguous PC/op/target index. -/
structure ControlArtifact where
  halt : List HaltPath
  jump : List JumpProof
  fetch : List FetchProof
  branch : List BranchProof
  dGroups : List MarbleCore.ReadGroup.Group
  deriving FromJson

def indexedCheck (xs : List α) (n : Nat) (f : Nat → α → Bool) : Bool :=
  xs.length==n && xs.zipIdx.all (fun (x,i) => f i x)

theorem indexed_checked {xs : List α} {n : Nat} {f : Nat → α → Bool}
    (h : indexedCheck xs n f=true) (i : Nat) (lt : i<n) :
    ∃ hd : i<xs.length, f i (xs[i]'hd)=true := by
  simp only [indexedCheck,Bool.and_eq_true,beq_iff_eq] at h
  have hd : i<xs.length := by rwa [h.1]
  refine ⟨hd,?_⟩
  have z : i<(xs.zipIdx 0).length := by simpa using hd
  have mem := List.getElem_mem (l:=xs.zipIdx 0) z
  rw [List.getElem_zipIdx,Nat.zero_add] at mem
  exact List.all_eq_true.mp h.2 _ mem

def haltTableCheck (d : Compact) (l : Layout) (a : ControlArtifact) : Bool :=
  indexedCheck a.halt 16 (fun i q => q.pc==i && protectedHaltCheck d l q)
def jumpTableCheck (d : Compact) (l : Layout) (a : ControlArtifact) : Bool :=
  indexedCheck a.jump 256 (fun i q => q.pc==i/16 && q.target==i%16 && jumpCheck d l q)
def fetchTableCheck (d : Compact) (l : Layout) (a : ControlArtifact) : Bool :=
  indexedCheck a.fetch 256 (fun i q => q.pc==i/16 && q.op==i%16 && fetchCheck d l q)
def branchTableCheck (d : Compact) (l : Layout) (a : ControlArtifact) : Bool :=
  groupsCanonicalCheck l a.dGroups &&
  indexedCheck a.branch 16 (fun i q => q.pc==i && branchCheck d l a.dGroups q)

def controlCheck (d : Compact) (l : Layout) (a : ControlArtifact) : Bool :=
  check d && layoutCheck d l && checkCanonical d l && d.entries.size==16 &&
  haltTableCheck d l a && jumpTableCheck d l a && fetchTableCheck d l a && branchTableCheck d l a

theorem control_base {d : Compact} {l : Layout} {a : ControlArtifact} (h : controlCheck d l a=true) :
    check d=true ∧ layoutCheck d l=true ∧ checkCanonical d l=true ∧ d.entries.size=16 := by
  simp only [controlCheck,Bool.and_eq_true,beq_iff_eq] at h
  exact ⟨h.1.1.1.1.1.1.1,h.1.1.1.1.1.1.2,h.1.1.1.1.1.2,h.1.1.1.1.2⟩

theorem fetch_certificate {d : Compact} {l : Layout} {a : ControlArtifact}
    (h : controlCheck d l a=true) (pc op : Nat) (hp : pc<16) (ho : op<16) :
    ∃ q : FetchProof, q.pc=pc ∧ q.op=op ∧ fetchCheck d l q=true := by
  simp only [controlCheck,Bool.and_eq_true] at h
  have ht := h.1.2
  unfold fetchTableCheck at ht
  obtain ⟨bound,z⟩ := indexed_checked ht (16*pc+op) (by omega)
  refine ⟨a.fetch[16*pc+op]'bound,?_⟩
  simp only [Bool.and_eq_true,beq_iff_eq] at z
  have p : (16*pc+op)/16=pc := by omega
  have o : (16*pc+op)%16=op := by omega
  exact ⟨z.1.1.trans p,z.1.2.trans o,z.2⟩

theorem halt_certificate {d : Compact} {l : Layout} {a : ControlArtifact}
    (h : controlCheck d l a=true) (pc : Nat) (hp : pc<16) :
    ∃ q : HaltPath, q.pc=pc ∧ protectedHaltCheck d l q=true := by
  simp only [controlCheck,Bool.and_eq_true] at h
  have ht := h.1.1.1.2
  unfold haltTableCheck at ht
  obtain ⟨bound,z⟩ := indexed_checked ht pc hp
  exact ⟨a.halt[pc]'bound,by simpa using z⟩

theorem jump_certificate {d : Compact} {l : Layout} {a : ControlArtifact}
    (h : controlCheck d l a=true) (pc target : Nat) (hp : pc<16) (ht : target<16) :
    ∃ q : JumpProof, q.pc=pc ∧ q.target=target ∧ jumpCheck d l q=true := by
  simp only [controlCheck,Bool.and_eq_true] at h
  have hc := h.1.1.2
  unfold jumpTableCheck at hc
  obtain ⟨bound,z⟩ := indexed_checked hc (16*pc+target) (by omega)
  refine ⟨a.jump[16*pc+target]'bound,?_⟩
  simp only [Bool.and_eq_true,beq_iff_eq] at z
  have p : (16*pc+target)/16=pc := by omega
  have t : (16*pc+target)%16=target := by omega
  exact ⟨z.1.1.trans p,z.1.2.trans t,z.2⟩

theorem branch_certificate {d : Compact} {l : Layout} {a : ControlArtifact}
    (h : controlCheck d l a=true) (pc : Nat) (hp : pc<16) :
    ∃ q : BranchProof, q.pc=pc ∧ branchCheck d l a.dGroups q=true ∧ groupsCanonicalCheck l a.dGroups=true := by
  simp only [controlCheck,Bool.and_eq_true,branchTableCheck] at h
  obtain ⟨bound,z⟩ := indexed_checked h.2.2 pc hp
  simp only [Bool.and_eq_true,beq_iff_eq] at z
  exact ⟨a.branch[pc]'bound,z.1,z.2,h.2.1⟩

/-- Uniform control-instruction theorem from actual static artifact
only. No opcode-specific ready or body premise is supplied by caller. -/
theorem control_honesty_progress {d : Compact} {l : Layout} {a : ControlArtifact}
    (check : controlCheck d l a=true) {rom : Array Word} {s : State} {pc : Nat}
    (legal : Legal rom s pc) (op : rom[pc]!.op=0 ∨ rom[pc]!.op=1 ∨ rom[pc]!.op=6) :
    HonestyProgress d l rom s pc := by
  have base := control_base check
  have pcBound := legal.2.2.2.1
  rcases op with halt|jmp|jnz
  · obtain ⟨q,p,cert⟩ := halt_certificate check pc pcBound
    subst pc
    exact halt_honesty_progress base.2.2.1 cert legal halt
  · let target := rom[pc]!.arg%16
    obtain ⟨q,p,t,cert⟩ := jump_certificate check pc target pcBound (Nat.mod_lt _ (by decide))
    subst pc
    exact jump_honesty_progress base.2.2.1 cert legal jmp t.symm
  · obtain ⟨q,p,cert,ready⟩ := branch_certificate check pc pcBound
    subst pc
    exact branch_honesty_progress base.2.2.1 base.2.2.2 cert ready legal jnz

#print axioms control_base
#print axioms fetch_certificate
#print axioms control_honesty_progress
end MarbleCore.Marbly8Uniform
