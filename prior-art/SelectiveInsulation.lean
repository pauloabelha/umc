import BoundaryWrapper

/-!
# Selective public entrances

Use the same enlarged circuit as the full wrapper, but expose only
chosen identity sites. Unchosen identities have no incoming wires
and are not public. This construction establishes the logical effect;
unused sites may later be removed for exact physical size accounting.
-/
namespace PriorArt.SelectiveInsulation
open Common Network IOLanguage BoundaryInsulation BoundaryWrapper
variable {Site I O E J S : Type} [DecidableEq Site] [DecidableEq J]

def selectedEntry (choose : J → Bool) (entry : J → Site × I) :
    J → WSite Site J × WInput I :=
  fun j => if choose j then wrapEntry j else (.inl (entry j).1,.inl (entry j).2)

theorem unselected_entry (c : Circuit Site I O E S) (entry : J → Site × I)
    (choose : J → Bool) (s : Site → S) (r : J → S) (j : J)
    (p : choose j = false) (n : Nat) :
    run (advance (wrap c entry)) n
      (DirectedWiring.entryState (selectedEntry choose entry) j (liftStore s r)) =
      (run (advance c) n (DirectedWiring.entryState entry j s)).map (liftConfig r) := by
  have h : DirectedWiring.entryState (E := E) (selectedEntry choose entry) j (liftStore s r) =
      liftConfig r (DirectedWiring.entryState entry j s) := by
    simp [DirectedWiring.entryState,selectedEntry,p,liftConfig,liftPos]
  rw [h,private_runs]

/-- Every completed call retains the original state and visit count, except
    for one extra identity crossing when that entrance is protected. -/
theorem selected_run (c : Circuit Site I O E S) (entry : J → Site × I)
    (choose : J → Bool) (s : Site → S) (r : J → S) (j : J) (n : Nat) :
    run (advance (wrap c entry)) (n + if choose j then 1 else 0)
      (DirectedWiring.entryState (selectedEntry choose entry) j (liftStore s r)) =
      (run (advance c) n (DirectedWiring.entryState entry j s)).map (liftConfig r) := by
  cases p : choose j with
  | false => simpa [p] using unselected_entry c entry choose s r j p n
  | true =>
    have h : DirectedWiring.entryState (E := E) (selectedEntry choose entry) j (liftStore s r) =
        DirectedWiring.entryState wrapEntry j (liftStore s r) := by
      simp [DirectedWiring.entryState,selectedEntry,p]
    simpa [p,h] using wrapped_run c entry s r j n

theorem selected_completion (c : Circuit Site I O E S) (entry : J → Site × I)
    (choose : J → Bool) (s : Site → S) (r : J → S) (j : J)
    (o : E) (u : WSite Site J → S) :
    DirectedWiring.completes (wrap c entry) (selectedEntry choose entry) j (liftStore s r) o u ↔
      ∃ t, u=liftStore t r ∧ DirectedWiring.completes c entry j s o t := by
  cases p : choose j with
  | true =>
    have h : DirectedWiring.entryState (E := E) (selectedEntry choose entry) j (liftStore s r) =
        DirectedWiring.entryState wrapEntry j (liftStore s r) := by
      simp [DirectedWiring.entryState,selectedEntry,p]
    simpa only [DirectedWiring.completes,h] using wrapped_completion c entry s r j o u
  | false =>
    constructor
    · rintro ⟨n,h⟩
      rw [unselected_entry c entry choose s r j p] at h
      cases e : run (advance c) n (DirectedWiring.entryState entry j s) with
      | none => simp [e] at h
      | some q =>
        have eq : liftConfig r q = ⟨.exit o,u⟩ := Option.some.inj (by simpa [e] using h)
        rcases q with ⟨pos,t⟩
        cases pos with
        | inlet i a => cases eq
        | exit b =>
          have x : b=o := by injection congrArg Config.position eq
          subst b
          exact ⟨t,(congrArg Config.retained eq).symm,⟨n,e⟩⟩
    · rintro ⟨t,rfl,n,h⟩
      exact ⟨n,by rw [unselected_entry c entry choose s r j p,h]; rfl⟩

theorem selected_trace (c : Circuit Site I O E S) (entry : J → Site × I)
    (choose : J → Bool) (s : Site → S) (r : J → S)
    (h : History J E) (u : WSite Site J → S) :
    trace (DirectedWiring.hidden (wrap c entry) (selectedEntry choose entry))
      (liftStore s r) h u ↔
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
      obtain ⟨s',rfl,orig⟩ := (selected_completion c entry choose s r j o v).mp comp
      obtain ⟨t,eq,t'⟩ := (ih s').mp tail
      exact ⟨t,eq,s',(DirectedWiring.hidden_iff _ _ _ _ _ _).mpr orig,t'⟩
    · rintro ⟨t,eq,s',step,tail⟩
      have orig := (DirectedWiring.hidden_iff _ _ _ _ _ _).mp step
      have comp := (selected_completion c entry choose s r j o (liftStore s' r)).mpr ⟨s',rfl,orig⟩
      exact ⟨liftStore s' r,(DirectedWiring.hidden_iff _ _ _ _ _ _).mpr comp,
        (ih s').mpr ⟨t,eq,tail⟩⟩

#print axioms selected_run
#print axioms selected_completion
#print axioms selected_trace
end PriorArt.SelectiveInsulation
