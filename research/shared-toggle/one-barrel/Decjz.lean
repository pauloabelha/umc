import OneBarrelNetwork

/-! Direct one-room-per-bit ideal DECJZ, separate from the two-copy
add/subtract register. Caller identity for combined INC is not provided. -/
open FixedNeighbor FixedNeighbor.SignedReplay
namespace MarbleRelay.OneBarrel.Decjz

inductive Exit where
  | next | zero
  deriving DecidableEq

abbrev Memory := Store Nat

def entry : Nat → Pos Nat Exit
  | 0 => .inlet 0 1
  | i+1 => .inlet i 0

def up (width i : Nat) : Pos Nat Exit :=
  if i < width then .inlet i 1 else .terminal .zero

/-- S1 leaves via Continue. S0 visits the next higher bit, or starts
restoration on the highest bit. T restores in the opposite order. -/
def wires (width : Nat) : Wire Nat Exit := fun i _ arm =>
  if arm = 2 then up width (i+1)
  else if arm = 1 then .terminal .next
  else entry i

def writeBit (s : Memory) (i : Nat) (b : Bool) : Memory :=
  fun p => if p = i then .leaf b else s p

/-- Least significant digit first; stored at largest cell index. -/
def load : List Bool → Memory → Memory
  | [], s => s
  | b :: bs, s => load bs (writeBit s bs.length b)

private theorem outside (bs : List Bool) (s : Memory) (p : Nat)
    (h : bs.length ≤ p) : load bs s p = s p := by
  induction bs generalizing s with
  | nil => rfl
  | cons b bs ih =>
    rw [load, ih _ (by simp at h; omega), writeBit, if_neg (by simp at h; omega)]

private theorem agree (bs : List Bool) (s t : Memory) (p : Nat)
    (h : s p = t p) : load bs s p = load bs t p := by
  induction bs generalizing s t with
  | nil => exact h
  | cons b bs ih =>
    rw [load, load]
    apply ih
    simp [writeBit,h]

private theorem head (b : Bool) (bs : List Bool) (s : Memory) :
    load (b :: bs) s bs.length = .leaf b := by
  rw [load,outside _ _ _ (Nat.le_refl _)]
  simp [writeBit]

private theorem flip (b : Bool) (bs : List Bool) (s : Memory) :
    replace (load (b::bs) s) bs.length (.leaf (!b)) = load ((!b)::bs) s := by
  funext i
  by_cases hi : i = bs.length
  · subst i
    rw [head (!b) bs s]
    simp [replace]
  · simp only [replace, hi, if_false,load]
    apply agree
    simp [writeBit,hi]

def value : List Bool → Nat
  | [] => 0
  | b::bs => b.toNat + 2*value bs

/-- A real sense contact, not a source-level conditional oracle. -/
theorem sense (width : Nat) (b : Bool) (bs : List Bool) (s : Memory) :
    Steps (wires width) 1 (entry (bs.length+1)) (load (b::bs) s)
      (if b then .terminal .next else entry bs.length)
      (load ((!b)::bs) s) := by
  refine .more ?_ (.nil _ _)
  rw [entry,step,head,show changed 0 (.leaf b) = .leaf (!b) from rfl,flip]
  cases b <;> rfl

theorem through (width : Nat) (b : Bool) (bs : List Bool) (s : Memory) :
    Steps (wires width) 1 (.inlet bs.length 1) (load (b::bs) s)
      (up width (bs.length+1)) (load ((!b)::bs) s) := by
  refine .more ?_ (.nil _ _)
  rw [step,head,show changed 1 (.leaf b) = .leaf (!b) from rfl,flip]
  rfl

/-- Scan the actual S wires. On zero, all bits are flipped to one and
the control has reached the first restoration inlet, not yet Was zero. -/
theorem scan (width : Nat) (xs : List Bool) (s : Memory) :
    ∃ k ys, k ≤ xs.length ∧ ys.length = xs.length ∧
      Steps (wires width) k (entry xs.length) (load xs s)
        (if value xs = 0 then .inlet 0 1 else .terminal .next) (load ys s) ∧
      (if value xs = 0 then k = xs.length ∧ ys = List.replicate xs.length true
        else 0 < k ∧ value ys + 1 = value xs) := by
  induction xs generalizing s with
  | nil =>
    exact ⟨0,[],Nat.le_refl _,rfl,.nil _ _,by simp [value]⟩
  | cons b xs ih =>
    have first := sense width b xs s
    cases b with
    | true =>
      refine ⟨1,false::xs,by simp,rfl,?_,?_⟩
      · simpa [value] using first
      · simp [value] <;> omega
    | false =>
      simp at first
      obtain ⟨k,ys,bound,len,tail,h⟩ := ih (writeBit s xs.length true)
      refine ⟨k+1,true::ys,by simp; omega,by simp [len],?_,?_⟩
      · have eq : value (false::xs) = 0 ↔ value xs = 0 := by simp [value] <;> omega
        simp only [eq]
        have last : load (true::ys) s = load ys (writeBit s xs.length true) := by
          simp [load,len]
        rw [last]
        simpa [Nat.add_comm] using first.append tail
      · by_cases zero : value xs = 0
        · simp [zero] at h
          simp [value,zero,h.1,h.2,List.replicate_succ]
        · simp [zero] at h
          have pos : value xs > 0 := Nat.pos_of_ne_zero zero
          simp only [value,Bool.toNat_false,Bool.toNat_true,Nat.zero_add]
          rw [if_neg (by omega)]
          omega

