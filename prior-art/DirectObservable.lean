import UMCObservable

set_option maxRecDepth 10000
set_option maxHeartbeats 2000000
namespace PriorArt.DirectObservable
open Common FixedNeighbor FixedNeighbor.SignedReplay Direct
open Cocke.Ordinary (Config)

/-- Cut all return wires, identifying the caller and lane on each cut end. -/
def cutReturn (x : Int) (i : Fin m) (b : Bool) : Site m :=
  .terminal (some (x, 2*i.val + b.toNat))

def reconnect (next : Return m) : Site m → Site m
  | .terminal (some (x,k)) =>
    if h : k/2 < m then next x ⟨k/2,h⟩ (k%2 == 1) else .terminal none
  | p => p

@[simp] theorem reconnect_cut (next : Return m) (x : Int) (i : Fin m) (b : Bool) :
    reconnect next (cutReturn x i b) = next x i b := by
  have eq : (2*i.val+b.toNat)/2 = i.val := by cases b <;> simp <;> omega
  simp [reconnect,cutReturn,eq,i.isLt]; cases b <;> rfl

def Local (x : Int) : Site m → Prop
  | .inlet (y,_) _ => y = x
  | .terminal _ => False

-- Public views of the private native wire helpers, checked by definitional equality.
def probeView (x : Int) (j : Nat) (b : Bool) : Site m :=
  if h : j < m then .inlet (x, some ⟨j,h⟩) (askPort b) else .terminal none

def linksView (next : Return m) : Cell m → Nat → Site m
  | (x,some _), 3332 => .inlet (x,none) 0
  | (x,some i), 3333 => probeView x (i.val+1) false
  | (x,some i), 3334 => probeView x (i.val+1) true
  | (x,some i), 3335 => next x i false
  | (x,some i), 3336 => next x i true
  | _,_ => .terminal none

theorem wireView (next : Return m) (x : Int) (i : Fin m) (p b : Nat) :
    circuit next (x,some i) p b =
      if destination flagGraph p b < 3332 then .inlet (x,some i) (destination flagGraph p b)
      else linksView next (x,some i) (destination flagGraph p b) := rfl

theorem dataView (next : Return m) (x : Int) (p b : Nat) :
    circuit next (x,none) p b =
      match p,b with
      | 0,0 => probeView x 0 false
      | 0,1 => probeView x 0 true
      | _,_ => .terminal none := by
  cases p <;> cases b <;> try rfl
  rename_i b
  cases b <;> rfl

private theorem probe_local (x : Int) (j : Nat) (b : Bool) :
    Local x (probeView (m:=m) x j b) ∨ ∃ z, probeView (m:=m) x j b = .terminal z := by
  unfold probeView
  split <;> simp [Local]

theorem cut_local (x : Int) (tag : Option (Fin m)) (p b : Nat) :
    Local x (circuit cutReturn (x,tag) p b) ∨
    ∃ z, circuit cutReturn (x,tag) p b = .terminal z := by
  cases tag with
  | none =>
    rw [dataView]
    split
    · exact probe_local x 0 false
    · exact probe_local x 0 true
    · simp [Local]
  | some i =>
    rw [wireView]
    split
    · exact Or.inl rfl
    · simp only [linksView]
      split <;> simp_all [Local,cutReturn] <;> first | exact probe_local _ _ _ | exact Or.inl rfl | exact Or.inr ⟨_,rfl⟩

private theorem probe_reconnect (next : Return m) (x : Int) (j : Nat) (b : Bool) :
    reconnect next (probeView x j b) = probeView x j b := by
  unfold probeView
  split <;> rfl

theorem reconnect_wire (next : Return m) (c : Cell m) (p b : Nat) :
    reconnect next (circuit cutReturn c p b) = circuit next c p b := by
  rcases c with ⟨x,tag⟩
  cases tag with
  | none =>
    rw [dataView,dataView]
    split <;> first | exact probe_reconnect _ _ _ _ | rfl
  | some i =>
    rw [wireView,wireView]
    split
    · rfl
    · simp only [linksView]
      split <;> first | exact probe_reconnect _ _ _ _ | exact reconnect_cut _ _ _ _ | rfl


