import BoundaryLocal
import BoundaryUndecidable

/-!
The control and two arms refine the binary source. Every genuine stopped
block on the local network ends immediately after one simulated row, or
completes a reset. The proof quantifies over all public choices, including
stutters and masks, and all stores encoded by finite contiguous stacks.
-/
namespace PriorArt.BoundaryLocal
open Network Common SelectiveOperational SelectiveResidual OperationalQuotient
open IOLanguage BoundaryInsulation

variable {n : Nat} (M : Cocke.Machine n) (root : Deck n)

abbrev Node (n : Nat) := Deck n × Bool
abbrev implicitTable := BoundaryAlternator.table (step M) root
abbrev target := BoundaryAlternator.row (step M) root

theorem row_run {s : Node n} {i : Bool} {j : ResetTable.Loc Bool} {u : Node n}
    (h : target M root i s = (j,u)) :
    ∃ k, Path (plant M root) (gate i) (store root s) (loc j) (store root u) k := by
  have a := row_path M root s i
  change BoundaryAlternator.row (step M) root i s = (j,u) at h
  dsimp only at a
  rw [h] at a
  exact a

theorem completion (s : Node n) (i : Bool) :
    ∃ k, 0 < k ∧ run (advance (plant M root)) k ⟨gate i,store root s⟩ =
      some ⟨.exit (),store root (root,false)⟩ := by
  have e := BoundaryAlternator.complete_reset (step M) root i s
  cases hp : target M root i s with
  | mk p u =>
    obtain ⟨k,a⟩ := row_run M root hp
    cases p with
    | inr v =>
      change ResetTable.complete (target M root) i s = _ at e
      simp [ResetTable.complete,hp] at e
      subst u
      exact ⟨k,a.run_to⟩
    | inl j =>
      change ResetTable.complete (target M root) i s = _ at e
      simp only [ResetTable.complete,hp] at e
      obtain ⟨l,b⟩ := row_run M root e
      exact ⟨k+l,Nat.add_pos_left a.run_to.1 _,
        transaction_compose _ _ _ _ _ _ a.run_to.2 b.run_to.2⟩

/-- Exact restoration of all retained bits, including physical padding. -/
theorem hidden_reset (s : Node n) (i : Bool) :
    (DirectedWiring.hidden (plant M root) entrance).cross i (store root s) =
      some ((),store root (root,false)) := by
  obtain ⟨k,_,h⟩ := completion M root s i
  exact (DirectedWiring.hidden_iff _ _ _ _ _ _).mpr ⟨k,h⟩

theorem exit_move (s : Node n) (i : Bool) (t : Store n) :
    moved (plant M root) entrance (store root s) (.inl i,.inr ()) t ↔
      t = store root (root,false) := by
  obtain ⟨k,p,h⟩ := completion M root s i
  constructor
  · rintro ⟨l,_,g⟩
    exact (DirectedWiring.completion_unique (plant M root) entrance i (store root s)
      (a := ()) (b := ()) (x := t) (y := store root (root,false)) ⟨l,g⟩ ⟨k,h⟩).2
  · rintro rfl
    exact ⟨k,p,h⟩

theorem Path.gate_prefix {c : Plant n} {p q s t k} (path : Path c p s q t k)
    {i : Nat} {j : Bool} {u : Store n} (pos : 0 < i)
    (exec : run (advance c) i ⟨p,s⟩ = some ⟨gate j,u⟩) :
    (q = gate j ∧ t = u) ∨
      ∃ m, 0 < m ∧ run (advance c) m ⟨q,t⟩ = some ⟨gate j,u⟩ := by
  rcases Nat.lt_trichotomy i k with a|a|a
  · obtain ⟨w,res,priv⟩ := path.interior i pos a
    rw [exec] at res
    cases Option.some.inj res
    exact False.elim priv
  · subst i
    rw [path.run_to.2] at exec
    cases Option.some.inj exec
    exact Or.inl ⟨rfl,rfl⟩
  · rw [show i = k + (i-k) by omega, run_append,path.run_to.2] at exec
    exact Or.inr ⟨i-k,by omega,exec⟩

theorem exit_stuck {c : Plant n} {s u : Store n} {i : Nat} {j : Bool} (pos : 0 < i)
    (exec : run (advance c) i ⟨.exit (),s⟩ = some ⟨gate j,u⟩) : False := by
  cases i with
  | zero => omega
  | succ i => simp [run,advance] at exec

