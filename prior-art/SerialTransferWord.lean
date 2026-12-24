import SerialTransferBit

namespace MarbleCore.SerialRAMGenerator
open PriorArt Certificate HierarchicalReceipt Common
open RegisterCell

inductive Transfer where
  | load | store
  deriving DecidableEq

def source (s : Shape) (a i : Nat) : Transfer → Nat
  | .load => mem s a i
  | .store => ext s i
def destination (s : Shape) (a i : Nat) : Transfer → Nat
  | .load => ext s i
  | .store => mem s a i

def transferEntry (s : Shape) (i : Nat) : Transfer → Position
  | .load => decoderEntry s i
  | .store => call (ext s i) .read
def transferEnd : Transfer → Position
  | .load => .exit 0
  | .store => .exit 1

def transferNext (s : Shape) (i : Nat) (op : Transfer) : Position :=
  if i+1 < s.w then transferEntry s (i+1) op else transferEnd op

theorem transferNext_load (s : Shape) (i : Nat) :
    transferNext s i .load = loadAfter s i := by simp [transferNext,transferEntry,transferEnd,loadAfter]
theorem transferNext_store (s : Shape) (i : Nat) :
    transferNext s i .store = storeAfter s i := by simp [transferNext,transferEntry,transferEnd,storeAfter]

theorem source_bound (s : Shape) (a i : Nat) (op : Transfer)
    (ha : a < words s) (hi : i < s.w) : source s a i op < allCells s := by
  cases op
  · have h := (mem_bounds s a i ha hi).2
    simp only [source,allCells]; omega
  · exact (ext_bounds s i hi).2

theorem dest_bound (s : Shape) (a i : Nat) (op : Transfer)
    (ha : a < words s) (hi : i < s.w) : destination s a i op < allCells s := by
  cases op
  · exact (ext_bounds s i hi).2
  · have h := (mem_bounds s a i ha hi).2
    simp only [destination,allCells]; omega

theorem source_dest_disjoint (s : Shape) (a i j : Nat) (op : Transfer)
    (ha : a < words s) (hi : i < s.w) (hj : j < s.w) :
    source s a i op ≠ destination s a j op := by
  cases op
  · have h₁ := (mem_bounds s a i ha hi).2
    have h₂ := (ext_bounds s j hj).1
    simp only [source,destination]; omega
  · have h₁ := (ext_bounds s i hi).1
    have h₂ := (mem_bounds s a j ha hj).2
    simp only [source,destination]; omega

theorem dest_injective (s : Shape) (a i j : Nat) (op : Transfer)
    (h : destination s a i op = destination s a j op) : i = j := by
  cases op <;> simp [destination,mem,ext] at h <;> omega

def getBit (bits : List Bool) (r : Nat) : Bool := bits[r]?.getD false

theorem getBit_actual (bits : List Bool) (r : Nat) (bound : r < bits.length) :
    bits[r]? = some (getBit bits r) := by simp [getBit,List.getElem?_eq_getElem bound]

def mismatch (x y : Bool) : Nat := if x=y then 0 else 1

theorem bit_budget (s : Shape) (x y : Bool) :
    bitCalls s x y = 12*s.k+20+10*mismatch x y := by
  cases x <;> cases y <;> simp [bitCalls,writeCalls,mismatch] <;> omega

def nextBits (s : Shape) (a i : Nat) (op : Transfer) (bits : List Bool) : List Bool :=
  bits.set (destination s a i op) (getBit bits (source s a i op))

def bitError (s : Shape) (a i : Nat) (op : Transfer) (bits : List Bool) : Nat :=
  mismatch (getBit bits (destination s a i op)) (getBit bits (source s a i op))

structure TransferResult where
  bits : List Bool
  changed : Nat

/-- Proof-side specification. Actual routing comes from the theorem
below, never from this function at execution. -/
def transferSpec (s : Shape) (a : Nat) (op : Transfer) :
    Nat → Nat → List Bool → TransferResult
  | 0,_,bits => ⟨bits,0⟩
  | n+1,i,bits =>
    let tail := transferSpec s a op n (i+1) (nextBits s a i op bits)
    ⟨tail.bits,bitError s a i op bits + tail.changed⟩

