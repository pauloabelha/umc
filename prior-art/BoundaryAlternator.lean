import ResetTable
import Binary

/-!
# A two-entrance boundary for a deterministic partial step

The active observation returns to the same entrance while taking one
source step. An inactive call resets. At a halted source configuration
the active entrance returns to its opposite without changing the store.
All visits here count rows in the abstract table. A local implementation
can spend many primitive visits in a single row.
-/

namespace PriorArt.BoundaryAlternator

open ResetTable OperationalQuotient IOLanguage BoundaryInsulation SelectiveResidual

def machineStep {n : Nat} (M : Cocke.Machine n) (c : Cocke.Config n) : Option (Cocke.Config n) :=
  (M c.state c.read).map (Cocke.move c)

variable {C : Type} (F : C → Option C) (x : C)

def row (i : Bool) (s : C × Bool) : Loc Bool × (C × Bool) :=
  if i = s.2 then
    match F s.1 with
    | none => (.inl (!i),s)
    | some y => (.inl i,(y,!i))
  else (.inr (),(x,false))

theorem complete_reset (i : Bool) (s : C × Bool) :
    complete (row F x) i s = (.inr (),(x,false)) := by
  obtain ⟨c,b⟩ := s
  cases i <;> cases b <;> cases h : F c <;> simp [complete,row,h]

def table : Table Bool :=
  ⟨C × Bool,(x,false),row F x,complete_reset F x⟩

theorem hidden_reset (i : Bool) (s : Unit → C × Bool) :
    (DirectedWiring.hidden (circuit (table F x)) entry).cross i s =
      some ((),fun _ => (x,false)) :=
  hidden_constant (table F x) i s

theorem bounded_visits (i : Bool) (s : Unit → C × Bool) :
    ∃ n, 0 < n ∧ n ≤ 2 ∧
      Common.run (Network.advance (circuit (table F x))) n (DirectedWiring.entryState entry i s) =
        some ⟨.exit (),fun _ => (x,false)⟩ :=
  network_reset_in_two (table F x) i s

def HaltAt (n : Nat) : Prop := ∃ y, Common.run F n x = some y ∧ F y = none

def Halts : Prop := ∃ n, HaltAt F x n

def Agreement (r : Bool → C × Bool) : Prop :=
  ∀ h, wrappedQuotient (circuit (table F x)) entry (fun _ => false) r
      (constStore (table F x) (x,false)) h ↔
    ∃ calls, Decorated h calls ∧
      accepts (DirectedWiring.hidden (circuit (table F x)) entry)
        (constStore (table F x) (x,false)) calls

def Bad (r : Bool → C × Bool) (h : List (Letter Bool)) : Prop :=
  wrappedQuotient (circuit (table F x)) entry (fun _ => false) r
      (constStore (table F x) (x,false)) h ∧
    ¬ ∃ calls, Decorated h calls ∧
      accepts (DirectedWiring.hidden (circuit (table F x)) entry)
        (constStore (table F x) (x,false)) calls

def Obstruction (s : C × Bool) (h : List (Letter Bool)) : Prop :=
  Legal (Ordinary (table F x) (fun _ => false)) s h ∧ ¬ Legal (Strict (table F x)) s h

theorem obstruction_iff (r : Bool → C × Bool) (w : List (Letter Bool)) :
    Bad F x r w ↔ Obstruction F x (x,false) w := by
  unfold Bad Obstruction
  rw [wrapped_quotient_iff _ _ entry_inj (terminal_rep (table F x)),
    SelectiveOperational.actual_eq _ _ entry_inj, ← strict_legal_iff]
  exact and_congr
    (legal_iff (table F x) _ _ (fun s a t => ordinary_iff (table F x) _ s t a) _ w)
    (not_congr (legal_iff (table F x) _ _ (fun s a t => strict_iff (table F x) s t a) _ w))

theorem agreement_iff (r : Bool → C × Bool) :
    Agreement F x r ↔ ∀ w, ¬ Bad F x r w := by
  unfold Agreement
  rw [safe_quotient_iff]
  simp only [obstruction_iff,Obstruction,Safe]
  constructor
  · exact fun eq w h => h.2 ((eq w).mp h.1)
  · intro no w
    refine ⟨fun h => ?_,legal_mono (fun _ _ _ h => .strict h) _ _⟩
    exact Classical.byContradiction fun bad => no w ⟨h,bad⟩

