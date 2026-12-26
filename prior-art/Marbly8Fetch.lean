import ROMPath

namespace MarbleCore.Marbly8Fetch
open Lean PriorArt Certificate Common HierarchicalReceipt RippleMeter
open FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8Halt MarbleCore.ROMPath

structure FetchProof where
  pc : Nat
  op : Nat
  target : Int
  readers : List Reader
  deriving FromJson

/-- Actual opcode-tree path from PC inlet to first instruction body
inlet (or HALT). This does not assume that the body is correct. -/
def fetchCheck (d : Compact) (l : Layout) (q : FetchProof) : Bool :=
  q.pc<d.entries.size && q.op<16 && rawValid d.siteCount q.target &&
  q.readers.length==4 &&
  decide (pathStart (rawPosition q.target) q.readers=rawPosition (Int.ofNat d.entries[q.pc]!)) &&
  q.readers.zipIdx.all (fun (r,k) => hasOpReader l q.pc k r.base && r.bit==(bit q.op k==1)) &&
  pathCheck d (rawPosition q.target) true q.readers

theorem fetch_uniform {d : Compact} {l : Layout} {q : FetchProof} (h : fetchCheck d l q=true)
    {state : List Nat} (len : state.length=(decode d).sites.length) (rd : readyPath state q.readers) :
    meter (decode d) 32 ⟨rawPosition (Int.ofNat d.entries[q.pc]!),state⟩ =
      some ⟨⟨rawPosition q.target,state⟩,16,16⟩ ∧
    ∀ j, 0<j → j<32 → ∃ t, run (Certificate.advance (decode d)) j
      ⟨rawPosition (Int.ofNat d.entries[q.pc]!),state⟩=some t ∧ checkpoint d t=false := by
  simp only [fetchCheck,Bool.and_eq_true,decide_eq_true_eq,beq_iff_eq] at h
  have size : q.readers.length=4 := h.1.1.1.2
  have start := h.1.1.2
  have path := path_meter h.2 len rd
  rw [size,start] at path
  refine ⟨path,?_⟩
  intro j jp jl
  obtain ⟨r,m,q'⟩ := path_prefix h.2 len rd j (by omega) (Or.inl jp)
  rw [start] at m
  exact ⟨r.finish,MarbleCore.RegisterALUWord.meter_runs m,q'⟩

#print axioms fetch_uniform
end MarbleCore.Marbly8Fetch
