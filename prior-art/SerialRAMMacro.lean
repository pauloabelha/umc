import SerialRAMRouting

namespace MarbleCore.SerialRAM12
open PriorArt Certificate HierarchicalReceipt Common
open RegisterCell RegisterBank OneBarrelReceiptAdapter

def localEvents (old : Bool) (op : Operation) : List Event :=
  ((capture RegisterCell.circuit (visits old op) (beginState old op)).map Prod.fst).getD []

theorem local_trace (old : Bool) (op : Operation) :
    capture RegisterCell.circuit (visits old op) (beginState old op) =
      some (localEvents old op,finishState old op) := by
  cases old <;> cases op <;> decide +kernel

def routedEvents (r : Nat) (old : Bool) (op : Operation) : List Event :=
  ((localEvents old op).map (liftEvent r)).map (redirectEvent exitWire)

/-- The cut monitor sees exactly the declared static completion route.
Internal events within one cell emit nothing through the cut. -/
def macroCut (r : Nat) (old : Bool) (op : Operation) : List CutWrite :=
  (boundaryWrite ⟨16*r,0,0,0,0,continuation r (exitPort old op)⟩).toList

set_option maxRecDepth 10000 in
theorem local_cut :
    ∀ (r : Fin 12) (old : Bool),
      transcript (routedEvents r.val old .read) = macroCut r.val old .read ∧
      transcript (routedEvents r.val old .write0) = macroCut r.val old .write0 ∧
      transcript (routedEvents r.val old .write1) = macroCut r.val old .write1 := by
  decide +kernel

theorem routed_cut (r : Fin 12) (old : Bool) (op : Operation) :
    transcript (routedEvents r.val old op) = macroCut r.val old op := by
  cases op
  · exact (local_cut r old).1
  · exact (local_cut r old).2.1
  · exact (local_cut r old).2.2

theorem routed_with_cut (pre post : List Bool) (old : Bool) (op : Operation)
    (size : pre.length+1+post.length = 12) :
    replay layout (routedEvents pre.length old op)
      (callConfig (pre ++ old :: post) pre.length op) = some (afterCall pre old post op) ∧
    (routedEvents pre.length old op).length = visits old op ∧
    TreeRAM12.contacts (routedEvents pre.length old op) = chargedContacts old op ∧
    transcript (routedEvents pre.length old op) = macroCut pre.length old op := by
  have ht := local_trace old op
  obtain ⟨rr,len⟩ := capture_replays ht
  have bank := replay_lift (readyState_size old) rr pre post
  rw [size] at bank
  have redirect := replay_redirect (f := exitWire) bank
  rw [layout_redirect,call_lift_exact,finish_lift_exact] at redirect
  have q := routed_cut (⟨pre.length,by omega⟩ : Fin 12) old op
  have total : TreeRAM12.contacts (localEvents old op) = chargedContacts old op := by
    cases old <;> cases op <;> decide +kernel
  refine ⟨redirect,by simp [routedEvents,len],?_,q⟩
  simpa [TreeRAM12.contacts,routedEvents,liftEvent,redirectEvent,List.map_map,Function.comp_def] using total

structure MacroState where
  pos : Position
  bits : List Bool
  deriving DecidableEq

def encode (s : MacroState) : Config := ⟨s.pos,readyStateBank s.bits⟩

structure Request where
  cell : Nat
  op : Operation

structure Outcome where
  state : MacroState
  calls : Nat
  charged : Nat
  cut : List CutWrite
  deriving DecidableEq

/-- A small proof-side macro specification, never a primitive executor.
Each next position is the actual hard-wired cell exit. -/
def macroStep (s : MacroState) (q : Request) : Option Outcome := do
  if s.pos ≠ call q.cell q.op then none else do
    let old ← s.bits[q.cell]?
    return ⟨⟨continuation q.cell (exitPort old q.op),s.bits.set q.cell (newBit old q.op)⟩,
      visits old q.op,chargedContacts old q.op,macroCut q.cell old q.op⟩