/-- The driver only needs to alternate. The final cross-return is the
    only forbidden observation. -/
def signal (i : Bool) : Nat → List (Letter Bool)
  | 0 => [(.inl i,.inl (!i))]
  | n+1 => (.inl i,.inl i) :: signal (!i) n

theorem signal_length (i : Bool) (n : Nat) : (signal i n).length = n+1 := by
  induction n generalizing i with
  | zero => rfl
  | succ n ih => simp [signal,ih]

theorem signal_obstruction {y : C} (i : Bool) {n : Nat} (halt : HaltAt F y n) :
    Obstruction F x (y,i) (signal i n) := by
  obtain ⟨z,stops,last⟩ := halt
  induction n generalizing y i with
  | zero =>
    cases Option.some.inj stops
    refine ⟨⟨(z,i),.stop i (!i) _ _ ?_ rfl,trivial⟩,?_⟩
    · simp [step,table,row,last]
    · rw [strict_words]
      intro h
      have bad := h (.inl i,.inl (!i)) (by simp [signal])
      cases i <;> simp [Allowed] at bad
  | succ n ih =>
    cases e : F y with
    | none => simp [Common.run,e] at stops
    | some t =>
      obtain ⟨ok,bad⟩ := ih (!i) (y := t) (by simpa [Common.run,e] using stops)
      refine ⟨⟨(t,!i),.stop i i _ _ ?_ rfl,ok⟩,?_⟩
      · simp [step,table,row,e]
      · rw [strict_words]
        exact fun all => bad ((strict_words _ _ _).mpr
          fun a ha => all a (List.mem_cons_of_mem _ ha))

/-- An execution may include arbitrarily many resets and idle moves.
    Keep the index of the current configuration along the source orbit.
    A forbidden letter can only be reached at a halting configuration. -/
theorem obstruction_lower (w : List (Letter Bool)) (s : C × Bool) (k : Nat)
    (atK : Common.run F k x = some s.1) (bad : Obstruction F x s w) :
    ∃ n, HaltAt F x n ∧ n < k + w.length := by
  induction w generalizing s k with
  | nil => exact (bad.2 trivial).elim
  | cons a w ih =>
    obtain ⟨⟨t,st,tail⟩,fail⟩ := bad
    have rest : Allowed a → Obstruction F x t w := by
      intro ok
      refine ⟨tail,fun yes => fail ((strict_words _ _ _).mpr ?_)⟩
      intro b hb
      rcases List.mem_cons.mp hb with rfl | hm
      · exact ok
      · exact (strict_words _ _ _).mp yes b hm
    simp only [List.length_cons]
    change (table F x).State at s
    cases st with
    | strict h =>
      have more := rest (strict_allowed _ h)
      cases h with
      | idle =>
        obtain ⟨n,halt,lt⟩ := ih _ k atK more
        exact ⟨n,halt,by omega⟩
      | call i u v eq =>
        have h := ((table F x).resets i s).symm.trans eq
        cases h
        obtain ⟨n,halt,lt⟩ := ih (x,false) 0 rfl more
        exact ⟨n,halt,by omega⟩
    | stop i j u v fb _ =>
      change C × Bool at s t
      change row F x i s = (.inl j,t) at fb
      unfold row at fb
      split at fb
      · cases e : F s.1 with
        | none => exact ⟨k,⟨s.1,atK,e⟩,by omega⟩
        | some y =>
          simp [e] at fb
          obtain ⟨rfl,rfl⟩ := fb
          have next : Common.run F (k+1) x = some y := by
            rw [Common.run_append,atK]
            simp [Common.run,e]
          obtain ⟨n,halt,lt⟩ := ih (y,!i) (k+1) next (rest (Or.inl rfl))
          exact ⟨n,halt,by omega⟩
      · cases fb

