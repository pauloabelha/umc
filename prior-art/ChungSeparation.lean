import ChungCompatibility

namespace PriorArt.ChungSeparation
open Common Network IOLanguage DirectedQuotient ChungCompatibility LanguageTensor

abbrev C := Bool ⊕ Bool
abbrev O := Option Bool
abbrev Local := Component Bool Bool O

def a : Local := ⟨fun i s => if i then some (some s,s) else some (none,true)⟩
def b : Local := ⟨fun i s => if i then some (some s,s) else none⟩

def classes : ClassMap Unit Bool O C :=
  ⟨fun _ i => .inl i, fun _ o => match o with
    | none => .inl false
    | some bit => .inr bit⟩

def dest : C → Position Unit Bool Bool
  | .inl i => .inlet () i
  | .inr o => .exit o

def q : Admissible Unit Bool O Bool C := ⟨classes,dest,by
  intro k i p; cases i; cases k <;> simp [classes,dest,eq_comm]⟩

def entry (i : Bool) : Unit × Bool := ((),i)
def circuit (c : Local) : Circuit Unit Bool O Bool Bool := ⟨fun _ => c,q.wire⟩
def init : Unit → Bool := fun _ => false

def atI (s : Unit → Bool) : Config Unit Bool Bool Bool := ⟨.inlet () false,s⟩

theorem a_loop (s : Unit → Bool) :
    advance (circuit a) (atI s) = some (atI (fun _ => true)) := by
  have upd : update s () true = (fun _ => true) := by funext u; cases u; simp
  simp [advance,circuit,a,q,Admissible.wire,classes,dest,atI,upd]

theorem b_block (s : Unit → Bool) :
    advance (circuit b) (atI s) = none := rfl

theorem a_no_exit (s : Unit → Bool) (n : Nat) (o : Bool) (t : Unit → Bool) :
    run (advance (circuit a)) n (atI s) ≠ some ⟨.exit o,t⟩ := by
  induction n generalizing s with
  | zero => intro e; cases e
  | succ n ih => simpa [run,a_loop] using ih (fun _ => true)

theorem b_no_exit (s : Unit → Bool) (n : Nat) (o : Bool) (t : Unit → Bool) :
    run (advance (circuit b)) n (atI s) ≠ some ⟨.exit o,t⟩ := by
  cases n with
  | zero => intro e; cases e
  | succ n => simp [run,b_block]

theorem hidden_i (c : Local) (s : Unit → Bool)
    (no : ∀ n o t, run (advance (circuit c)) n (atI s) ≠ some ⟨.exit o,t⟩) :
    (DirectedWiring.hidden (circuit c) entry).cross false s = none := by
  cases h : (DirectedWiring.hidden (circuit c) entry).cross false s with
  | none => rfl
  | some p =>
    obtain ⟨o,t⟩ := p
    obtain ⟨n,path⟩ := (DirectedWiring.hidden_iff _ _ _ _ _ _).mp h
    exact (no n o t path).elim

theorem hidden_j (c : Local) (s : Unit → Bool)
    (h : c.cross true (s ()) = some (some (s ()),s ())) :
    (DirectedWiring.hidden (circuit c) entry).cross true s = some (s (),s) := by
  apply (DirectedWiring.hidden_iff _ _ _ _ _ _).mpr
  refine ⟨1,?_⟩
  have upd : update s () (s ()) = s := by funext u; cases u; simp
  simp [run,DirectedWiring.entryState,circuit,entry,advance,h,q,Admissible.wire,classes,dest,upd]

theorem hidden_cross_equal :
    (DirectedWiring.hidden (circuit a) entry).cross =
    (DirectedWiring.hidden (circuit b) entry).cross := by
  funext i s
  cases i with
  | false => rw [hidden_i a s (a_no_exit s), hidden_i b s (b_no_exit s)]
  | true => rw [hidden_j a s rfl,hidden_j b s rfl]

theorem strict_equal (h : History Bool Bool) :
    accepts (DirectedWiring.hidden (circuit a) entry) init h ↔
    accepts (DirectedWiring.hidden (circuit b) entry) init h := by
  have e : DirectedWiring.hidden (circuit a) entry =
      DirectedWiring.hidden (circuit b) entry := by
    have h := hidden_cross_equal
    cases ha : DirectedWiring.hidden (circuit a) entry
    cases hb : DirectedWiring.hidden (circuit b) entry
    rw [ha,hb] at h
    simp at h
    cases h
    rfl
  rw [e]

