import FractionPriority
import CM2Lower

namespace UMC.FractionLayout
open UMC
abbrev F := FractionPriority.Fraction
inductive Local where
 | mul (pc : FractionTransfer.PC) | trial (pc : FractionTrial.PC)
 | restore (pc : FractionTransfer.PC) | rollback (pc : FractionTrial.PC)
 | hit | miss | fault
 deriving DecidableEq, Repr
inductive Label where
 | ready (i : Nat) | active (i : Nat) (l : Local) | halt | fault
 deriving DecidableEq, Repr
inductive Edge where
 | inc (r : CM2Lower.Reg) (next : Label)
 | dec (r : CM2Lower.Reg) (zero positive : Label)
 | wire (next : Label)

def transfers (p : Nat) : List FractionTransfer.PC :=
  [.eat] ++ (List.range p).map .bump ++ [.done]
def divides (q : Nat) : List FractionTrial.PC :=
  (List.range q).map .scan ++ [.carry] ++ (List.range q).map .done
def locals (f : F) : List Local :=
  (transfers f.p).map .mul ++ (divides f.q).map .trial ++
  (transfers f.q).map .restore ++ (divides f.p).map .rollback ++ [.hit,.miss,.fault]
def labels (P : List F) : List Label :=
  (List.range (P.length+1)).map .ready ++
  P.zipIdx.flatMap (fun (f,i) => (locals f).map (.active i))

def key : FractionPriority.State → Label × CM2Lower.Word
 | .ready i a b => (.ready i, ⟨a,b⟩)
 | .halt a b => (.halt, ⟨a,b⟩)
 | .fault a b => (.fault, ⟨a,b⟩)
 | .active i c =>
   match c with
   | .mul c => (.active i (.mul c.pc), ⟨c.a,c.b⟩)
   | .trial c => (.active i (.trial c.pc), ⟨c.a,c.b⟩)
   | .restore c => (.active i (.restore c.pc), ⟨c.a,c.b⟩)
   | .rollback c => (.active i (.rollback c.pc), ⟨c.a,c.b⟩)
   | .hit a b => (.active i .hit, ⟨a,b⟩)
   | .miss a b => (.active i .miss, ⟨a,b⟩)
   | .fault a b => (.active i .fault, ⟨a,b⟩)

def transfer (p : Nat) (a : FractionTransfer.PC → Label) (done : Label) (pc : FractionTransfer.PC) : Edge :=
 match FractionTransfer.code p pc with
 | some (.incB j) => .inc .b (a j)
 | some (.decA z j) => .dec .a (a z) (a j)
 | none => .wire done

def divide (q : Nat) (a : FractionTrial.PC → Label) (done : Nat → Label) (pc : FractionTrial.PC) : Edge :=
 match FractionTrial.code q pc with
 | some (.incA j) => .inc .a (a j)
 | some (.decB z j) => .dec .b (a z) (a j)
 | none => match pc with
   | .done r => .wire (done r)
   | _ => .wire .fault

def instruction (P : List F) : Label → Option Edge
 | .ready i => some (.wire (if P[i]?.isSome then .active i (.mul .eat) else .halt))
 | .active _ .hit => some (.wire (.ready 0))
 | .active i .miss => some (.wire (.ready (i+1)))
 | .active _ .fault => some (.wire .fault)
 | .active i l =>
   match P[i]? with
   | none => some (.wire (.active i l))
   | some f => some (match l with
     | .mul pc => transfer f.p (fun v => .active i (.mul v)) (.active i (.trial (.scan 0))) pc
     | .restore pc => transfer f.q (fun v => .active i (.restore v)) (.active i (.rollback (.scan 0))) pc
     | .trial pc => divide f.q (fun v => .active i (.trial v))
       (fun r => match r with
                 | 0 => .active i .hit
                 | r+1 => .active i (.restore (.bump r))) pc
     | .rollback pc => divide f.p (fun v => .active i (.rollback v))
       (fun r => match r with | 0 => .active i .miss | _+1 => .active i .fault) pc
     | _ => .wire .fault)
 | _ => none

def exec (e : Edge) (w : CM2Lower.Word) : Label × CM2Lower.Word :=
 match e with
 | .wire j => (j,w)
 | .inc r j => (j,w.write r (w.read r+1))
 | .dec r z j => if w.read r=0 then (z,w) else (j,w.write r (w.read r-1))

def symbolic (P : List F) (k : Label × CM2Lower.Word) : Label × CM2Lower.Word :=
  match instruction P k.1 with
  | none => k
  | some e => exec e k.2

