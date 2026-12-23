import BoundaryInsulation
import ChungTerminatingSeparation

/-!
# One stateless directed crossing per public inlet

Adding a distinct identity component before each named public entry
makes the boundary insulated. Old feedback still leads to the original
private inlet. The enlarged homogeneous port types have unused tags:
their transitions are undefined, not extra computational primitives.
All identity sites preserve their state exactly. This is a discrete
construction, not a claim about the physical insertion cost.
-/
namespace PriorArt.BoundaryWrapper
open Common Network IOLanguage LanguageTensor DirectedQuotient ChungCompatibility BoundaryInsulation
variable {Site I O E J S : Type} [DecidableEq Site] [DecidableEq J]

abbrev WSite (Site J : Type) := Site ⊕ J
abbrev WInput (I : Type) := I ⊕ Unit
abbrev WOutput (O : Type) := O ⊕ Unit

def liftPos : Position Site I E → Position (WSite Site J) (WInput I) E
  | .inlet i p => .inlet (.inl i) (.inl p)
  | .exit o => .exit o

def wrapEntry (j : J) : WSite Site J × WInput I := (.inr j,.inr ())

def wrapComponent (c : Circuit Site I O E S) :
    WSite Site J → Component S (WInput I) (WOutput O)
  | .inl i => ⟨fun p s => match p with
      | .inl a => ((c.component i).cross a s).map (fun (o,t) => (.inl o,t))
      | .inr _ => none⟩
  | .inr _ => ⟨fun p s => match p with
      | .inl _ => none
      | .inr _ => some (.inr (),s)⟩

def wrapWire (c : Circuit Site I O E S) (entry : J → Site × I) :
    WSite Site J → WOutput O → Position (WSite Site J) (WInput I) E
  | .inl i,.inl o => liftPos (c.wire i o)
  | .inl i,.inr _ => .inlet (.inl i) (.inr ())
  | .inr j,_ => liftPos (.inlet (entry j).1 (entry j).2)

def wrap (c : Circuit Site I O E S) (entry : J → Site × I) :
    Circuit (WSite Site J) (WInput I) (WOutput O) E S :=
  ⟨wrapComponent c,wrapWire c entry⟩

def liftStore (s : Site → S) (r : J → S) : WSite Site J → S := Sum.elim s r

def liftConfig (r : J → S) (q : Config Site I E S) :
    Config (WSite Site J) (WInput I) E S := ⟨liftPos q.position,liftStore q.retained r⟩

theorem private_update (s : Site → S) (r : J → S) (i : Site) (t : S) :
    update (liftStore s r) (.inl i) t = liftStore (update s i t) r := by
  funext j
  cases j <;> simp [update,liftStore]

theorem update_same (s : A → S) [DecidableEq A] (i : A) :
    update s i (s i) = s := by
  funext j
  by_cases h : j=i <;> simp [update,h]

theorem private_advance (c : Circuit Site I O E S) (entry : J → Site × I)
    (r : J → S) (q : Config Site I E S) :
    advance (wrap c entry) (liftConfig r q) =
      (advance c q).map (liftConfig r) := by
  rcases q with ⟨p,s⟩
  cases p with
  | exit e => rfl
  | inlet i p =>
    cases e : (c.component i).cross p (s i) with
    | none => simp [advance,wrap,wrapComponent,liftConfig,liftPos,liftStore,e]
    | some ot =>
      rcases ot with ⟨o,t⟩
      simp [advance,wrap,wrapComponent,wrapWire,liftConfig,liftPos,liftStore,e]
      exact private_update s r i t

theorem private_runs (c : Circuit Site I O E S) (entry : J → Site × I)
    (r : J → S) (q : Config Site I E S) (n : Nat) :
    run (advance (wrap c entry)) n (liftConfig r q) =
      (run (advance c) n q).map (liftConfig r) := by
  induction n generalizing q with
  | zero => rfl
  | succ n ih =>
    rw [run,private_advance,run]
    cases h : advance c q with
    | none => rfl
    | some t => exact ih t

/-- The extra public inlet visit is the stateless identity crossing. -/
theorem entry_advance (c : Circuit Site I O E S) (entry : J → Site × I)
    (s : Site → S) (r : J → S) (j : J) :
    advance (wrap c entry) (DirectedWiring.entryState wrapEntry j (liftStore s r)) =
      some (liftConfig r (DirectedWiring.entryState entry j s)) := by
  simp [advance,wrap,wrapComponent,wrapWire,wrapEntry,DirectedWiring.entryState,liftConfig]
  exact update_same (liftStore s r) (.inr j)