def witness : List (Arc C) := [(.inl false,.inl false),(.inl true,.inr true)]

theorem a_ordinary : ordinaryQuotient q (fun _ => behavior a false) witness := by
  apply (ordinary_quotient_tagged q _ _).mpr
  refine ⟨[.visit ⟨(),false,none⟩,.visit ⟨(),true,some true⟩],?_,.refl _⟩
  intro i
  cases i
  exact ⟨true, true,rfl,true,rfl,rfl⟩

/-- Every real local visit of B from bit zero uses j and o0. -/
theorem b_trace_zero (h : History Bool O) (t : Bool) (p : trace b false h t) :
    ∀ v ∈ h, v = (true,some false) := by
  induction h with
  | nil => simp
  | cons v rest ih =>
    obtain ⟨i,o⟩ := v
    obtain ⟨u,step,tail⟩ := p
    cases i <;> simp [b] at step
    obtain ⟨rfl,rfl⟩ := step
    intro v mem
    rcases List.mem_cons.mp mem with e|e
    · exact e
    · exact ih tail v e

def Safe (p : Arc C) : Prop := p.2 = .inr true → p.1 = .inr true

theorem safe_fold {xs ys : List (Arc C)} (f : Fold xs ys)
    (h : ∀ p ∈ xs, Safe p) : ∀ p ∈ ys, Safe p := by
  cases f with
  | one pre post a b c =>
    intro p mem
    simp only [List.mem_append,List.mem_cons,List.not_mem_nil,or_false] at mem
    rcases mem with (m|rfl)|m
    · apply h; simp [m]
    · intro e
      have hbc := h (b,c) (by simp) e
      exact h (a,b) (by simp) hbc
    · apply h; simp [m]

theorem safe_contract {xs ys : List (Arc C)} (f : Contracts xs ys)
    (h : ∀ p ∈ xs, Safe p) : ∀ p ∈ ys, Safe p := by
  induction f with
  | refl => exact h
  | more _ one ih => exact safe_fold one ih

theorem visit_mem (raw : List (Raw Unit Bool O)) (i : Bool) (o : O)
    (h : Raw.visit ⟨(),i,o⟩ ∈ raw) : (i,o) ∈ project () (erase raw) := by
  induction raw with
  | nil => contradiction
  | cons r rest ih =>
    rcases List.mem_cons.mp h with eq|tail
    · subst r; simp [erase,project]
    · cases r <;> simp [erase,project,ih tail]

theorem b_ordinary_not : ¬ ordinaryQuotient q (fun _ => behavior b false) witness := by
  intro e
  obtain ⟨raw,t,contract⟩ := (ordinary_quotient_tagged q _ _).mp e
  have rawSafe : ∀ p ∈ raw.map (classArc q), Safe p := by
    intro p mem
    obtain ⟨x,hx,rfl⟩ := List.mem_map.mp mem
    cases x with
    | stutter p => intro e; exact e
    | visit v =>
      obtain ⟨j,i,o⟩ := v
      cases j
      obtain ⟨u,legal⟩ := t ()
      have hit := visit_mem raw i o hx
      have v := b_trace_zero _ u legal (i,o) hit
      cases v
      simp [Safe,classArc,Raw.arc,q,ClassMap.ofPort,classes]
  have bad := safe_contract contract rawSafe (.inl true,.inr true) (by simp [witness])
  have impossible := bad rfl
  cases impossible

theorem separation :
    (∀ h, accepts (DirectedWiring.hidden (circuit a) entry) init h ↔
      accepts (DirectedWiring.hidden (circuit b) entry) init h) ∧
    ordinaryQuotient q (fun _ => behavior a false) witness ∧
    ¬ ordinaryQuotient q (fun _ => behavior b false) witness :=
  ⟨strict_equal,a_ordinary,b_ordinary_not⟩

/-- Total variant: both i-transactions diverge, but only A changes its bit. -/
def bTotal : Local := ⟨fun i s => if i then some (some s,s) else some (none,s)⟩

theorem bTotal_loop (s : Unit → Bool) :
    advance (circuit bTotal) (atI s) = some (atI s) := by
  have upd : update s () (s ()) = s := by funext u; cases u; simp
  simp [advance,circuit,bTotal,q,Admissible.wire,classes,dest,atI,upd]