/-- Every proper position of this primitive path belongs to the original tape
square (which contains many native banks). The endpoint is unrestricted. -/
inductive SquarePath (wire : Wire (Cell m) (Option (Int × Nat))) (x : Int) :
    Nat → Site m → Store (Cell m) → Site m → Store (Cell m) → Prop
  | nil (p s) : SquarePath wire x 0 p s p s
  | more {k p s q t f u} (loc : Local x p)
      (move : FixedNeighbor.step wire p s = some (q,t))
      (tail : SquarePath wire x k q t f u) : SquarePath wire x (k+1) p s f u

theorem SquarePath.append {wire : Wire (Cell m) (Option (Int × Nat))} {x k l p q f s t u}
    (a : SquarePath wire x k p s q t) (b : SquarePath wire x l q t f u) :
    SquarePath wire x (k+l) p s f u := by
  induction a with
  | nil => simpa using b
  | more loc move _ ih => simpa [Nat.succ_add] using SquarePath.more loc move (ih b)

theorem local_reconnect (next : Return m) {x : Int} {p : Site m} (h : Local x p) :
    reconnect next p = p := by cases p <;> first | rfl | exact False.elim h

/-- Every proper step in a cut graph stays in the square. Reconnecting the
terminal to a continuation produces exactly the same primitive path. -/
theorem restore_path (next : Return m) {x : Int} {k p q s t}
    (h : Steps (circuit (m:=m) cutReturn) k p s q t) (loc : Local x p) :
    SquarePath (circuit next) x k p s (reconnect next q) t := by
  induction h with
  | nil => rw [local_reconnect next loc]; exact .nil _ _
  | @more k p s mid smid q t move path ih =>
    cases p with
    | terminal z => simp [FixedNeighbor.step] at move
    | inlet c port =>
      rcases c with ⟨y,tag⟩
      change y = x at loc
      subst y
      simp only [FixedNeighbor.step,Option.some.injEq,Prod.mk.injEq] at move
      obtain ⟨rfl,rfl⟩ := move
      have hop : FixedNeighbor.step (circuit next) (.inlet (x,tag) port) s =
          some (reconnect next (circuit cutReturn (x,tag) (port/2) (outlet port (s (x,tag)))),
            replace s (x,tag) (changed port (s (x,tag)))) := by
        simp only [FixedNeighbor.step,reconnect_wire]
      cases path with
      | nil => exact .more rfl hop (.nil _ _)
      | more step' rest =>
        rcases cut_local x tag (port/2) (outlet port (s (x,tag))) with inside | ⟨z,bad⟩
        · have tail := ih inside
          rw [local_reconnect next inside] at hop
          exact .more rfl hop tail
        · rw [bad] at step'
          simp [FixedNeighbor.step] at step'

theorem call_square (next : Return m) (x : Int) (i : Fin m) (t : Int → Bool) :
    SquarePath (circuit next) x (25+10*i.val) (entry x i) (memory t)
      (next x i (t x)) (memory (flip t x)) := by
  have h := restore_path next (call_exact cutReturn x i t) (x:=x) rfl
  simpa only [reconnect_cut] using h

theorem instruction_square {n : Nat} (M : Cocke.Machine n) (x : Int) (q : Fin n) (t : Int → Bool) :
    SquarePath (board M) x (visits M q (t x)) (entry x (slot q false)) (memory t)
      (Direct.destination x q (M q (t x))) (memory (update t x (desired (t x) (M q (t x))))) := by
  have first := call_square (route M) x (slot q false) t
  rw [first_route] at first
  unfold visits
  split
  · rename_i same
    rw [if_pos same] at first
    rw [same, show 25 + 20*q.val = 25 + 10*(slot q false).val by
      simp only [slot, Bool.toNat_false]; omega]
    exact first
  · rename_i diff
    rw [if_neg diff] at first
    have keep : desired (t x) (M q (t x)) = t x := by
      generalize desired (t x) (M q (t x)) = b at diff ⊢
      cases b <;> cases e : t x <;> simp_all only [Bool.not_false, Bool.not_true,
        Bool.false_eq_true, Bool.true_eq_false, not_true_eq_false, not_false_eq_true]
    have last := call_square (route M) x (slot q true) (flip t x)
    have restore : flip (flip t x) x = update t x (t x) := by
      funext y
      by_cases e : y = x <;> simp [e,Direct.flip,update]
    rw [show flip t x x = !(t x) from if_pos rfl, second_route, restore] at last
    rw [keep, show 60 + 40*q.val =
      25 + 10*(slot q false).val + (25 + 10*(slot q true).val) by
        simp only [slot, Bool.toNat_false, Bool.toNat_true]; omega]
    exact first.append last