theorem earlier {n k : Nat} (hn : HaltAt F x n) (hk : HaltAt F x k) : n ≤ k := by
  obtain ⟨y,ny,_⟩ := hn
  obtain ⟨z,kz,hz⟩ := hk
  by_cases h : n ≤ k
  · exact h
  · rw [show n=k+((n-k-1)+1) by omega,Common.run_append,kz] at ny
    simp [Common.run,hz] at ny

theorem exact_length (r : Bool → C × Bool) {n : Nat} (halt : HaltAt F x n) :
    Bad F x r (signal false n) ∧ (signal false n).length = n+1 ∧
      ∀ w, Bad F x r w → n+1 ≤ w.length := by
  refine ⟨(obstruction_iff F x r _).mpr (signal_obstruction F x false halt),
    signal_length _ _,?_⟩
  intro w bad
  obtain ⟨k,hk,lt⟩ := obstruction_lower F x w (x,false) 0 rfl ((obstruction_iff F x r w).mp bad)
  have h := earlier F x halt hk
  omega

theorem quotient_iff_not_halts (r : Bool → C × Bool) :
    Agreement F x r ↔ ¬ Halts F x := by
  rw [agreement_iff]
  constructor
  · rintro safe ⟨n,halt⟩
    exact safe _ (exact_length F x r halt).1
  · intro no w bad
    obtain ⟨k,hk,_⟩ := obstruction_lower F x w (x,false) 0 rfl ((obstruction_iff F x r w).mp bad)
    exact no ⟨k,hk⟩

#print axioms bounded_visits
#print axioms hidden_reset
#print axioms exact_length
#print axioms quotient_iff_not_halts

/-- A mask protects the destination of a genuine stop. An immediate
    halt only needs the second name. A halt after one step only needs
    the first name, which occurs twice. After two or more steps both
    names have been used, so either protection suffices. -/
def Conditions (W : Bool → Bool) : Prop :=
  (HaltAt F x 0 → W true = true) ∧
  (HaltAt F x 1 → W false = true) ∧
  (Halts F x → W false = true ∨ W true = true)

theorem native_with_mask (W : Bool → Bool) :
    Safe (table F x) W (x,false) ↔ Conditions F x W := by
  have plain : Safe (table F x) (fun _ => false) (x,false) ↔ ¬ Halts F x :=
    (safe_quotient_iff (table F x) _ (fun _ => (x,false)) _).symm.trans
      (quotient_iff_not_halts F x _)
  constructor
  · intro ok
    refine ⟨?_,?_,?_⟩
    · rintro ⟨y,h,last⟩
      have eq : x=y := Option.some.inj h
      subst y
      cases op : W true with
      | true => rfl
      | false =>
        have stop := safe_stop (table F x) W (i := false) (t := (x,false)) ok
          (by simp [table,row,last]) op
        cases stop.1
    · rintro ⟨y,h,last⟩
      have move : F x = some y := by simpa [Common.run] using h
      cases op : W false with
      | true => rfl
      | false =>
        have next := safe_stop (table F x) W (i := false) (t := (y,true)) ok
          (by simp [table,row,move]) op
        have stop := safe_stop (table F x) W (i := true) (t := (y,true)) next.2
          (by simp [table,row,last]) op
        cases stop.1
    · intro halt
      cases a : W false with
      | true => exact Or.inl rfl
      | false =>
        cases b : W true with
        | true => exact Or.inr rfl
        | false =>
          have eq : W = (fun _ => false) := by funext i; cases i <;> assumption
          exact (plain.mp (eq ▸ ok) halt).elim
  · rintro ⟨early,first,later⟩
    cases a : W false with
    | true =>
      apply safe_of_invariant _ W (fun s => s=(x,false)) rfl _ _ rfl
      rintro _ i j t rfl fb op
      change row F x i (x,false) = (.inl j,t) at fb
      cases i with
      | true => simp [row] at fb
      | false =>
        cases e : F x with
        | none =>
          have wb := early ⟨x,rfl,e⟩
          simp [row,e] at fb
          simp [fb.1,wb] at op
        | some y =>
          simp [row,e] at fb
          simp [fb.1,a] at op
    | false =>
      cases b : W true with
      | false =>
        have eq : W = (fun _ => false) := by funext i; cases i <;> assumption
        rw [eq,plain]
        intro halt
        simpa [a,b] using later halt
      | true =>
        let inv : C × Bool → Prop := fun s =>
          s=(x,false) ∨ ∃ y, F x = some y ∧ s=(y,true)
        refine safe_of_invariant _ W inv (Or.inl rfl) ?_ _ (Or.inl rfl)
        intro s i j t hs fb op
        change row F x i s = (.inl j,t) at fb
        rcases hs with rfl | ⟨y,move,rfl⟩
        · cases i with
          | true => simp [row] at fb
          | false =>
            cases e : F x with
            | none =>
              simp [row,e] at fb
              simp [fb.1,b] at op
            | some y =>
              simp [row,e] at fb
              exact ⟨fb.1.symm,Or.inr ⟨y,e,fb.2.symm⟩⟩
        · cases i with
          | false => simp [row] at fb
          | true =>
            cases e : F y with
            | none =>
              have wa := first ⟨y, by simp [Common.run,move], e⟩
              simp [a] at wa
            | some z =>
              simp [row,e] at fb
              simp [fb.1,b] at op