theorem symbolicStep (P : List F) (s : FractionPriority.State) :
    symbolic P (key s) = key (FractionPriority.step P s) := by
  cases s with
  | ready i a b => cases h : P[i]? <;> simp [symbolic, key, instruction, exec, FractionPriority.step, h]
  | halt a b => rfl
  | fault a b => rfl
  | active i c =>
    cases c with
    | hit a b => rfl
    | miss a b => rfl
    | fault a b => rfl
    | mul c | restore c =>
      rcases c with ⟨pc,a,b⟩
      cases h : P[i]? <;> cases pc <;>
        simp [symbolic,key,instruction,exec,FractionPriority.step,h,FractionProgram.step,
          transfer,FractionTransfer.code,FractionTransfer.step,CM2Lower.Word.read,CM2Lower.Word.write]
      all_goals split <;> rfl
    | trial c | rollback c =>
      rcases c with ⟨pc,a,b⟩
      cases h : P[i]? with
      | none => cases pc <;> simp [symbolic,key,instruction,exec,FractionPriority.step,h]
      | some f =>
        cases pc with
        | scan r =>
          simp [symbolic,key,instruction,exec,FractionPriority.step,h,FractionProgram.step,
            divide,FractionTrial.code,FractionTrial.step,CM2Lower.Word.read,CM2Lower.Word.write]
          split <;> rfl
        | carry => simp [symbolic,key,instruction,exec,FractionPriority.step,h,FractionProgram.step,
            divide,FractionTrial.code,FractionTrial.step,CM2Lower.Word.read,CM2Lower.Word.write]
        | done r => cases r <;> simp [symbolic,key,instruction,exec,FractionPriority.step,h,FractionProgram.step,
            divide,FractionTrial.code,FractionTransfer.bumpPC]

def address (P : List F) : Label → Nat
 | .halt => (labels P).length
 | .fault => (labels P).length+1
 | l => (labels P).findIdx (fun v => decide (v=l))

def live (P : List F) (l : Label) : Prop :=
  l ∈ labels P ∨ l = .halt ∨ l = .fault

def routes (e : Edge) : List Label :=
  match e with | .inc _ j | .wire j => [j] | .dec _ z j => [z,j]

def checked (P : List F) : Bool :=
  (labels P).all fun l =>
    match instruction P l with
    | none => false
    | some e => (routes e).all fun k =>
      decide (k ∈ labels P ∨ k = .halt ∨ k = .fault)

def edgeAt (P : List F) : Edge → CM2Lower.Edge
 | .inc r j => .inc r (address P j)
 | .dec r z j => .dec r (address P z) (address P j)
 | .wire j => .wire (address P j)

def graph (P : List F) : List CM2Lower.Edge :=
  (labels P).map (fun l => ((instruction P l).map (edgeAt P)).getD (.wire (address P .fault)))

def encoded (P : List F) (k : Label × CM2Lower.Word) : CM2Lower.State :=
  ⟨address P k.1, k.2⟩

theorem labelInstruction (P : List F) (l : Label) (h : l ∈ labels P) :
    l ≠ .halt ∧ l ≠ .fault := by
  unfold labels at h
  rw [List.mem_append, List.mem_map, List.mem_flatMap] at h
  rcases h with ⟨_,_,h⟩ | ⟨⟨f,i⟩,_,hm⟩
  · subst l; simp
  · obtain ⟨_,_,hm⟩ := List.mem_map.mp hm
    subst l; simp

theorem fetchLabel (P : List F) (l : Label) (h : l ∈ labels P) :
    (labels P)[address P l]? = some l := by
  obtain ⟨neh,nef⟩ := labelInstruction P l h
  have ea : address P l = (labels P).findIdx (fun v => decide (v=l)) := by
    cases l <;> first | rfl | contradiction
  have ht : ((labels P).findIdx (fun v => decide (v=l))) < (labels P).length :=
    List.findIdx_lt_length_of_exists ⟨l,h,by simp⟩
  rw [ea, List.getElem?_eq_getElem ht]
  have hfind := List.findIdx_getElem (w := ht)
  simpa using hfind

theorem edgeRun (P : List F) (e : Edge) (l : Label) (w : CM2Lower.Word) :
    CM2Lower.srcAtomic (edgeAt P e) (encoded P (l,w)) = encoded P (exec e w) := by
  cases e with
  | inc => rfl
  | wire => rfl
  | dec => simp only [edgeAt, CM2Lower.srcAtomic, encoded, exec]; split <;> rfl