abbrev Target (n : Nat) := UMCObservable.TraceState (Cell (2*n)) (Option (Int × Nat))

def squareCrossed (old next : Site m) : Bool :=
  match old,next with
  | .inlet a _, .inlet b _ => decide (a.1 ≠ b.1)
  | _, .terminal _ => true
  | .terminal _, .inlet _ _ => false

def squareStep (wire : Wire (Cell m) (Option (Int × Nat))) :
    Step (UMCObservable.TraceState (Cell m) (Option (Int × Nat))) :=
  fun c => (FixedNeighbor.step wire c.pos c.store).map
    fun (q,t) => ⟨q,t,squareCrossed c.pos q⟩

theorem square_erase (wire : Wire (Cell m) (Option (Int × Nat))) (k : Nat)
    (b : UMCObservable.TraceState (Cell m) (Option (Int × Nat))) :
    (run (squareStep wire) k b).map UMCObservable.erase =
      run (UMCObservable.rawStep wire) k (UMCObservable.erase b) := by
  induction k generalizing b with
  | zero => rfl
  | succ k ih =>
    cases e : FixedNeighbor.step wire b.pos b.store with
    | none => simp [run,squareStep,UMCObservable.rawStep,UMCObservable.erase,e]
    | some pair =>
      rcases pair with ⟨q,t⟩
      simp only [run,squareStep,e,Option.map_some,Option.bind_some,
        UMCObservable.rawStep,UMCObservable.erase]
      exact ih ⟨q,t,squareCrossed b.pos q⟩

private theorem cross_inside {p q : Site m} {x : Int} (a : Local x p) (b : Local x q) :
    squareCrossed p q = false := by
  cases p with
  | terminal z => exact False.elim a
  | inlet p i =>
    cases q with
    | terminal z => exact False.elim b
    | inlet q j =>
      rcases p with ⟨px,pt⟩
      rcases q with ⟨qx,qt⟩
      change px = x at a
      change qx = x at b
      simp [squareCrossed,a,b]

private theorem cross_outside {p q : Site m} {x : Int} (a : Local x p) (b : ¬ Local x q) :
    squareCrossed p q = true := by
  cases p with
  | terminal z => exact False.elim a
  | inlet p i =>
    cases q with
    | terminal z => rfl
    | inlet q j =>
      rcases p with ⟨px,pt⟩
      rcases q with ⟨qx,qt⟩
      change px = x at a
      change qx ≠ x at b
      simp [squareCrossed,a,Ne.symm b]

theorem square_prefix {wire : Wire (Cell m) (Option (Int × Nat))} {x k p q s t}
    (h : SquarePath wire x k p s q t) {i : Nat} (hi : i < k) (b : Bool) :
    ∃ pp ss, Local x pp ∧ run (squareStep wire) i ⟨p,s,b⟩ =
      some ⟨pp,ss,if i = 0 then b else false⟩ := by
  induction h generalizing i b with
  | nil => omega
  | @more k p s q t f u loc move tail ih =>
    cases i with
    | zero => exact ⟨p,s,loc,rfl⟩
    | succ i =>
      have hlt : i < k := by omega
      cases tail with
      | nil => omega
      | more nextLoc nextMove rest =>
        obtain ⟨pp,ss,l,sub⟩ := ih hlt false
        refine ⟨pp,ss,l,?_⟩
        simp only [run,squareStep,move,Option.map_some,Option.bind_some,
          cross_inside loc nextLoc]
        simpa using sub

theorem square_finish {wire : Wire (Cell m) (Option (Int × Nat))} {x k p q s t}
    (h : SquarePath wire x k p s q t) (positive : 0 < k)
    (leaves : ¬ Local x q) (b : Bool) :
    run (squareStep wire) k ⟨p,s,b⟩ = some ⟨q,t,true⟩ := by
  induction h generalizing b with
  | nil => omega
  | @more k p s q t f u loc move tail ih =>
    cases tail with
    | nil => simp [run,squareStep,move,cross_outside loc leaves]
    | more nextLoc nextMove rest =>
      simp only [run,squareStep,move,Option.map_some,Option.bind_some,
        cross_inside loc nextLoc]
      exact ih (by omega) leaves false