/-- Restore a prefix of true bits, from the highest bit toward the low bit.
All earlier/later cells outside the prefix are preserved. -/
theorem restore (width n : Nat) (fit : n ≤ width) (s : Memory) :
    Steps (wires width) n (up width 0) (load (List.replicate n true) s)
      (up width n) (load (List.replicate n false) s) := by
  induction n generalizing s with
  | zero => exact .nil _ _
  | succ n ih =>
    have hn : n < width := by omega
    have first := ih (by omega) (writeBit s n true)
    have second := through width true (List.replicate n false) s
    have eq : load (List.replicate n false) (writeBit s n true) =
        load (true::List.replicate n false) s := by simp [load]
    have atNext : up width n = .inlet n 1 := if_pos hn
    rw [eq, atNext] at first
    simp only [List.length_replicate] at second
    have path := first.append second
    simpa [List.replicate_succ,load] using path

/-- Full separate DECJZ circuit. On positive input it decrements; on zero
every changed bit is restored before emitting the distinct zero exit.
The two result exits are different even for starts 0 and 1. -/
theorem decjz (xs : List Bool) (ne : xs ≠ []) (s : Memory) :
    ∃ k ys e, 0 < k ∧ k ≤ 2*xs.length ∧ ys.length = xs.length ∧
      Steps (wires xs.length) k (entry xs.length) (load xs s) (.terminal e) (load ys s) ∧
      (if value xs = 0 then e = .zero ∧ value ys = 0 ∧ k = 2*xs.length
       else e = .next ∧ value ys + 1 = value xs ∧ k ≤ xs.length) := by
  obtain ⟨k,ys,bound,len,path,h⟩ := scan xs.length xs s
  have width : 0 < xs.length := List.length_pos_iff.mpr ne
  by_cases zero : value xs = 0
  · simp [zero] at h path
    obtain ⟨rfl,rfl⟩ := h
    have undo := restore xs.length xs.length (Nat.le_refl _) s
    rw [up,if_pos width,up,if_neg (Nat.lt_irrefl _)] at undo
    refine ⟨2*xs.length,List.replicate xs.length false,.zero,by omega,by omega,by simp,?_,?_⟩
    · rw [show 2*xs.length = xs.length+xs.length by omega]
      exact path.append undo
    · simp [zero]
      induction xs.length with
      | zero => rfl
      | succ n ih => simp [List.replicate_succ,value,ih]
  · simp [zero] at path h
    exact ⟨k,ys,.next,h.1,by omega,len,path,by simp [zero,h.2,bound]⟩

theorem barrel_decjz {D : Type} {v : Device D} (ok : Works v)
    (xs : List Bool) (ne : xs ≠ []) (s : Memory) :
    ∃ k ys e, 0 < k ∧ k ≤ 2*xs.length ∧ ys.length = xs.length ∧
      (if value xs = 0 then e = .zero ∧ value ys = 0 ∧ k = 2*xs.length
       else e = .next ∧ value ys + 1 = value xs ∧ k ≤ xs.length) ∧
      ∀ (order : Nat → Delay Nat D) (stages : Nat → Nat → ReturnStage), ∃ z,
        run v (wires xs.length) order k ⟨entry xs.length,load xs s,stages⟩ = some z ∧
        z.pos = .terminal e ∧ z.bits = load ys s := by
  obtain ⟨k,ys,e,pos,bound,len,path,res⟩ := decjz xs ne s
  refine ⟨k,ys,e,pos,bound,len,res,?_⟩
  intro order stages
  exact lift ok order ⟨entry xs.length,load xs s,stages⟩ path

#print axioms scan
#print axioms restore
#print axioms decjz
#print axioms barrel_decjz
end MarbleRelay.OneBarrel.Decjz