theorem edgeSound (P : List F) (l : Label) (h : live P l) (w : CM2Lower.Word) :
    CM2Lower.srcStep (graph P) (encoded P (l,w)) = encoded P (symbolic P (l,w)) := by
  rcases h with h | rfl | rfl
  · have hc : ∃ e, instruction P l = some e := by
      obtain ⟨h₁,h₂⟩ := labelInstruction P l h
      cases l with
      | halt => contradiction
      | fault => contradiction
      | ready i => exact ⟨_,rfl⟩
      | active i c => cases c <;> simp [instruction] <;> split <;> simp_all
    obtain ⟨e,he⟩ := hc
    have hh := fetchLabel P l h
    have hg : (graph P)[address P l]? = some (edgeAt P e) := by
      simp [graph,List.getElem?_map,hh,he]
    change (match (graph P)[address P l]? with
      | none => encoded P (l,w) | some a => CM2Lower.srcAtomic a (encoded P (l,w))) = _
    rw [hg]
    change CM2Lower.srcAtomic (edgeAt P e) (encoded P (l,w)) = _
    rw [edgeRun]
    simp [symbolic,he]
  · have ha : address P .halt = (graph P).length := by simp [address,graph]
    simp [CM2Lower.srcStep,encoded,symbolic,instruction,ha]
  · have ha : address P .fault = (graph P).length+1 := by simp [address,graph]
    simp [CM2Lower.srcStep,encoded,symbolic,instruction,ha]

theorem branches (e : Edge) (w : CM2Lower.Word) : (exec e w).1 ∈ routes e := by
  cases e with
  | wire => simp [exec,routes]
  | inc => simp [exec,routes]
  | dec r z j => simp only [exec,routes]; split <;> simp

theorem closed (P : List F) (hc : checked P = true)
    (k : Label × CM2Lower.Word) (h : live P k.1) :
    live P (symbolic P k).1 := by
  rcases k with ⟨l,w⟩
  rcases h with hm | hl | hf
  · have all := List.all_eq_true.mp hc l hm
    cases he : instruction P l with
    | none => simp [he] at all
    | some e =>
      simp only [he] at all
      simp only [symbolic,he]
      unfold live
      exact of_decide_eq_true (List.all_eq_true.mp all _ (branches e w))
  · change l = .halt at hl
    subst l; exact Or.inr (Or.inl rfl)
  · change l = .fault at hf
    subst l; exact Or.inr (Or.inr rfl)

theorem finite (P : List F) (hc : checked P = true) (n : Nat)
   (s : FractionPriority.State) (h : live P (key s).1) :
   CM2Lower.iter (CM2Lower.srcStep (graph P)) n (encoded P (key s)) =
   encoded P (key (FractionProgram.iter (FractionPriority.step P) n s)) := by
  induction n generalizing s with
  | zero => rfl
  | succ n ih =>
    rw [CM2Lower.iter,edgeSound P _ h,symbolicStep,FractionProgram.iter]
    apply ih
    rw [←symbolicStep]
    exact closed P hc _ h

@[simp] theorem readyMem (P : List F) (i : Nat) :
    .ready i ∈ labels P ↔ i ≤ P.length := by
  simp [labels, List.mem_flatMap, List.mem_range, Nat.lt_succ_iff]

@[simp] theorem activeMem (P : List F) (i : Nat) (l : Local) :
    .active i l ∈ labels P ↔ ∃ f, P[i]? = some f ∧ l ∈ locals f := by
  simp only [labels,List.mem_append,List.mem_map,List.mem_flatMap,Label.active.injEq]
  constructor
  · rintro (⟨_,_,h⟩ | ⟨⟨f,j⟩,hm,⟨v,hv,hj,he⟩⟩)
    · cases h
    · change j = i at hj
      subst i
      subst v
      obtain ⟨_,hi,eq⟩ := List.mem_zipIdx hm
      simp only [Nat.zero_add,Nat.sub_zero] at hi eq
      exact ⟨f, by rw [List.getElem?_eq_getElem hi,eq],hv⟩
  · rintro ⟨f,hf,hl⟩
    obtain ⟨hi,eq⟩ := List.getElem?_eq_some_iff.mp hf
    right
    refine ⟨(f,i),?_,l,hl,rfl,rfl⟩
    apply List.mem_iff_getElem.mpr
    have hi' : i < (P.zipIdx).length := by simpa using hi
    exact ⟨i,hi',by rw [List.getElem_zipIdx hi',eq,Nat.zero_add]⟩

@[simp] theorem mulMem (f : F) (v : FractionTransfer.PC) :
   .mul v ∈ locals f ↔ v ∈ transfers f.p := by
  simp [locals]
@[simp] theorem trialMem (f : F) (v : FractionTrial.PC) :
   .trial v ∈ locals f ↔ v ∈ divides f.q := by
  simp [locals]
@[simp] theorem restoreMem (f : F) (v : FractionTransfer.PC) :
   .restore v ∈ locals f ↔ v ∈ transfers f.q := by
  simp [locals]
@[simp] theorem rollbackMem (f : F) (v : FractionTrial.PC) :
   .rollback v ∈ locals f ↔ v ∈ divides f.p := by
  simp [locals]