theorem square_first_exit {wire : Wire (Cell m) (Option (Int × Nat))} {x k p q s t}
    (h : SquarePath wire x k p s q t) (positive : 0 < k)
    (leaves : ¬ Local x q) (b : Bool) :
    FirstExit (squareStep wire) UMCObservable.Ready ⟨p,s,b⟩ ⟨q,t,true⟩ k := by
  refine ⟨positive,square_finish h positive leaves b,Or.inl rfl,?_⟩
  intro i pos hi
  obtain ⟨pp,ss,loc,trace⟩ := square_prefix h hi b
  have ne : i ≠ 0 := by omega
  simp only [ne,if_false] at trace
  refine ⟨⟨pp,ss,false⟩,trace,?_⟩
  cases pp with
  | terminal z => exact False.elim loc
  | inlet p i => simp [UMCObservable.Ready]

inductive Source (n : Nat) where
  | active (c : Config n)
  | done (c : Config n)

def sourceStep (M : Cocke.Machine n) : Step (Source n)
  | .done _ => none
  | .active c => some <| match M c.state (c.tape c.head) with
    | none => .done c
    | some a => .active (Cocke.Ordinary.step c a)

def encode : Source n → Target n
  | .active c => ⟨inlet c,memory c.tape,true⟩
  | .done c => ⟨sink c,memory c.tape,true⟩

abbrev Output := Option (Int × Nat) × (Int → Bool)

def observe : Source n → Option Output
  | .active _ => none
  | .done c => some (some (c.head,c.state.val),c.tape)

def readout : Target n → Option Output
  | ⟨.terminal z,s,_⟩ => some (z,inspect s)
  | _ => none

def refinement (M : Cocke.Machine n) : Observable.Refinement (Source n) (Target n) Output where
  source := sourceStep M
  target := squareStep (board M)
  related := fun a b => b = encode a
  ready := UMCObservable.Ready
  bound := bound n
  simulate := {
    initialReady := by
      intro a b rel
      subst b
      cases a <;> exact Or.inl rfl
    localStep := by
      intro a a' b src rel
      subst b
      cases a with
      | done c => cases src
      | active c =>
        have walk := instruction_square M c.head c.state c.tape
        have cost := Direct.cost M c.state (c.tape c.head)
        cases kind : M c.state (c.tape c.head) with
        | none =>
          simp [sourceStep,kind] at src
          subst a'
          rw [kind,desired,show update c.tape c.head (c.tape c.head) = c.tape by
            funext y; by_cases h : y = c.head <;> simp [update,h]] at walk
          exact ⟨_,_,cost.2,square_first_exit walk cost.1 (by simp [Local,Direct.destination]) true,rfl⟩
        | some act =>
          simp [sourceStep,kind] at src
          subst a'
          rw [kind,desired] at walk
          have leaves : ¬ Local c.head (Direct.destination c.head c.state (some act)) := by
            simp [Direct.destination,entry,Local]
            cases act.left <;> simp <;> omega
          exact ⟨_,_,cost.2,square_first_exit walk cost.1 leaves true,rfl⟩
  }
  stops := by
    intro a b rel stopped
    subst b
    cases a with
    | active c => simp [sourceStep] at stopped
    | done c => rfl
  observe := observe
  readout := readout
  readoutReady := by
    intro b o obs
    rcases b with ⟨p,s,k⟩
    cases p with
    | inlet c i => cases obs
    | terminal z => exact Or.inr ⟨z,rfl⟩
  agrees := by
    intro a b rel
    subst b
    cases a with
    | active c => rfl
    | done c => simp [readout,encode,observe,sink,inspect_memory]