def Masked (W : Bool → Bool) (r : Bool → C × Bool) : Prop :=
  ∀ h, wrappedQuotient (circuit (table F x)) entry W r
      (constStore (table F x) (x,false)) h ↔
    ∃ calls, Decorated h calls ∧
      accepts (DirectedWiring.hidden (circuit (table F x)) entry)
        (constStore (table F x) (x,false)) calls

theorem masked_iff (W : Bool → Bool) (r : Bool → C × Bool) :
    Masked F x W r ↔ Conditions F x W :=
  (safe_quotient_iff (table F x) W r _).trans (native_with_mask F x W)

theorem mask_at_halt (W : Bool → Bool) (r : Bool → C × Bool) {n : Nat} (h : HaltAt F x n) :
    Masked F x W r ↔
      if n=0 then W true=true else if n=1 then W false=true
      else W false=true ∨ W true=true := by
  have unique (k) : HaltAt F x k ↔ n=k :=
    ⟨fun g => Nat.le_antisymm (earlier F x h g) (earlier F x g h),fun eq => eq ▸ h⟩
  have term : Halts F x := ⟨n,h⟩
  rw [masked_iff, Conditions, unique, unique]
  split
  · rename_i e
    subst n
    simp [term]
    exact Or.inr
  · split
    · rename_i e
      subst n
      simp [term]
      exact Or.inl
    · rename_i e f
      simp [e,f,term]

/-- Within the entire constant-reset table class, failure requires two
    distinct public names and a call that actually takes both visits. -/
theorem necessary_cross {I : Type} (g : Table I) (W : I → Bool) (s : g.State)
    (bad : ¬ Safe g W s) :
    ∃ u i j t, i ≠ j ∧ W j = false ∧ g.row i u = (.inl j,t) ∧ g.row j t = (.inr (),g.root) := by
  apply Classical.byContradiction
  intro no
  apply bad
  refine safe_of_invariant g W (fun _ => True) trivial ?_ s trivial
  intro u i j t _ fb op
  refine ⟨?_,trivial⟩
  apply Classical.byContradiction
  intro ne
  exact no ⟨u,i,j,t,ne,op,fb,by simpa [complete,fb] using g.resets i u⟩

theorem one_entrance {I : Type} [Subsingleton I] (g : Table I) (W : I → Bool) (s : g.State) :
    Safe g W s := by
  apply Classical.byContradiction
  intro bad
  obtain ⟨_,i,j,_,ne,_⟩ := necessary_cross g W s bad
  exact ne (Subsingleton.elim i j)

theorem one_visit {I : Type} (g : Table I) (W : I → Bool) (s : g.State)
    (direct : ∀ i u, (g.row i u).1 = .inr ()) : Safe g W s := by
  apply Classical.byContradiction
  intro bad
  obtain ⟨u,i,_,_,_,_,fb,_⟩ := necessary_cross g W s bad
  simpa [fb] using direct i u

#print axioms necessary_cross
#print axioms native_with_mask
#print axioms masked_iff
#print axioms mask_at_halt
end PriorArt.BoundaryAlternator