theorem gate_move (s : Node n) (i j : Bool) (t : Store n) :
    moved (plant M root) entrance (store root s) (.inl i,.inl j) t ↔
      ∃ u, target M root i s = (.inl j,u) ∧ t = store root u := by
  constructor
  · rintro ⟨m,hm,h⟩
    have e := BoundaryAlternator.complete_reset (step M) root i s
    cases hp : target M root i s with
    | mk p u =>
      obtain ⟨k,a⟩ := row_run M root hp
      change run (advance (plant M root)) m ⟨gate i,store root s⟩ = some ⟨gate j,t⟩ at h
      rcases a.gate_prefix hm h with ⟨eq,rfl⟩|⟨l,pos,exe⟩
      · exact ⟨u,congrArg (fun w => (w,u))
          (public_pos_injective entrance (fun _ _ e => by simpa [entrance] using e) eq),rfl⟩
      · cases p with
        | inr => exact (exit_stuck pos exe).elim
        | inl r =>
          change ResetTable.complete (target M root) i s = _ at e
          simp only [ResetTable.complete,hp] at e
          obtain ⟨v,b⟩ := row_run M root e
          rcases b.gate_prefix pos exe with ⟨eq,_⟩|⟨m',pos',exec'⟩
          · cases eq
          · exact (exit_stuck pos' exec').elim
  · rintro ⟨u,h,rfl⟩
    obtain ⟨k,a⟩ := row_run M root h
    exact ⟨k,a.run_to⟩

theorem begins {c : Plant n} {s t : Store n} {a : ResetTable.Letter Bool}
    (h : moved c entrance s a t) : ∃ i, a.1 = .inl i := by
  cases e : a.1 with
  | inl i => exact ⟨i,rfl⟩
  | inr =>
    obtain ⟨k,pos,hk⟩ := h
    cases k with
    | zero => omega
    | succ k => simp [e,run,publicPos,advance] at hk

theorem strict_corr (s : (implicitTable M root).State) (a : ResetTable.Letter Bool) (t : Store n) :
    strict (plant M root) entrance (store root s) a t ↔
      ∃ u : (implicitTable M root).State, ResetTable.Strict (implicitTable M root) s a u ∧ t=store root u := by
  constructor
  · rintro (⟨ha,ht⟩|⟨_,he,h⟩)
    · rcases a with ⟨x,y⟩
      change x=y at ha
      subst y
      exact ⟨s,.idle x s,ht.symm⟩
    · obtain ⟨i,hi⟩ := begins h
      have letter : a=(.inl i,.inr ()) := Prod.ext hi he
      subst a
      exact ⟨(root,false),.call i s (root,false) (BoundaryAlternator.complete_reset _ _ _ _),
        (exit_move M root _ _ _).mp h⟩
  · rintro ⟨u,h,rfl⟩
    cases h with
    | idle => exact Or.inl ⟨rfl,rfl⟩
    | call i s t eq =>
      have h := (BoundaryAlternator.complete_reset (step M) root i s).symm.trans eq
      cases h
      exact Or.inr ⟨(),rfl,(exit_move M root _ _ _).mpr rfl⟩

theorem ordinary_corr (W : Bool → Bool) (s : (implicitTable M root).State) (a : ResetTable.Letter Bool) (t : Store n) :
    WithExtra (strict (plant M root) entrance) (extra (plant M root) entrance) W
      (store root s) a t ↔
      ∃ u : (implicitTable M root).State, ResetTable.Ordinary (implicitTable M root) W s a u ∧ t=store root u := by
  constructor
  · rintro (h|⟨j,hj,he,h⟩)
    · obtain ⟨u,h',ht⟩ := (strict_corr M root _ _ _).mp h
      exact ⟨u,.strict h',ht⟩
    · obtain ⟨i,hi⟩ := begins h
      have letter : a=(.inl i,.inl j) := Prod.ext hi he
      subst a
      obtain ⟨u,eq,ht⟩ := (gate_move M root s i j t).mp h
      exact ⟨u,.stop i j s u eq hj,ht⟩
  · rintro ⟨u,h,rfl⟩
    cases h with
    | strict h => exact Or.inl ((strict_corr M root _ _ _).mpr ⟨u,h,rfl⟩)
    | stop i j s t fb op =>
      exact Or.inr ⟨j,op,rfl,(gate_move M root _ i j _).mpr ⟨_,fb,rfl⟩⟩