theorem wrapped_run (c : Circuit Site I O E S) (entry : J → Site × I)
    (s : Site → S) (r : J → S) (j : J) (n : Nat) :
    run (advance (wrap c entry)) (n+1) (DirectedWiring.entryState wrapEntry j (liftStore s r)) =
      (run (advance c) n (DirectedWiring.entryState entry j s)).map (liftConfig r) := by
  rw [run,entry_advance]
  exact private_runs c entry r _ n

/-- Exact forward and backward correspondence, including identity states
    and the extra one visit. No completion made possible by the wrapper. -/
theorem wrapped_completion (c : Circuit Site I O E S) (entry : J → Site × I)
    (s : Site → S) (r : J → S) (j : J) (o : E) (u : WSite Site J → S) :
    DirectedWiring.completes (wrap c entry) wrapEntry j (liftStore s r) o u ↔
      ∃ t, u=liftStore t r ∧ DirectedWiring.completes c entry j s o t := by
  constructor
  · rintro ⟨n,h⟩
    cases n with
    | zero => cases Option.some.inj h
    | succ n =>
      rw [wrapped_run] at h
      cases e : run (advance c) n (DirectedWiring.entryState entry j s) with
      | none => simp [e] at h
      | some q =>
        have eq : liftConfig r q = ⟨.exit o,u⟩ := Option.some.inj (by simpa [e] using h)
        rcases q with ⟨pos,t⟩
        cases pos with
        | inlet i p => cases eq
        | exit a =>
          have x : a=o := by injection congrArg Config.position eq
          subst a
          exact ⟨t,(congrArg Config.retained eq).symm,⟨n,e⟩⟩
  · rintro ⟨t,rfl,n,h⟩
    exact ⟨n+1,by rw [wrapped_run,h]; rfl⟩