@[simp] theorem bumpMem (p n : Nat) :
   .bump n ∈ transfers p ↔ n < p := by simp [transfers]
@[simp] theorem scanMem (p n : Nat) :
   .scan n ∈ divides p ↔ n < p := by simp [divides]
@[simp] theorem doneMem (p n : Nat) :
   .done n ∈ divides p ↔ n < p := by simp [divides]

@[simp] theorem carryMem (p : Nat) : .carry ∈ divides p := by simp [divides]

theorem checkAll (P : List F) : checked P = true := by
  apply List.all_eq_true.mpr
  intro l hl
  cases l with
  | halt => exact False.elim ((labelInstruction P .halt hl).1 rfl)
  | fault => exact False.elim ((labelInstruction P .fault hl).2 rfl)
  | ready i =>
    cases h : P[i]? with
    | none => simp [instruction, h, routes]
    | some f => simp [instruction,h,routes,transfers]
  | active i l =>
    obtain ⟨f,hf,hm⟩ := (activeMem P i l).mp hl
    have hi := (List.getElem?_eq_some_iff.mp hf).choose
    rcases f with ⟨p,q,hp,hq⟩
    cases l with
    | hit => simp [instruction,routes]
    | miss => simpa [instruction,routes] using hi
    | fault => simp [instruction,routes]
    | mul v | restore v =>
      cases v with
      | eat =>
        cases p <;> cases q <;> simp_all [instruction,routes,transfer,FractionTransfer.code,
          FractionTransfer.bumpPC,transfers]
      | bump n =>
        cases n <;> simp_all [instruction,routes,transfer,FractionTransfer.code,
          FractionTransfer.bumpPC,transfers] <;> omega
      | done => simp_all [instruction,routes,transfer,FractionTransfer.code]
    | trial v | rollback v =>
      cases v with
      | scan n =>
        simp only [trialMem,rollbackMem,scanMem] at hm
        simp [instruction,hf,routes,divide,FractionTrial.code]
        split <;> simp_all <;> omega
      | carry => simp_all [instruction,routes,divide,FractionTrial.code]
      | done n => cases n <;> simp_all [instruction,routes,divide,FractionTrial.code,locals] <;> omega

theorem initialLive (P : List F) (x : Nat) : live P (key (.ready 0 x 0)).1 := by
  left
  exact List.mem_append_left _ (List.mem_map.mpr ⟨0,by simp,rfl⟩)

theorem targetFinite (P : List F) (hc : checked P = true) (n : Nat)
    (s : FractionPriority.State) (h : live P (key s).1) :
    ∃ ticks, CM2Lower.iter (CM2Lower.tgtStep (CM2Lower.lower (graph P))) ticks
        (CM2Lower.encode (encoded P (key s))) =
      CM2Lower.encode (encoded P (key (FractionProgram.iter (FractionPriority.step P) n s))) := by
  obtain ⟨ticks,ht⟩ := CM2Lower.finiteRun (graph P) n (encoded P (key s))
  exact ⟨ticks, ht.trans (congrArg CM2Lower.encode (finite P hc n s h))⟩

def halves : List F := [⟨1,2,by decide,by decide⟩]
def exStart : CM2Lower.State := CM2Lower.encode (encoded halves (key (.ready 0 12 0)))
def exCode := CM2Lower.lower (graph halves)
example : checked halves = true := rfl


/-- The first out-of-range address denotes a real halt; the next denotes a fault. -/
theorem classify (P : List F) (l : Label) (h : live P l) :
    (address P l = (graph P).length ↔ l = .halt) ∧
    (address P l = (graph P).length+1 ↔ l = .fault) := by
  rcases h with hm | rfl | rfl
  · have hlt : address P l < (labels P).length :=
      (List.getElem?_eq_some_iff.mp (fetchLabel P l hm)).choose
    obtain ⟨nh,nf⟩ := labelInstruction P l hm
    simp only [graph,List.length_map]
    exact ⟨⟨by omega, fun h => (nh h).elim⟩,⟨by omega, fun h => (nf h).elim⟩⟩
  · simp [address,graph]
  · simp [address,graph]

set_option maxRecDepth 8000 in
example : CM2Lower.iter (CM2Lower.tgtStep exCode) 211 exStart = ⟨60,⟨3,0⟩⟩ := rfl
set_option maxRecDepth 8000 in
example : ((List.range 211).all fun n =>
    decide ((CM2Lower.iter (CM2Lower.tgtStep exCode) n exStart).pc < exCode.length)) = true := rfl

#print axioms symbolicStep
#print axioms finite
#print axioms targetFinite
#print axioms classify

end UMC.FractionLayout
