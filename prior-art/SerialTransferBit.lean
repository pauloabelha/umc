import SerialDecoderGeneral

namespace MarbleCore.SerialRAMGenerator
open PriorArt Certificate HierarchicalReceipt Common
open RegisterCell RegisterBank

theorem mem_bounds (s : Shape) (a i : Nat) (ha : a < words s) (hi : i < s.w) :
    addrCells s ≤ mem s a i ∧ mem s a i < addrCells s + memoryCells s := by
  have mul := Nat.mul_le_mul_right s.w (show a+1 ≤ words s by omega)
  rw [Nat.succ_mul] at mul
  unfold mem memoryCells
  rw [Nat.mul_comm s.w a]
  omega

theorem mem_index (s : Shape) (a i : Nat) (hi : i < s.w) :
    (mem s a i-addrCells s)%s.w = i := by
  unfold mem
  rw [show addrCells s + s.w*a+i-addrCells s = s.w*a+i by omega,
    Nat.mul_add_mod,Nat.mod_eq_of_lt hi]

theorem ext_bounds (s : Shape) (i : Nat) (hi : i < s.w) :
    addrCells s + memoryCells s ≤ ext s i ∧ ext s i < allCells s := by
  unfold ext allCells; omega

theorem ext_index (s : Shape) (i : Nat) :
    ext s i - (addrCells s+memoryCells s) = i := by unfold ext; omega

theorem load_context (s : Shape) (a i : Nat) (hi : i < s.w) :
    contextDestination s i a = call (mem s a i) .read := by
  simp [contextDestination,hi]

theorem store_context (s : Shape) (a i b : Nat) (_hi : i < s.w) (hb : b < 2) :
    contextDestination s (s.w+2*i+b) a = call (mem s a i) (writeValue b) := by
  have h : ¬ s.w+2*i+b < s.w := by omega
  have eq : s.w+2*i+b-s.w = 2*i+b := by omega
  simp only [contextDestination,if_neg h,eq]
  rw [show (2*i+b)/2=i by omega,show (2*i+b)%2=b by omega]

theorem memory_read_wire (s : Shape) (a i b : Nat)
    (ha : a < words s) (hi : i < s.w) (hb : b < 2) :
    continuation s (mem s a i) b = call (ext s i) (writeValue b) := by
  have h := mem_bounds s a i ha hi
  simp [continuation,Nat.not_lt.mpr h.1,h.2,hb,mem_index s a i hi]

theorem exterior_read_wire (s : Shape) (i b : Nat)
    (hi : i < s.w) (hb : b < 2) :
    continuation s (ext s i) b = decoderEntry s (s.w+2*i+b) := by
  have h := ext_bounds s i hi
  have ha : ¬ ext s i < addrCells s := by omega
  simp [continuation,ha,Nat.not_lt.mpr h.1,hb,ext_index]

def loadAfter (s : Shape) (i : Nat) : Position :=
  if i+1 < s.w then decoderEntry s (i+1) else .exit 0

def storeAfter (s : Shape) (i : Nat) : Position :=
  if i+1 < s.w then call (ext s (i+1)) .read else .exit 1

theorem exterior_write_wire (s : Shape) (i : Nat) (b : Bool) (hi : i < s.w) :
    continuation s (ext s i) (2+b.toNat) = loadAfter s i := by
  have h := ext_bounds s i hi
  have ha : ¬ ext s i < addrCells s := by omega
  have hb : ¬ 2+b.toNat < 2 := by omega
  simp [continuation,ha,Nat.not_lt.mpr h.1,hb,ext_index,loadAfter]

theorem memory_write_wire (s : Shape) (a i : Nat) (b : Bool)
    (ha : a < words s) (hi : i < s.w) :
    continuation s (mem s a i) (2+b.toNat) = storeAfter s i := by
  have h := mem_bounds s a i ha hi
  have hb : ¬ 2+b.toNat < 2 := by omega
  simp [continuation,Nat.not_lt.mpr h.1,h.2,hb,mem_index s a i hi,storeAfter]

def writeCalls (old b : Bool) : Nat := if old=b then 8 else 18

