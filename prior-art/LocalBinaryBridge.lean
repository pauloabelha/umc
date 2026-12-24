import LocalBinary
import OperationalQuotient

/-! Literal-circuit bridge for the binary cover theorem. -/
namespace PriorArt.ShortCalls.Binary
open Network Common SelectiveOperational SelectiveResidual OperationalQuotient
variable {J I P : Type} (N : Binary J I P) [DecidableEq J]

def position : Option (J × I) → Position J I Unit
  | none => .exit ()
  | some d => .inlet d.1 d.2

def circuit : Circuit J I (Option (J × I)) Unit Bool :=
  ⟨fun j => ⟨fun i b => some (N.wire (j,i) b, N.write (j,i) b)⟩, fun _ => position⟩

def init (s : Store J) (p : P) : Config J I Unit Bool :=
  ⟨publicPos N.entry (.inl p),s⟩

theorem initial_visit (s : Store J) (p : P) :
    advance N.circuit (N.init s p) =
      some ⟨position (N.destination s p),N.first s p⟩ := rfl

theorem next_visit {s : Store J} {p d} (h : N.destination s p = some d) :
    advance N.circuit ⟨position (some d),N.first s p⟩ =
      some ⟨.exit (),N.finish s p⟩ := by
  have bound := N.bound p (s (N.src p)) d h (N.first s p d.1)
    (fun e => by rw [e]; exact update_at _ _ _)
  change some (Config.mk (position (N.wire d (N.first s p d.1))) _) = _
  simp [bound,position,finish,h]

theorem runs (s : Store J) (p : P) (n : Nat) (x : Config J I Unit Bool) :
    run (advance N.circuit) (n+1) (N.init s p) = some x →
    x = ⟨.exit (),N.finish s p⟩ ∨
      ∃ d, N.destination s p = some d ∧ x = ⟨position (some d),N.first s p⟩ := by
  rw [run,initial_visit,Option.bind_some]
  cases h : N.destination s p with
  | none =>
    cases n with
    | zero =>
      intro e
      exact Or.inl (by simpa [finish,h] using (Option.some.inj e).symm)
    | succ n => simp [run,position,advance]
  | some d =>
    cases n with
    | zero => exact fun e => Or.inr ⟨d,rfl,(Option.some.inj e).symm⟩
    | succ n =>
      rw [run,N.next_visit h,Option.bind_some]
      cases n with
      | zero => exact fun e => Or.inl (Option.some.inj e).symm
      | succ n => simp [run,advance]

theorem exit_move (s : Store J) (p : P) :
    moved N.circuit N.entry s (.inl p,.inr ()) (N.finish s p) := by
  cases hd : N.destination s p with
  | none =>
    refine ⟨1,by omega,?_⟩
    change run (advance N.circuit) 1 (N.init s p) = _
    rw [run,initial_visit,hd,Option.bind_some]
    simp [run,finish,hd,position,publicPos]
  | some d =>
    refine ⟨2,by omega,?_⟩
    change run (advance N.circuit) 2 (N.init s p) = _
    rw [run,initial_visit,hd,Option.bind_some,run,N.next_visit hd]
    rfl

theorem moves (s : Store J) (a : Letter P) (t : Store J)
    (h : moved N.circuit N.entry s a t) :
    ∃ p, a.1 = .inl p ∧
      ((a.2 = .inr () ∧ t = N.finish s p) ∨
       ∃ q, a.2 = .inl q ∧ N.destination s p = some (N.entry q) ∧ t = N.first s p) := by
  obtain ⟨n,pos,h⟩ := h
  cases n with
  | zero => omega
  | succ n =>
    rcases a with ⟨b,c⟩
    cases b with
    | inr z => simp [run,advance,publicPos] at h
    | inl p =>
      refine ⟨p,rfl,?_⟩
      rcases N.runs s p n ⟨publicPos N.entry c,t⟩ h with e | ⟨d,hd,e⟩
      · left
        cases c <;> simp [publicPos] at e ⊢
        exact e
      · right
        cases c with
        | inr z => simp [publicPos,position] at e
        | inl q =>
          obtain ⟨⟨fst,snd⟩,eq⟩ := (by simpa [publicPos,position] using e :
            ((N.entry q).1=d.1 ∧ (N.entry q).2=d.2) ∧ t=N.first s p)
          exact ⟨q,rfl,by rw [Prod.ext fst snd,hd],eq⟩

theorem strict_eq : strict N.circuit N.entry = N.calls.strict := by
  funext s a t
  apply propext
  constructor
  · rintro (i | ⟨z,e,h⟩)
    · exact Or.inl i
    · obtain ⟨p,hp,⟨hz,ht⟩|⟨q,hq,_⟩⟩ := N.moves s a t h
      · exact Or.inr ⟨p,Prod.ext hp hz,ht⟩
      · rw [hq] at e; cases e
  · rintro (i | ⟨p,rfl,rfl⟩)
    · exact Or.inl i
    · exact Or.inr ⟨(),rfl,N.exit_move s p⟩

theorem extra_eq : extra N.circuit N.entry = N.calls.extra := by
  funext q s a t
  apply propext
  constructor
  · rintro ⟨eq,h⟩
    obtain ⟨p,hp,⟨hz,_⟩|⟨r,hr,hd,ht⟩⟩ := N.moves s a t h
    · rw [hz] at eq; cases eq
    · have e := Sum.inl.inj (eq.symm.trans hr)
      subst r
      exact ⟨p,Prod.ext hp eq,hd,ht⟩
  · rintro ⟨p,rfl,h,rfl⟩
    refine ⟨rfl,1,by omega,?_⟩
    change run (advance N.circuit) 1 (N.init s p) = _
    rw [run,initial_visit,h]
    rfl

theorem quotient_iff_cover [DecidableEq P] [Nonempty J] (W : P → Bool) (r : P → Bool) :
    (∀ h, wrappedQuotient N.circuit N.entry W r zero h ↔
      Legal (strict N.circuit N.entry) zero h) ↔
    (∀ q, N.Forced q → W q = true) ∧
      (∀ a q, N.Edge a q → W a = true ∨ W q = true) := by
  have out : ∀ z : Unit, ∃ j d, N.circuit.wire j d = .exit z :=
    fun _ => ⟨Classical.choice (inferInstance : Nonempty J),none,rfl⟩
  simp only [wrapped_quotient_iff N.circuit N.entry N.unique out,
    actual_eq N.circuit N.entry N.unique,N.strict_eq,N.extra_eq]
  exact N.safe_iff_cover W

end PriorArt.ShortCalls.Binary