theorem transfer_step (s : Shape) (a i : Nat) (bits : List Bool) (op : Transfer)
    (ar : AddressReady s a bits) (ha : a < words s) (hi : i < s.w) :
    ∃ es, replay (layout s) es (cfg (transferEntry s i op) bits) =
      some (cfg (transferNext s i op) (nextBits s a i op bits)) ∧
      es.length = 12*s.k+20+10*bitError s a i op bits ∧
      TreeRAM12.contacts es = 7*(12*s.k+20+10*bitError s a i op bits) ∧
      AddressReady s a (nextBits s a i op bits) := by
  have sf := getBit_actual bits (source s a i op) (by rw [ar.1]; exact source_bound s a i op ha hi)
  have dt := getBit_actual bits (destination s a i op) (by rw [ar.1]; exact dest_bound s a i op ha hi)
  cases op with
  | load =>
    obtain ⟨es,h,l,c,fr⟩ := load_bit s a i bits _ _ ar ha hi sf dt
    rw [← transferNext_load] at h
    rw [bit_budget] at l c
    exact ⟨es,h,l,c,fr⟩
  | store =>
    obtain ⟨es,h,l,c,fr⟩ := store_bit s a i bits _ _ ar ha hi sf dt
    rw [← transferNext_store] at h
    rw [bit_budget] at l c
    exact ⟨es,h,l,c,fr⟩

/-- The actual serial traversal from bit i through the last bit.
Every bit routes using the same retained address. Exact logical calls:
n*(12*k+20) plus ten for every destination bit that changes. -/
theorem transfer_walk (s : Shape) (a i n : Nat) (bits : List Bool) (op : Transfer)
    (ar : AddressReady s a bits) (ha : a < words s)
    (length : i+n = s.w) (positive : 0 < n) :
    let spec := transferSpec s a op n i bits
    ∃ es, replay (layout s) es (cfg (transferEntry s i op) bits) =
      some (cfg (transferEnd op) spec.bits) ∧
      es.length = n*(12*s.k+20)+10*spec.changed ∧
      TreeRAM12.contacts es = 7*(n*(12*s.k+20)+10*spec.changed) ∧
      AddressReady s a spec.bits := by
  dsimp only
  induction n generalizing i bits with
  | zero => omega
  | succ n ih =>
    have hi : i < s.w := by omega
    obtain ⟨es,first,len,cost,frame⟩ := transfer_step s a i bits op ar ha hi
    cases n with
    | zero =>
      have stop : ¬ i+1 < s.w := by omega
      simp only [transferNext,if_neg stop] at first
      refine ⟨es,first,?_,?_,frame⟩
      · simp only [transferSpec,Nat.add_zero,Nat.zero_add,Nat.one_mul]; exact len
      · simp only [transferSpec,Nat.add_zero,Nat.zero_add,Nat.one_mul]; exact cost
    | succ n =>
      have more : i+1 < s.w := by omega
      simp only [transferNext,if_pos more] at first
      obtain ⟨tail,hr,tl,tc,tf⟩ :=
        ih (i+1) (nextBits s a i op bits) frame (by omega) (by omega)
      refine ⟨es++tail,?_,?_,?_,tf⟩
      · rw [replay_append,first]; exact hr
      · simp only [List.length_append,len,tl,transferSpec,Nat.succ_mul,Nat.mul_add]; omega
      · rw [SerialRAM12.contacts_append,cost,tc]
        simp only [transferSpec,Nat.succ_mul,Nat.mul_add]; omega

/-- A whole-word LOAD/STORE from the actual entry, general k,w>0.
The destination is retained register/memory, not a word-wide outlet. -/
theorem whole_transfer (s : Shape) (a : Nat) (bits : List Bool) (op : Transfer)
    (ar : AddressReady s a bits) (ha : a < words s) (positive : 0 < s.w) :
    let spec := transferSpec s a op s.w 0 bits
    ∃ es, replay (layout s) es (cfg (transferEntry s 0 op) bits) =
      some (cfg (transferEnd op) spec.bits) ∧
      es.length = s.w*(12*s.k+20)+10*spec.changed ∧
      TreeRAM12.contacts es = 7*(s.w*(12*s.k+20)+10*spec.changed) ∧
      AddressReady s a spec.bits :=
  transfer_walk s a 0 s.w bits op ar ha (by simp) positive

#print axioms source_dest_disjoint
#print axioms transfer_step
#print axioms transfer_walk
#print axioms whole_transfer
end MarbleCore.SerialRAMGenerator