theorem macroStep_refines {s : MacroState} {q : Request} {v : Outcome}
    (h : macroStep s q = some v) (size : s.bits.length = 12) :
    ∃ es, replay layout es (encode s) = some (encode v.state) ∧ es.length = v.calls ∧
      TreeRAM12.contacts es = v.charged ∧ transcript es = v.cut ∧ v.state.bits.length = 12 := by
  unfold macroStep at h
  by_cases hp : s.pos = call q.cell q.op
  · simp [hp] at h
    cases look : s.bits[q.cell]? with
    | none => simp [look] at h
    | some old =>
      simp [look] at h
      subst v
      obtain ⟨idx,eq⟩ := List.getElem?_eq_some_iff.mp look
      let pre := s.bits.take q.cell
      let post := s.bits.drop (q.cell+1)
      have plen : pre.length = q.cell := by simp [pre,List.length_take,Nat.min_eq_left (Nat.le_of_lt idx)]
      have slen : pre.length+1+post.length = 12 := by simp [plen,post,List.length_drop,size]; omega
      have split : pre ++ old :: post = s.bits := by
        have u := List.take_append_drop q.cell s.bits
        rw [List.drop_eq_getElem_cons idx,eq] at u
        exact u
      have upd : s.bits.set q.cell (newBit old q.op) = pre ++ newBit old q.op :: post := by
        rw [List.set_eq_take_append_cons_drop,if_pos idx]
      obtain ⟨rr,len,charged,cut⟩ := routed_with_cut pre post old q.op slen
      refine ⟨routedEvents pre.length old q.op,?_,len,charged,?_,?_⟩
      · simpa [callConfig,afterCall,split,plen,encode,hp,upd] using rr
      · simpa [plen] using cut
      · simp [size]
  · simp [hp] at h

def accumulate : List Request → MacroState → Option Outcome
  | [],s => some ⟨s,0,0,[]⟩
  | q::qs,s => do
    let v ← macroStep s q
    let tail ← accumulate qs v.state
    return ⟨tail.state,v.calls+tail.calls,v.charged+tail.charged,v.cut++tail.cut⟩

theorem contacts_append (l r : List Event) :
    TreeRAM12.contacts (l++r) = TreeRAM12.contacts l + TreeRAM12.contacts r := by
  unfold TreeRAM12.contacts
  induction l with
  | nil => simp
  | cons e es ih => simp only [List.cons_append,List.map_cons,List.sum_cons,ih]; omega

theorem transcript_append (l r : List Event) :
    transcript (l++r) = transcript l ++ transcript r := by
  simp [transcript,List.filterMap_append]

/-- Every proved macro schedule expands to the chronological actual
microtrace with exact accumulated contact cost and external cut events. -/
theorem accumulate_refines {s : MacroState} {qs : List Request} {f : Outcome}
    (h : accumulate qs s = some f) (size : s.bits.length = 12) :
    ∃ es, replay layout es (encode s) = some (encode f.state) ∧
      es.length = f.calls ∧ TreeRAM12.contacts es = f.charged ∧ transcript es = f.cut := by
  induction qs generalizing s f with
  | nil =>
    simp [accumulate] at h; subst f
    exact ⟨[],rfl,rfl,rfl,rfl⟩
  | cons q qs ih =>
    simp only [accumulate] at h
    cases one : macroStep s q with
    | none => simp [one] at h
    | some v =>
      cases rest : accumulate qs v.state with
      | none => simp [one,rest] at h
      | some u =>
        simp [one,rest] at h; subst f
        obtain ⟨e,he,le,ce,te,sz⟩ := macroStep_refines one size
        obtain ⟨es,hes,les,ces,tes⟩ := ih rest sz
        refine ⟨e++es,?_,?_,?_,?_⟩
        · rw [replay_append,he]; exact hes
        · simp [le,les]
        · simp [contacts_append,ce,ces]
        · simp [transcript_append,te,tes]

#print axioms local_cut
#print axioms routed_with_cut
#print axioms macroStep_refines
#print axioms accumulate_refines
end MarbleCore.SerialRAM12