theorem bTotal_no_exit (s : Unit → Bool) (n : Nat) (o : Bool) (t : Unit → Bool) :
    run (advance (circuit bTotal)) n (atI s) ≠ some ⟨.exit o,t⟩ := by
  induction n with
  | zero => intro e; cases e
  | succ n ih => simpa [run,bTotal_loop] using ih

theorem hidden_total_equal :
    (DirectedWiring.hidden (circuit a) entry).cross =
    (DirectedWiring.hidden (circuit bTotal) entry).cross := by
  funext i s
  cases i with
  | false => rw [hidden_i a s (a_no_exit s), hidden_i bTotal s (bTotal_no_exit s)]
  | true => rw [hidden_j a s rfl,hidden_j bTotal s rfl]

theorem strict_total_equal (h : History Bool Bool) :
    accepts (DirectedWiring.hidden (circuit a) entry) init h ↔
    accepts (DirectedWiring.hidden (circuit bTotal) entry) init h := by
  have e : DirectedWiring.hidden (circuit a) entry =
      DirectedWiring.hidden (circuit bTotal) entry := by
    have h := hidden_total_equal
    cases ha : DirectedWiring.hidden (circuit a) entry
    cases hb : DirectedWiring.hidden (circuit bTotal) entry
    rw [ha,hb] at h
    simp at h
    cases h
    rfl
  rw [e]

theorem bTotal_trace_zero (h : History Bool O) (t : Bool) (p : trace bTotal false h t) :
    ∀ v ∈ h, v = (true,some false) ∨ v = (false,none) := by
  induction h with
  | nil => simp
  | cons v rest ih =>
    obtain ⟨i,o⟩ := v
    obtain ⟨u,step,tail⟩ := p
    cases i <;> simp [bTotal] at step
    · obtain ⟨rfl,rfl⟩ := step
      intro v mem
      rcases List.mem_cons.mp mem with e|e
      · exact Or.inr e
      · exact ih tail v e
    · obtain ⟨rfl,rfl⟩ := step
      intro v mem
      rcases List.mem_cons.mp mem with e|e
      · exact Or.inl e
      · exact ih tail v e

theorem bTotal_ordinary_not : ¬ ordinaryQuotient q (fun _ => behavior bTotal false) witness := by
  intro e
  obtain ⟨raw,t,contract⟩ := (ordinary_quotient_tagged q _ _).mp e
  have rawSafe : ∀ p ∈ raw.map (classArc q), Safe p := by
    intro p mem
    obtain ⟨x,hx,rfl⟩ := List.mem_map.mp mem
    cases x with
    | stutter p => intro e; exact e
    | visit v =>
      obtain ⟨j,i,o⟩ := v
      cases j
      obtain ⟨u,legal⟩ := t ()
      have hit := visit_mem raw i o hx
      rcases bTotal_trace_zero _ u legal (i,o) hit with v|v <;>
        cases v <;> simp [Safe,classArc,Raw.arc,q,ClassMap.ofPort,classes]
  have bad := safe_contract contract rawSafe (.inl true,.inr true) (by simp [witness])
  have impossible := bad rfl
  cases impossible

theorem total_primitives : (∀ i s, ∃ v, a.cross i s = some v) ∧
    (∀ i s, ∃ v, bTotal.cross i s = some v) := by
  constructor <;> intro i s <;> cases i <;> simp [a,bTotal]

/-- A and B are both total on local ports; their unfinished i-loop runs
    never reach an exit, and their complete public histories coincide,
    but ordinary unrestricted language permits a state-changing i-loop. -/
theorem total_separation :
    (∀ i s, ∃ v, a.cross i s = some v) ∧
    (∀ i s, ∃ v, bTotal.cross i s = some v) ∧
    (∀ h, accepts (DirectedWiring.hidden (circuit a) entry) init h ↔
      accepts (DirectedWiring.hidden (circuit bTotal) entry) init h) ∧
    ordinaryQuotient q (fun _ => behavior a false) witness ∧
    ¬ ordinaryQuotient q (fun _ => behavior bTotal false) witness :=
  ⟨total_primitives.1,total_primitives.2,strict_total_equal,a_ordinary,bTotal_ordinary_not⟩

#print axioms total_separation
#print axioms separation
end PriorArt.ChungSeparation