theorem legal_corr (S : Store n → ResetTable.Letter Bool → Store n → Prop)
    (T : Node n → ResetTable.Letter Bool → Node n → Prop)
    (corr : ∀ s a t, S (store root s) a t ↔ ∃ u, T s a u ∧ t=store root u)
    (s : Node n) (w : List (ResetTable.Letter Bool)) :
    Legal S (store root s) w ↔ Legal T s w := by
  induction w generalizing s with
  | nil => exact Iff.rfl
  | cons a w ih =>
    constructor
    · rintro ⟨t,h,rest⟩
      obtain ⟨u,hs,rfl⟩ := (corr _ _ _).mp h
      exact ⟨u,hs,(ih _).mp rest⟩
    · rintro ⟨u,h,rest⟩
      exact ⟨store root u,(corr _ _ _).mpr ⟨u,h,rfl⟩,(ih _).mpr rest⟩

theorem injective : Function.Injective entrance := by
  intro i j h; simpa [entrance] using h

theorem outlet (o : Unit) : ∃ i p, (plant M root).wire i p = .exit o :=
  ⟨.hub,.exit,rfl⟩

theorem public_words (W : Bool → Bool) (r : Bool → Memory n)
    (s : Node n) (w : List (ResetTable.Letter Bool)) :
    wrappedQuotient (plant M root) entrance W r (store root s) w ↔
      Legal (ResetTable.Ordinary (implicitTable M root) W) s w := by
  rw [wrapped_quotient_iff _ _ injective (outlet M root),actual_eq _ _ injective]
  exact legal_corr root _ _ (ordinary_corr M root W) s w

theorem strict_words (s : Node n) (w : List (ResetTable.Letter Bool)) :
    (∃ calls, Decorated w calls ∧
      accepts (DirectedWiring.hidden (plant M root) entrance) (store root s) calls) ↔
      Legal (ResetTable.Strict (implicitTable M root)) s w := by
  rw [← strict_legal_iff]
  exact legal_corr root _ _ (strict_corr M root) s w

def Agreement (W : Bool → Bool) (r : Bool → Memory n) : Prop :=
  ∀ w, wrappedQuotient (plant M root) entrance W r (store root (root,false)) w ↔
    ∃ calls, Decorated w calls ∧
      accepts (DirectedWiring.hidden (plant M root) entrance) (store root (root,false)) calls

theorem agreement_iff (W : Bool → Bool) (r : Bool → Memory n) :
    Agreement M root W r ↔ ResetTable.Safe (implicitTable M root) W (root,false) := by
  unfold Agreement ResetTable.Safe
  apply forall_congr'
  intro w
  rw [public_words,strict_words]

/-! The concrete stacks need no trailing-zero normalization. -/

def value : List Bool → Nat
  | [] => 0
  | b::bs => 2*value bs + b.toNat

def Deck.decode (u : Deck n) : Cocke.Config n :=
  ⟨u.q,u.read,value u.left,value u.right⟩

theorem tail_value (xs : List Bool) : value xs.tail = value xs / 2 := by
  cases xs with
  | nil => rfl
  | cons b bs => cases b <;> simp [value] <;> omega

theorem head_value (xs : List Bool) : xs.head?.getD false = (value xs % 2 == 1) := by
  cases xs with
  | nil => rfl
  | cons b bs => cases b <;> simp [value] <;> omega

theorem decode_move (u : Deck n) (a : Cocke.Action n) :
    (u.move a).decode = Cocke.move u.decode a := by
  cases h : a.left <;> simp [Deck.move,Deck.decode,Cocke.move,h,value,head_value,tail_value]

theorem decode_step (u : Deck n) :
    (step M u).map Deck.decode = BoundaryAlternator.machineStep M u.decode := by
  unfold step BoundaryAlternator.machineStep
  change _ = (M u.q u.read).map _
  cases M u.q u.read <;> simp [decode_move]

theorem decode_run (k : Nat) (u : Deck n) :
    (run (step M) k u).map Deck.decode = run (BoundaryAlternator.machineStep M) k u.decode := by
  induction k generalizing u with
  | zero => rfl
  | succ k ih =>
    rw [run,run,← decode_step]
    cases h : step M u with
    | none => rfl
    | some y => exact ih y

theorem haltAt_iff (k : Nat) :
    BoundaryAlternator.HaltAt (step M) root k ↔
    BoundaryAlternator.HaltAt (BoundaryAlternator.machineStep M) root.decode k := by
  unfold BoundaryAlternator.HaltAt
  rw [← decode_run]
  cases run (step M) k root with
  | none => simp
  | some u => simp [←decode_step]