/-- The shared language is preserved over arbitrarily many calls. -/
theorem wrapper_trace (c : Circuit Site I O E S) (entry : J → Site × I)
    (s : Site → S) (r : J → S) (h : History J E) (u : WSite Site J → S) :
    trace (DirectedWiring.hidden (wrap c entry) wrapEntry) (liftStore s r) h u ↔
      ∃ t, u=liftStore t r ∧ trace (DirectedWiring.hidden c entry) s h t := by
  induction h generalizing s with
  | nil =>
    constructor
    · intro h; exact ⟨s,h.symm,rfl⟩
    · rintro ⟨t,e,h⟩; subst t; exact e.symm
  | cons a h ih =>
    rcases a with ⟨j,o⟩
    constructor
    · rintro ⟨v,step,tail⟩
      have comp := (DirectedWiring.hidden_iff _ _ _ _ _ _).mp step
      obtain ⟨s',rfl,orig⟩ := (wrapped_completion c entry s r j o v).mp comp
      obtain ⟨t,eq,t'⟩ := (ih s').mp tail
      exact ⟨t,eq,s',(DirectedWiring.hidden_iff _ _ _ _ _ _).mpr orig,t'⟩
    · rintro ⟨t,eq,s',step,tail⟩
      have orig := (DirectedWiring.hidden_iff _ _ _ _ _ _).mp step
      have comp := (wrapped_completion c entry s r j o (liftStore s' r)).mpr ⟨s',rfl,orig⟩
      exact ⟨liftStore s' r,(DirectedWiring.hidden_iff _ _ _ _ _ _).mpr comp,
        (ih s').mpr ⟨t,eq,tail⟩⟩

theorem wrapper_accepts (c : Circuit Site I O E S) (entry : J → Site × I)
    (s : Site → S) (r : J → S) (h : History J E) :
    accepts (DirectedWiring.hidden (wrap c entry) wrapEntry) (liftStore s r) h ↔
      accepts (DirectedWiring.hidden c entry) s h := by
  constructor
  · rintro ⟨u,p⟩
    obtain ⟨t,_,h⟩ := (wrapper_trace c entry s r h u).mp p
    exact ⟨t,h⟩
  · rintro ⟨t,p⟩
    exact ⟨liftStore t r,(wrapper_trace c entry s r h _).mpr ⟨t,rfl,p⟩⟩

def routing (c : Circuit Site I O E S) (entry : J → Site × I) :=
  fromWire (wrapWire c entry)

def routingExits (c : Circuit Site I O E S) (entry : J → Site × I) :
    PublicExits (routing c entry) :=
  ⟨.exit,fun _ => rfl,fun _ _ e => e⟩

omit [DecidableEq Site] [DecidableEq J] in
theorem insulated (c : Circuit Site I O E S) (entry : J → Site × I) :
    Insulated (routing c entry) wrapEntry := by
  intro i o j e
  cases i with
  | inl i =>
    cases o with
    | inl o => cases h : c.wire i o <;> simp [routing,fromWire,wrapWire,wrapEntry,h,liftPos] at e
    | inr o => cases e
  | inr i => cases e

omit [DecidableEq Site] [DecidableEq J] in
theorem entry_injective :
    Function.Injective (wrapEntry (Site := Site) (I := I) (J := J)) := by
  intro a b e
  exact Sum.inr.inj (congrArg Prod.fst e)

omit [DecidableEq Site] [DecidableEq J] in
/-- An exposed terminal must have an actual original port (not a
    phantom label that occurs nowhere in the original wiring). -/
theorem representative (c : Circuit Site I O E S) (entry : J → Site × I)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (p : J ⊕ E) :
    ∃ port : Port (WSite Site J) (WInput I) (WOutput O),
      (routing c entry).classes.ofPort port =
        publicLocation (routing c entry) wrapEntry (routingExits c entry) p := by
  cases p with
  | inl j => exact ⟨(.inr j,.inl (.inr ())),rfl⟩
  | inr o =>
    obtain ⟨i,p,e⟩ := outlet o
    exact ⟨(.inl i,.inr (.inl p)),by
      change liftPos (c.wire i p) = .exit o
      rw [e]; rfl⟩

theorem wrapper_language (c : Circuit Site I O E S) (entry : J → Site × I)
    (outlet : ∀ o : E, ∃ i p, c.wire i p = .exit o)
    (s : Site → S) (r : J → S) (ys : List (Arc (J ⊕ E))) :
    ordinaryQuotient (routing c entry)
      (fun i => behavior (wrapComponent c i) (liftStore s r i))
      (ys.map (mapArc (publicLocation (routing c entry) wrapEntry (routingExits c entry)))) ↔
    ∃ h, Decorated ys h ∧ accepts (DirectedWiring.hidden c entry) s h := by
  rw [insulated_ordinary_iff (routing c entry) wrapEntry (routingExits c entry)
      entry_injective (insulated c entry) (representative c entry outlet)]
  constructor
  · rintro ⟨h,d,a⟩
    exact ⟨h,d,(wrapper_accepts c entry s r h).mp a⟩
  · rintro ⟨h,d,a⟩
    exact ⟨h,d,(wrapper_accepts c entry s r h).mpr a⟩

/-! The previous terminating separation disappears after changing the
public interface. The original circuits are not modified internally. -/
namespace Regression
open ChungSeparation ChungTerminatingSeparation

def freshState : Bool → Bool := fun _ => false

theorem real_outlets (c : Local) : ∀ o : Bool, ∃ i p, (circuit c).wire i p = .exit o :=
  fun o => ⟨(),some o,rfl⟩

def wrappedLanguage (c : Local) (ys : List (Arc (Bool ⊕ Bool))) : Prop :=
  ordinaryQuotient (routing (circuit c) entry)
    (fun i => behavior (wrapComponent (circuit c) i) (liftStore init freshState i))
    (ys.map (mapArc (publicLocation (routing (circuit c) entry) wrapEntry
      (routingExits (circuit c) entry))))

theorem old_hidden_equal :
    DirectedWiring.hidden (circuit aDone) entry = DirectedWiring.hidden (circuit bDone) entry := by
  have h := ChungTerminatingSeparation.hidden_cross_equal
  cases ha : DirectedWiring.hidden (circuit aDone) entry
  cases hb : DirectedWiring.hidden (circuit bDone) entry
  rw [ha,hb] at h
  simp at h
  cases h
  rfl

theorem separation_removed (ys : List (Arc (Bool ⊕ Bool))) :
    wrappedLanguage aDone ys ↔ wrappedLanguage bDone ys := by
  unfold wrappedLanguage
  rw [wrapper_language _ _ (real_outlets aDone),wrapper_language _ _ (real_outlets bDone),
    old_hidden_equal]

theorem witness_rejected : ¬ wrappedLanguage bDone witness := by
  intro h
  obtain ⟨hist,d,legal⟩ := (wrapper_language (circuit bDone) entry (real_outlets bDone)
    init freshState witness).mp h
  unfold witness at d
  cases d with
  | idle p rest =>
    cases rest with
    | call i o tail =>
      cases tail
      obtain ⟨t, u, step, _⟩ := legal
      have expected := hidden_j bDone init rfl
      change (DirectedWiring.hidden (circuit bDone) entry).cross true init = some (true,u) at step
      rw [expected] at step
      cases step

theorem old_witness_now_rejected : ¬ wrappedLanguage aDone witness :=
  fun h => witness_rejected ((separation_removed witness).mp h)

end Regression

#print axioms Regression.separation_removed
#print axioms Regression.old_witness_now_rejected
#print axioms wrapper_language
#print axioms wrapped_run
end PriorArt.BoundaryWrapper
