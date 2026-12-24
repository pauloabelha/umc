import LocalSource
import OperationalQuotient

/-! Typed wiring for relay simulations. The only public input that can be
reached strictly inside a call is the goal inlet. "Route" counts its visit.
A route describes every possible publicly visible endpoint, not just the
completed call. -/
namespace PriorArt.ShortCalls
open Network Common SelectiveOperational SelectiveResidual OperationalQuotient
variable {J B A H : Type}

inductive Wire (H : Type)
  | exit
  | goal
  | send (h : H)

abbrev Inlet (A H : Type) := Option A ⊕ H

structure Table (J B A H : Type) where
  site : Inlet A H → J
  row : Inlet A H → B → B × Wire H
  goal : ∀ b, row (.inl none) b = (b,.exit)

namespace Table
variable (T : Table J B A H)

def entry (a : Option A) := (T.site (.inl a),Sum.inl (β := H) a)

theorem injective : Function.Injective T.entry :=
  fun _ _ e => Sum.inl.inj (congrArg Prod.snd e)

def target : Wire H → Position J (Inlet A H) Unit
  | .exit => .exit ()
  | .goal => .inlet (T.site (.inl none)) (.inl none)
  | .send h => .inlet (T.site (.inr h)) (.inr h)

def circuit : Circuit J (Inlet A H) (Wire H) Unit B :=
  ⟨fun _ => ⟨fun i b => some ((T.row i b).2,(T.row i b).1)⟩, fun _ => T.target⟩

def start (i : Inlet A H) (s : J → B) : Config J (Inlet A H) Unit B :=
  ⟨.inlet (T.site i) i,s⟩

variable [DecidableEq J]
/-- The first two arguments describe the visit. Locality is enforced by
indexing the row solely by the inlet and the owner's old value. -/
inductive Route : Nat → Inlet A H → (J → B) → ((J → B) × Bool) → Prop
  | exit {n i s b} (e : T.row i (s (T.site i)) = (b,.exit)) :
      Route (n+1) i s (update s (T.site i) b,false)
  | goal {n i s b} (e : T.row i (s (T.site i)) = (b,.goal)) :
      Route (n+2) i s (update s (T.site i) b,true)
  | next {n i s b h z} (e : T.row i (s (T.site i)) = (b,.send h))
      (rest : Route n (.inr h) (update s (T.site i) b) z) :
      Route (n+1) i s z

@[simp] theorem update_same (s : J → B) (j : J) : update s j (s j) = s := by
  funext k; by_cases e : k = j <;> simp [update,e]

theorem advance_row {s : J → B} {i b d} (e : T.row i (s (T.site i)) = (b,d)) :
    advance T.circuit (T.start i s) = some ⟨T.target d,update s (T.site i) b⟩ := by
  simp [advance,circuit,start,e]

theorem goal_step (s : J → B) :
    advance T.circuit (T.start (.inl none) s) = some ⟨.exit (),s⟩ := by
  simpa [target] using T.advance_row (s := s) (i := .inl none) (T.goal _)

theorem exit_route {i s z n} (r : T.Route n i s z) :
    ∃ k, 0 < k ∧ k ≤ n ∧ run (advance T.circuit) k (T.start i s) = some ⟨.exit (),z.1⟩ := by
  induction r with
  | exit e => exact ⟨1,by omega,by omega,by rw [run,T.advance_row e]; rfl⟩
  | goal e =>
    refine ⟨2,by omega,by omega,?_⟩
    rw [run,T.advance_row e,Option.bind_some,run]
    change (advance T.circuit (T.start (.inl none) _)).bind _ = _
    rw [T.goal_step]
    rfl
  | next e _ ih =>
    obtain ⟨k,p,b,h⟩ := ih
    exact ⟨k+1,by omega,by omega,by rw [run,T.advance_row e]; exact h⟩

theorem goal_route {i s z n} (r : T.Route n i s z) (flag : z.2 = true) :
    ∃ k, 0 < k ∧ run (advance T.circuit) k (T.start i s) =
      some (T.start (.inl none) z.1) := by
  induction r with
  | exit e => cases flag
  | goal e => exact ⟨1,by omega,by rw [run,T.advance_row e];rfl⟩
  | next e _ ih =>
    obtain ⟨k,p,h⟩ := ih flag
    exact ⟨k+1,by omega,by rw [run,T.advance_row e]; exact h⟩