theorem mask_correct (W : Bool → Bool) (r : Bool → Memory n) :
    Agreement M root W r ↔
      BoundaryAlternator.Conditions (BoundaryAlternator.machineStep M) root.decode W := by
  rw [agreement_iff]
  exact (BoundaryAlternator.native_with_mask (step M) root W).trans (by
    simp only [BoundaryAlternator.Conditions,BoundaryAlternator.Halts,haltAt_iff M root])

theorem quotient_iff_not_halts (r : Bool → Memory n) :
    Agreement M root (fun _ => false) r ↔
      ¬ BoundaryAlternator.Halts (BoundaryAlternator.machineStep M) root.decode := by
  rw [agreement_iff]
  exact (ResetTable.safe_quotient_iff (implicitTable M root) _ (fun _ => (root,false)) _).symm.trans
    ((BoundaryAlternator.quotient_iff_not_halts (step M) root _).trans (by
      simp only [BoundaryAlternator.Halts,haltAt_iff M root]))

def Bad (r : Bool → Memory n) (w : List (ResetTable.Letter Bool)) : Prop :=
  wrappedQuotient (plant M root) entrance (fun _ => false) r (store root (root,false)) w ∧
    ¬ ∃ calls, Decorated w calls ∧
      accepts (DirectedWiring.hidden (plant M root) entrance) (store root (root,false)) calls

theorem bad_iff (r : Bool → Memory n) (w : List (ResetTable.Letter Bool)) :
    Bad M root r w ↔ BoundaryAlternator.Bad (step M) root (fun _ => (root,false)) w := by
  rw [BoundaryAlternator.obstruction_iff]
  unfold Bad
  rw [public_words,strict_words]
  rfl

theorem exact_length (r : Bool → Memory n) {k : Nat}
    (h : BoundaryAlternator.HaltAt (BoundaryAlternator.machineStep M) root.decode k) :
    Bad M root r (BoundaryAlternator.signal false k) ∧
    (BoundaryAlternator.signal false k).length=k+1 ∧
    ∀ w, Bad M root r w → k+1 ≤ w.length := by
  simp only [bad_iff]
  exact BoundaryAlternator.exact_length (step M) root _ ((haltAt_iff M root k).mpr h)

/-- The finite support of the initial live and protected tracks. -/
def digits (m : Nat) : List Bool :=
  if m=0 then [] else (m%2 == 1)::digits (m/2)
termination_by m
decreasing_by omega

theorem value_digits (m : Nat) : value (digits m)=m := by
  rw [digits]
  split
  · next h => subst m; rfl
  · rw [value,value_digits (m/2)]
    rcases Nat.mod_two_eq_zero_or_one m with h|h <;> simp [h] <;> omega
termination_by m
decreasing_by omega

def encode (u : Cocke.Config n) : Deck n :=
  ⟨u.state,u.read,digits u.left,digits u.right⟩

theorem decode_encode (u : Cocke.Config n) : (encode u).decode=u := by
  simp [encode,Deck.decode,value_digits]

theorem source_iff (u : Cocke.Config n) (r : Bool → Memory n) :
    Agreement M (encode u) (fun _ => false) r ↔
      ¬ BoundaryAlternator.Halts (BoundaryAlternator.machineStep M) u := by
  rw [quotient_iff_not_halts,decode_encode]

/-- The diagonal family uses a fixed empty wrapper store. -/
def LocalSafe (p : BoundaryUndecidable.Program) (v : Nat) : Prop :=
  Agreement p.machine (encode (BoundaryUndecidable.launch p v)) (fun _ => false)
    (fun _ => .tile none none)

theorem no_recognizer (code : BoundaryUndecidable.Program → Nat) :
    ¬ ∃ D, BoundaryUndecidable.Recognizes code LocalSafe D :=
  BoundaryUndecidable.no_recognizer code LocalSafe (fun _ _ => source_iff _ _ _)

theorem no_decider (code : BoundaryUndecidable.Program → Nat) :
    ¬ ∃ D, BoundaryUndecidable.Decides code LocalSafe D :=
  BoundaryUndecidable.no_decider code LocalSafe (fun _ _ => source_iff _ _ _)

#print axioms hidden_reset
#print axioms mask_correct
#print axioms exact_length
#print axioms source_iff
#print axioms no_recognizer
#print axioms no_decider

end PriorArt.BoundaryLocal