theorem exact_observation (M : Cocke.Machine n) (a : Source n) (o : Output) :
    (∃ k a', run (sourceStep M) k a = some a' ∧ observe a' = some o) ↔
    (∃ k b', run (squareStep (board M)) k (encode a) = some b' ∧ readout b' = some o) :=
  Observable.observation_iff (refinement M) a (encode a) o rfl

#print axioms reconnect_wire
#print axioms restore_path
#print axioms instruction_square
#print axioms square_first_exit
#print axioms refinement
#print axioms exact_observation


/-- Exact native run reflection: observer annotations cannot invent a halt. -/
theorem native_observation (M : Cocke.Machine n) (c f : Config n) :
    (∃ k b', run (squareStep (board M)) k (encode (.active c)) = some b' ∧
      readout b' = some (some (f.head,f.state.val),f.tape)) ↔ Direct.observed M c f := by
  constructor
  · rintro ⟨k,b,path,obs⟩
    rcases b with ⟨p,s,bb⟩
    cases p with
    | inlet a i => cases obs
    | terminal z =>
      simp only [readout,Option.some.injEq,Prod.mk.injEq] at obs
      obtain ⟨rfl,readEq⟩ := obs
      have raw := square_erase (board M) k (encode (.active c))
      rw [path] at raw
      exact ⟨k,s,(UMCObservable.raw_run_iff _).mp raw.symm,readEq⟩
  · rintro ⟨k,s,path,obs⟩
    have raw := (UMCObservable.raw_run_iff _).mpr path
    have eq := square_erase (board M) k (encode (.active c))
    change run (UMCObservable.rawStep (board M)) k (UMCObservable.erase (encode (.active c))) =
      some (sink f,s) at raw
    rw [raw] at eq
    cases e : run (squareStep (board M)) k (encode (.active c)) with
    | none => simp [e] at eq
    | some b =>
      rw [e] at eq
      rcases b with ⟨p,t,bb⟩
      simp only [Option.map_some,Option.some.injEq,UMCObservable.erase,Prod.mk.injEq] at eq
      obtain ⟨rfl,rfl⟩ := eq
      exact ⟨k,⟨sink f,t,bb⟩,e,by simp [readout,sink,obs]⟩

/-- The common refinement recovers the original universal compiler theorem,
not merely a statement about a fresh abstract program. -/
theorem original_universality (M : Cocke.Machine n) (c f : Config n) :
    (∃ k a', run (sourceStep M) k (.active c) = some a' ∧
      observe a' = some (some (f.head,f.state.val),f.tape)) ↔
    ∃ j, Cocke.Ordinary.Run M j c f ∧ M f.state (f.tape f.head) = none :=
  (exact_observation M _ _).trans ((native_observation M c f).trans (Direct.universal M c f).symm)

/-- Exact native equal-task replay remains observable in the first-exit
refinement, including the original primitive visit count. -/
theorem unary_observation :
    ∃ b', run (squareStep (board UMCObservable.DirectCompiler.eraseUnary)) 405
        (encode (.active ⟨0,1,UMCObservable.DirectCompiler.unaryInput⟩)) = some b' ∧
      readout b' = some (some (1,2),UMCObservable.DirectCompiler.blank) := by
  have eq := square_erase (board UMCObservable.DirectCompiler.eraseUnary) 405
    (encode (.active ⟨0,1,UMCObservable.DirectCompiler.unaryInput⟩))
  have raw := UMCObservable.DirectCompiler.unary_run
  change run (UMCObservable.rawStep (board UMCObservable.DirectCompiler.eraseUnary)) 405
    (UMCObservable.erase (encode (.active ⟨0,1,UMCObservable.DirectCompiler.unaryInput⟩))) =
    some (.terminal (some (1,2)), memory UMCObservable.DirectCompiler.blank) at raw
  rw [raw] at eq
  cases e : run (squareStep (board UMCObservable.DirectCompiler.eraseUnary)) 405
      (encode (.active ⟨0,1,UMCObservable.DirectCompiler.unaryInput⟩)) with
  | none => simp [e] at eq
  | some b =>
    rw [e] at eq
    rcases b with ⟨p,t,bb⟩
    simp only [Option.map_some,Option.some.injEq,UMCObservable.erase,Prod.mk.injEq] at eq
    obtain ⟨rfl,rfl⟩ := eq
    exact ⟨_,rfl,by simp [readout,inspect_memory]⟩

#print axioms square_erase
#print axioms native_observation
#print axioms original_universality
#print axioms unary_observation

end PriorArt.DirectObservable
