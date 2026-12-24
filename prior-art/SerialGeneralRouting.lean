import SerialDecoder

namespace MarbleCore.SerialRAMGenerator
open PriorArt Certificate HierarchicalReceipt Common
open RegisterCell RegisterBank

def cfg (p : Position) (bits : List Bool) : Config := ⟨p,readyStateBank bits⟩

theorem replay_same_sites {c c' : Circuit} (eq : c.sites = c'.sites)
    (es : List Event) (s : Config) : replay c es s = replay c' es s := by
  have move (s : Config) : eventStep c s = eventStep c' s := by
    rcases s with ⟨pos,store⟩
    cases pos <;> simp [eventStep,eq]
  induction es generalizing s with
  | nil => rfl
  | cons e es ih =>
    simp only [replay,checkEvent,move]
    cases h : eventStep c' s with
    | none => simp
    | some q => by_cases hq : q.fst = e <;> simp [hq,ih]

theorem call_exact (s : Shape) (pre post : List Bool) (old : Bool) (op : Operation)
    (size : pre.length+1+post.length = allCells s) :
    ∃ es, replay (layout s) es (cfg (call pre.length op) (pre ++ old :: post)) =
      some (cfg (continuation s pre.length (exitPort old op)) (pre ++ newBit old op :: post)) ∧
      es.length = visits old op ∧ TreeRAM12.contacts es = chargedContacts old op := by
  obtain ⟨_,_,es,h,len,_,_,charged⟩ := bank_honesty pre post old op
  rw [size] at h
  have rr := SerialRAM12.replay_redirect (f := exitWire s) h
  have eqsites : (SerialRAM12.redirect (bankCircuit (allCells s)) (exitWire s)).sites =
      (layout s).sites := rfl
  rw [replay_same_sites eqsites] at rr
  have start : SerialRAM12.redirectConfig (exitWire s) (liftConfig pre post (beginState old op)) =
      cfg (call pre.length op) (pre ++ old :: post) := by
    cases op <;> simp [SerialRAM12.redirectConfig,liftConfig,beginState,shiftPosition,call,entry,opCode,
      positionCode,entryMap,SerialRAM12.renameExit,cfg,readyStateBank,SerialRAM12.call,
      List.flatMap_append,List.append_assoc]
  have o : exitPort old op < 4 := by cases old <;> cases op <;> decide
  have div : (4*pre.length + exitPort old op)/4 = pre.length := by omega
  have mod : (4*pre.length + exitPort old op)%4 = exitPort old op := by omega
  have finish : SerialRAM12.redirectConfig (exitWire s) (liftConfig pre post (finishState old op)) =
      cfg (continuation s pre.length (exitPort old op)) (pre ++ newBit old op :: post) := by
    simp [SerialRAM12.redirectConfig,liftConfig,finishState,shiftPosition,SerialRAM12.renameExit,exitWire,
      div,mod,cfg,readyStateBank,List.flatMap_append,List.append_assoc]
  rw [start,finish] at rr
  exact ⟨_,rr,by simpa using len,
    by simpa [TreeRAM12.contacts,List.map_map,SerialRAM12.redirectEvent,Function.comp_def] using charged⟩

theorem logical_length (s : Shape) (a : Nat) (memWords : List Nat) (extWord : Nat) :
    (logical s a memWords extWord).length = allCells s := by
  unfold logical allCells memoryCells
  simp only [List.length_append,List.length_map,List.length_range,List.length_flatMap]
  have sumConst (xs : List Nat) :
      (xs.map fun _ => s.w).sum = xs.length*s.w := by
    induction xs with
    | nil => simp
    | cons a xs ih => simp [ih,Nat.succ_mul,Nat.add_comm]
  rw [sumConst,List.length_range]

theorem read_exact (s : Shape) (bits : List Bool) (r : Nat) (old : Bool)
    (size : bits.length = allCells s) (look : bits[r]? = some old) :
    ∃ es, replay (layout s) es (cfg (call r .read) bits) =
      some (cfg (continuation s r old.toNat) bits) ∧
      es.length = 12 ∧ TreeRAM12.contacts es = 84 := by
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
  obtain ⟨es,rr,len,charged⟩ := call_exact s pre post old .read slen
  exact ⟨es,by simpa [plen,split,newBit,exitPort] using rr,len,charged⟩

theorem read_decoder_cell (s : Shape) (a ctx d p : Nat) (memWords : List Nat) (extWord : Nat)
    (hc : ctx < contexts s) (hd : d < s.k) (hp : p < 2^d) :
    ∃ es,
      replay (layout s) es (cfg (call (node s ctx (heap d p)) .read) (logical s a memWords extWord)) =
        some (cfg (continuation s (node s ctx (heap d p)) (bitAt a (s.k-1-d)).toNat)
          (logical s a memWords extWord)) ∧
      es.length = 12 ∧ TreeRAM12.contacts es = 84 :=
  read_exact s _ _ _ (logical_length s a memWords extWord)
    (decoder_bit s a ctx d p memWords extWord hc hd hp)

#print axioms replay_same_sites
#print axioms call_exact
#print axioms read_decoder_cell
end MarbleCore.SerialRAMGenerator