theorem endpoints {i s z n} (r : T.Route n i s z) (k : Nat)
    (q : Option A ⊕ Unit) (t : J → B)
    (h : run (advance T.circuit) (k+1) (T.start i s) = some ⟨publicPos T.entry q,t⟩) :
    t = z.1 ∧ (q = .inr () ∨ q = .inl none ∧ z.2 = true) := by
  induction r generalizing k with
  | exit e =>
    rw [run,T.advance_row e,Option.bind_some] at h
    cases k with
    | zero =>
      cases q <;> simp [run,publicPos,target] at h ⊢
      exact h.symm
    | succ k => simp [run,target,advance] at h
  | goal e =>
    rw [run,T.advance_row e,Option.bind_some] at h
    cases k with
    | zero =>
      cases q with
      | inr z => simp [run,publicPos,target] at h
      | inl a =>
        have both := Option.some.inj h
        have pos := congrArg Config.position both
        have eq : none = a := Sum.inl.inj ((Position.inlet.inj pos).2)
        subst a
        exact ⟨(congrArg Config.retained both).symm,Or.inr ⟨rfl,rfl⟩⟩
    | succ k =>
      rw [run] at h
      change (advance T.circuit (T.start (.inl none) _)).bind _ = _ at h
      rw [T.goal_step,Option.bind_some] at h
      cases k with
      | zero =>
        cases q <;> simp [run,publicPos] at h ⊢
        exact h.symm
      | succ k => simp [run,advance] at h
  | next e _ ih =>
    rw [run,T.advance_row e,Option.bind_some] at h
    cases k with
    | zero => cases q <;> simp [run,target,publicPos,entry] at h
    | succ k => exact ih k h

variable (G : Pulse (J → B) A) (k : Nat)

def Realizes := ∀ s a, T.Route k (.inl (some a)) s (G.tick s a)

theorem routes (ok : T.Realizes G (k+1)) (s) (p) :
    T.Route (k+1) (.inl p) s (G.calls.finish s p,
      match p with | none => false | some a => (G.tick s a).2) := by
  cases p with
  | none =>
    have h := Route.exit (T := T) (s := s) (i := .inl none) (n := k) (T.goal _)
    rw [update_same] at h
    exact h
  | some a => exact ok s a

theorem moves (ok : T.Realizes G (k+1)) {s a t} (h : moved T.circuit T.entry s a t) :
    (∃ p, a = (.inl p,.inr ()) ∧ t = G.calls.finish s p) ∨
    (∃ u, a = (.inl (some u),.inl none) ∧ (G.tick s u).2 = true ∧ t = (G.tick s u).1) := by
  obtain ⟨n,hn,h⟩ := h
  cases n with
  | zero => omega
  | succ n =>
    obtain ⟨b,c⟩ := a
    cases b with
    | inr z => simp [run,advance,publicPos] at h
    | inl p =>
      obtain ⟨e,hc|⟨hc,f⟩⟩ := T.endpoints (T.routes G k ok s p) n c t h
      · exact Or.inl ⟨p,by rw [hc],e⟩
      · cases p with
        | none => cases f
        | some u => exact Or.inr ⟨u,by rw [hc],f,e⟩

theorem strict_eq (ok : T.Realizes G (k+1)) :
    strict T.circuit T.entry = G.calls.strict := by
  funext s a t
  apply propext
  constructor
  · rintro (i | ⟨z,eq,h⟩)
    · exact Or.inl i
    · rcases T.moves G k ok h with h'|⟨u,rfl,_⟩
      · exact Or.inr h'
      · cases eq
  · rintro (i | ⟨p,rfl,rfl⟩)
    · exact Or.inl i
    · obtain ⟨n,pn,_,ex⟩ := T.exit_route (T.routes G k ok s p)
      exact Or.inr ⟨(),rfl,n,pn,ex⟩

theorem extra_eq (ok : T.Realizes G (k+1)) :
    extra T.circuit T.entry = G.calls.extra := by
  funext q s a t
  apply propext
  constructor
  · rintro ⟨eq,h⟩
    rcases T.moves G k ok h with ⟨p,rfl,_⟩ | ⟨u,rfl,f,rfl⟩
    · cases eq
    · cases eq
      exact ⟨some u,rfl,u,rfl,rfl,f,rfl⟩
  · rintro ⟨p,rfl,u,rfl,rfl,flag,rfl⟩
    exact ⟨rfl,T.goal_route (ok s u) flag⟩

theorem quotient_safe_iff [DecidableEq A] (ok : T.Realizes G (k+1))
    (s : J → B) (r : Option A → B) :
    (∀ h, wrappedQuotient T.circuit T.entry (fun _ => false) r s h ↔
      Legal (strict T.circuit T.entry) s h) ↔ G.Safe s := by
  have out : ∀ z : Unit, ∃ j d, T.circuit.wire j d = .exit z :=
    fun _ => ⟨T.site (.inl none),.exit,rfl⟩
  simp only [wrapped_quotient_iff T.circuit T.entry T.injective out,
    actual_eq T.circuit T.entry T.injective,T.strict_eq G k ok,T.extra_eq G k ok]
  exact Iff.rfl

end Table
end PriorArt.ShortCalls
