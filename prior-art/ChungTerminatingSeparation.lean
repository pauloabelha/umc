import ChungSeparation

namespace PriorArt.ChungTerminatingSeparation
open Common Network IOLanguage DirectedQuotient ChungCompatibility LanguageTensor ChungSeparation

def aDone : Local :=
  ⟨fun i s => if i then some (some s,s) else if s then some (some false,false) else some (none,true)⟩
def bDone : Local :=
  ⟨fun i s => if i then some (some s,s) else some (some false,false)⟩

def reset : Unit → Bool := fun _ => false

theorem hidden_i_reset (c : Local) (s : Unit → Bool)
    (n : Nat) (path : run (advance (circuit c)) n (atI s) = some ⟨.exit false,reset⟩) :
    (DirectedWiring.hidden (circuit c) entry).cross false s = some (false,reset) :=
  (DirectedWiring.hidden_iff _ _ _ _ _ _).mpr ⟨n,path⟩

theorem a_i_path (s : Unit → Bool) :
    ∃ n ≤ 2, run (advance (circuit aDone)) n (atI s) = some ⟨.exit false,reset⟩ := by
  cases hs : s () with
  | false =>
    refine ⟨2,by decide,?_⟩
    simp [run,advance,circuit,aDone,q,Admissible.wire,classes,dest,atI,hs]
    funext u; cases u; simp [reset]
  | true =>
    refine ⟨1,by decide,?_⟩
    simp [run,advance,circuit,aDone,q,Admissible.wire,classes,dest,atI,hs]
    funext u; cases u; simp [reset]

theorem b_i_path (s : Unit → Bool) :
    run (advance (circuit bDone)) 1 (atI s) = some ⟨.exit false,reset⟩ := by
  simp [run,advance,circuit,bDone,q,Admissible.wire,classes,dest,atI]
  funext u; cases u; simp [reset]

theorem hidden_cross_equal :
    (DirectedWiring.hidden (circuit aDone) entry).cross =
    (DirectedWiring.hidden (circuit bDone) entry).cross := by
  funext i s
  cases i with
  | false =>
    obtain ⟨n,_,path⟩ := a_i_path s
    rw [hidden_i_reset aDone s n path,hidden_i_reset bDone s 1 (b_i_path s)]
  | true => rw [hidden_j aDone s rfl,hidden_j bDone s rfl]

theorem all_completed :
    ∀ (c : Local), (c = aDone ∨ c = bDone) → ∀ i (s : Unit → Bool),
    ∃ n ≤ 2, ∃ o t,
      run (advance (circuit c)) n (DirectedWiring.entryState entry i s) =
      some ⟨.exit o,t⟩ := by
  intro c eq i s
  cases i with
  | false =>
    rcases eq with rfl|rfl
    · obtain ⟨n,h,path⟩ := a_i_path s
      exact ⟨n,h,false,reset,path⟩
    · exact ⟨1,by decide,false,reset,b_i_path s⟩
  | true =>
    have upd : update s () (s ()) = s := by funext u; cases u; simp
    refine ⟨1,by decide,s (),s,?_⟩
    rcases eq with rfl|rfl <;>
      simp [run,DirectedWiring.entryState,circuit,entry,advance,aDone,bDone,q,Admissible.wire,classes,dest,upd]

theorem a_ordinary : ordinaryQuotient q (fun _ => behavior aDone false) witness := by
  apply (ordinary_quotient_tagged q _ _).mpr
  refine ⟨[.visit ⟨(),false,none⟩,.visit ⟨(),true,some true⟩],?_,.refl _⟩
  intro i
  cases i
  exact ⟨true, true,rfl,true,rfl,rfl⟩

theorem b_trace_zero (h : History Bool O) (t : Bool) (p : trace bDone false h t) :
    ∀ v ∈ h, v = (true,some false) ∨ v = (false,some false) := by
  induction h with
  | nil => simp
  | cons v rest ih =>
    obtain ⟨i,o⟩ := v
    obtain ⟨u,step,tail⟩ := p
    cases i <;> simp [bDone] at step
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

theorem b_ordinary_not : ¬ ordinaryQuotient q (fun _ => behavior bDone false) witness := by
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
      rcases b_trace_zero _ u legal (i,o) hit with v|v <;>
        cases v <;> simp [Safe,classArc,Raw.arc,q,ClassMap.ofPort,classes]
  have bad := safe_contract contract rawSafe (.inl true,.inr true) (by simp [witness])
  have impossible := bad rfl
  cases impossible

theorem terminating_separation :
    (∀ i s, ∃ v, aDone.cross i s = some v) ∧
    (∀ i s, ∃ v, bDone.cross i s = some v) ∧
    ((DirectedWiring.hidden (circuit aDone) entry).cross =
     (DirectedWiring.hidden (circuit bDone) entry).cross) ∧
    (∀ (c : Local), (c = aDone ∨ c = bDone) → ∀ i (s : Unit → Bool),
      ∃ n ≤ 2, ∃ o t,
      run (advance (circuit c)) n (DirectedWiring.entryState entry i s) =
      some ⟨.exit o,t⟩) ∧
    ordinaryQuotient q (fun _ => behavior aDone false) witness ∧
    ¬ ordinaryQuotient q (fun _ => behavior bDone false) witness := by
  refine ⟨?_,?_,hidden_cross_equal,all_completed,a_ordinary,b_ordinary_not⟩
  · intro i s; cases i <;> cases s <;> simp [aDone]
  · intro i s; cases i <;> cases s <;> simp [bDone]

#print axioms terminating_separation
end PriorArt.ChungTerminatingSeparation