theorem write_exact (s : Shape) (bits : List Bool) (r : Nat) (old b : Bool)
    (size : bits.length = allCells s) (look : bits[r]? = some old) :
    ∃ es, replay (layout s) es (cfg (call r (writeValue b.toNat)) bits) =
      some (cfg (continuation s r (2+b.toNat)) (bits.set r b)) ∧
      es.length = writeCalls old b ∧ TreeRAM12.contacts es = 7*writeCalls old b := by
  obtain ⟨idx,eq⟩ := List.getElem?_eq_some_iff.mp look
  let pre := bits.take r
  let post := bits.drop (r+1)
  have plen : pre.length = r := by simp [pre,List.length_take,Nat.min_eq_left (Nat.le_of_lt idx)]
  have slen : pre.length+1+post.length = allCells s := by
    simp [plen,post,List.length_drop,size]; omega
  have split : pre ++ old :: post = bits := by
    have u := List.take_append_drop r bits
    rw [List.drop_eq_getElem_cons idx,eq] at u
    exact u
  have upd : bits.set r b = pre ++ b :: post := by rw [List.set_eq_take_append_cons_drop,if_pos idx]
  obtain ⟨es,rr,len,charged⟩ := call_exact s pre post old (writeValue b.toNat) slen
  have newE : newBit old (writeValue b.toNat) = b := by cases b <;> rfl
  have exitE : exitPort old (writeValue b.toNat) = 2+b.toNat := by cases b <;> rfl
  have countE : visits old (writeValue b.toNat) = writeCalls old b := by cases old <;> cases b <;> decide
  have costE : chargedContacts old (writeValue b.toNat) = 7*writeCalls old b := by
    cases old <;> cases b <;> decide
  exact ⟨es,by simpa [plen,split,← upd,newE,exitE] using rr,len.trans countE,charged.trans costE⟩

def bitCalls (s : Shape) (old src : Bool) : Nat := 12*s.k+12+writeCalls old src

/-- General checked one-bit LOAD, including the actual dynamic decoder,
data-bearing memory exit, and destination register write. All retained
state changes are precisely one addressed logical RegisterCell update;
the local theorem expands that update to its actual synchronized physical
replicas and ready flags. -/
theorem load_bit (s : Shape) (a i : Nat) (bits : List Bool) (src old : Bool)
    (ar : AddressReady s a bits) (ha : a < words s) (hi : i < s.w)
    (fromLook : bits[mem s a i]? = some src) (toLook : bits[ext s i]? = some old) :
    ∃ es, replay (layout s) es (cfg (decoderEntry s i) bits) =
      some (cfg (loadAfter s i) (bits.set (ext s i) src)) ∧
      es.length = bitCalls s old src ∧ TreeRAM12.contacts es = 7*bitCalls s old src ∧
      AddressReady s a (bits.set (ext s i) src) := by
  have hc : i < contexts s := by unfold contexts; omega
  obtain ⟨dec,hdec,ld,cd⟩ := decoder_general s a i bits ar ha hc
  rw [load_context s a i hi] at hdec
  obtain ⟨rd,hr,lr,cr⟩ := read_exact s bits _ _ ar.1 fromLook
  have hb : src.toNat < 2 := by cases src <;> decide
  rw [memory_read_wire s a i src.toNat ha hi hb] at hr
  obtain ⟨wr,hw,lw,cw⟩ := write_exact s bits _ old src ar.1 toLook
  rw [exterior_write_wire s i src hi] at hw
  refine ⟨dec++rd++wr,?_,?_,?_,address_frame ar (by have := (ext_bounds s i hi).1; omega) src⟩
  · simp [replay_append,hdec,hr,hw]
  · simp [List.length_append,ld,lr,lw,bitCalls,Nat.add_assoc]
  · rw [SerialRAM12.contacts_append,SerialRAM12.contacts_append,cd,cr,cw]
    unfold bitCalls
    omega

theorem store_bit (s : Shape) (a i : Nat) (bits : List Bool) (src old : Bool)
    (ar : AddressReady s a bits) (ha : a < words s) (hi : i < s.w)
    (fromLook : bits[ext s i]? = some src) (toLook : bits[mem s a i]? = some old) :
    ∃ es, replay (layout s) es (cfg (call (ext s i) .read) bits) =
      some (cfg (storeAfter s i) (bits.set (mem s a i) src)) ∧
      es.length = bitCalls s old src ∧ TreeRAM12.contacts es = 7*bitCalls s old src ∧
      AddressReady s a (bits.set (mem s a i) src) := by
  have hb : src.toNat < 2 := by cases src <;> decide
  have hc : s.w+2*i+src.toNat < contexts s := by unfold contexts; omega
  obtain ⟨rd,hr,lr,cr⟩ := read_exact s bits _ _ ar.1 fromLook
  rw [exterior_read_wire s i src.toNat hi hb] at hr
  obtain ⟨dec,hdec,ld,cd⟩ := decoder_general s a _ bits ar ha hc
  rw [store_context s a i src.toNat hi hb] at hdec
  obtain ⟨wr,hw,lw,cw⟩ := write_exact s bits _ old src ar.1 toLook
  rw [memory_write_wire s a i src ha hi] at hw
  refine ⟨rd++dec++wr,?_,?_,?_,address_frame ar (mem_bounds s a i ha hi).1 src⟩
  · simp [replay_append,hr,hdec,hw]
  · simp [List.length_append,ld,lr,lw,bitCalls]; omega
  · rw [SerialRAM12.contacts_append,SerialRAM12.contacts_append,cr,cd,cw]
    unfold bitCalls
    omega

#print axioms write_exact
#print axioms load_bit
#print axioms store_bit
end MarbleCore.SerialRAMGenerator
