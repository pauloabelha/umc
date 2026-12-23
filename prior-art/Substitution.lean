import Common
import Network
import Basis

/-!
# Deterministic branchless context substitution

A certificate describes an operational local machine, not an evaluator for
its public transition table. A global executor dispatches into one active
site, executes its local steps, and commits its actual readout once it
arrives at an exit. Other site states are not accessible to the local
executor. The spec crossing is used exclusively in the proof.

External wiring, including self-feedback and merges, is fixed.
-/
namespace PriorArt.Substitution
open Common

structure Machine (S I O L : Type) where
  enter : I → S → L
  advance : Step L
  readout : L → Option (O × S)

def exited (m : Machine S I O L) (q : L) : Prop := m.readout q ≠ none

/-- Every claimed successful crossing has an actual first-exit proof.
    Undefined crossings require separate negative evidence: no reachable
    concrete readout. They may block or diverge, not necessarily halt. -/
structure Contract (m : Machine S I O L) (spec : Network.Component S I O)
    (bound : Nat) : Prop where
  initial : ∀ p s, m.readout (m.enter p s) = none
  localStep : ∀ p s o s', spec.cross p s = some (o,s') →
    ∃ k q, k ≤ bound ∧
      FirstExit m.advance (exited m) (m.enter p s) q k ∧
      m.readout q = some (o,s')
  noExit : ∀ p s, spec.cross p s = none → ∀ j q,
    run m.advance j (m.enter p s) = some q → m.readout q = none

abbrev Boundary (Site I E S : Type) := Network.Config Site I E S

/-- The active local machine owns its evolving local state; the store
    remembers the earlier boundary values, but the active executor never
    reads the store. The old value at the active site is overwritten on
    commit, not used as another copy of evolving memory. -/
inductive Concrete (Site I E S L : Type) where
  | boundary (q : Boundary Site I E S)
  | active (site : Site) (micro : L) (passive : Site → S)

def ready : Concrete Site I E S L → Prop
  | .boundary _ => True
  | .active _ _ _ => False

variable {Site I O E S L : Type}
variable [DecidableEq Site]

/-- Spec transitions are not consulted here. The only global wiring input
    is the fixed outlet connection. A local readout determines the new
    owned retained state. Dispatch and commit are explicit route events. -/
def advance (machines : Site → Machine S I O L)
    (wire : Site → O → Network.Position Site I E) :
    Step (Concrete Site I E S L)
  | .boundary ⟨.exit _, _⟩ => none
  | .boundary ⟨.inlet i p, s⟩ =>
      some (.active i ((machines i).enter p (s i)) s)
  | .active i q s =>
      match (machines i).readout q with
      | some (o,s') => some (.boundary ⟨wire i o, Network.update s i s'⟩)
      | none => ((machines i).advance q).map (fun q' => .active i q' s)

variable (machines : Site → Machine S I O L)
variable (wire : Site → O → Network.Position Site I E)

/-- Run a known concrete local prefix; the entire earlier store remains
    unchanged and no boundary can be reported during the prefix. -/
theorem active_lift (i : Site) (s : Site → S) (n : Nat) (a b : L)
    (path : run (machines i).advance n a = some b)
    (internal : ∀ j, j < n → ∃ q, run (machines i).advance j a = some q ∧
      (machines i).readout q = none) :
    run (advance machines wire) n (.active i a s) = some (.active i b s) := by
  induction n generalizing a with
  | zero =>
    have h : a = b := Option.some.inj path
    subst b
    rfl
  | succ n ih =>
    obtain ⟨q,h,nr⟩ := internal 0 (by omega)
    have e : a = q := Option.some.inj h
    subst q
    cases hstep : (machines i).advance a with
    | none => simp [run,hstep] at path
    | some a' =>
      have tail : run (machines i).advance n a' = some b := by
        simpa [run,hstep] using path
      have in' : ∀ j, j < n → ∃ q, run (machines i).advance j a' = some q ∧
          (machines i).readout q = none := by
        intro j lt
        obtain ⟨q,h,nr'⟩ := internal (j+1) (by omega)
        exact ⟨q,by simpa [run,hstep] using h,nr'⟩
      have last := ih a' tail in'
      simp [run,advance,nr,hstep,last]

/-- Observing an active prefix does not reveal a target boundary and
    shows that the dispatching site's identity and all saved values
    remain exactly the same. -/
theorem first_exit_lift (i : Site) (p : I) (s : Site → S)
    (o : O) (s' : S) (k : Nat) (last : L)
    (init : (machines i).readout ((machines i).enter p (s i)) = none)
    (proof : FirstExit (machines i).advance (exited (machines i))
      ((machines i).enter p (s i)) last k)
    (out : (machines i).readout last = some (o,s')) :
    FirstExit (advance machines wire) ready
      (.boundary ⟨.inlet i p,s⟩)
      (.boundary ⟨wire i o, Network.update s i s'⟩) (k+2) := by
  let a := (machines i).enter p (s i)
  have inside : ∀ j, j < k → ∃ q, run (machines i).advance j a = some q ∧
      (machines i).readout q = none := by
    intro j lt
    cases j with
    | zero => exact ⟨a,rfl,init⟩
    | succ j =>
      obtain ⟨q,tr,nr⟩ := proof.internal (j+1) (by omega) lt
      have h : (machines i).readout q = none := by
        simpa [exited] using nr
      exact ⟨q,tr,h⟩
  have lift := active_lift machines wire i s k a last proof.result inside
  have dispatch : run (advance machines wire) 1
      (.boundary ⟨.inlet i p,s⟩) = some (.active i a s) := rfl
  have commit : run (advance machines wire) 1 (.active i last s) =
      some (.boundary ⟨wire i o, Network.update s i s'⟩) := by
    simp [run,advance,out]
  refine ⟨by omega,?_,trivial,?_⟩
  · rw [show k+2 = (1+k)+1 by omega,run_append,run_append,dispatch]
    simp only [Option.bind_some]
    rw [lift]
    exact commit
  · intro j pos lt
    have eq : j = 1+(j-1) := by omega
    have le : j-1 ≤ k := by omega
    have localPath : ∃ q, run (machines i).advance (j-1) a = some q := by
      by_cases h : j-1 = k
      · exact ⟨last,by rw [h]; exact proof.result⟩
      · obtain ⟨q,tr,_⟩ := inside (j-1) (by omega)
        exact ⟨q,tr⟩
    obtain ⟨q,tr⟩ := localPath
    have partialPath := active_lift machines wire i s (j-1) a q tr
      (fun t h => inside t (by omega))
    refine ⟨.active i q s,?_,by simp [ready]⟩
    conv => lhs; rw [eq]
    rw [run_append,dispatch]
    exact partialPath

/-- The same rule applies to every context, and every completed crossing
    preserves every other site's retained state. -/
theorem crossing (spec : Site → Network.Component S I O) (bound : Nat)
    (cert : ∀ i, Contract (machines i) (spec i) bound)
    (i : Site) (p : I) (s : Site → S) (o : O) (s' : S)
    (h : (spec i).cross p (s i) = some (o,s')) :
    ∃ k, k ≤ bound ∧
      FirstExit (advance machines wire) ready (.boundary ⟨.inlet i p,s⟩)
        (.boundary ⟨wire i o,Network.update s i s'⟩) (k+2) ∧
      (∀ j, j ≠ i → Network.update s i s' j = s j) := by
  obtain ⟨k,last,le,first,out⟩ := (cert i).localStep p (s i) o s' h
  exact ⟨k,le,first_exit_lift machines wire i p s o s' k last
    ((cert i).initial p (s i)) first out,
    fun j ne => Network.update_frame s s' ne⟩

/-- A complete finite macro simulation; feedback/merges are arbitrary
    fixed wire values. Primitive visits have overhead bound+2 because
    route events (one dispatch and one commit) are counted explicitly. -/
def simulation (spec : Site → Network.Component S I O) (bound : Nat)
    (cert : ∀ i, Contract (machines i) (spec i) bound) :
    Simulation (Network.advance ⟨spec,wire⟩) (advance machines wire)
      (fun a b => b = Concrete.boundary a) ready (bound+2) where
  initialReady := by intro a b h; subst b; trivial
  localStep := by
    intro a a' b h eq
    subst b
    rcases a with ⟨pos,s⟩
    cases pos with
    | exit e => simp [Network.advance] at h
    | inlet i p =>
      cases hcross : (spec i).cross p (s i) with
      | none => simp [Network.advance,hcross] at h
      | some v =>
        rcases v with ⟨o,s'⟩
        have e : a' = ⟨wire i o,Network.update s i s'⟩ :=
          (Option.some.inj ((Network.cross_wire ⟨spec,wire⟩ s i p o s' hcross).symm.trans h)).symm
        subst a'
        obtain ⟨k,le,first,_⟩ := crossing machines wire spec bound cert i p s o s' hcross
        exact ⟨k+2,_,by omega,first,rfl⟩

/-- Every successful macro prefix yields a concrete path through the
    actual executor. No site-level assumption on the context's topology. -/
theorem finite_context (spec : Site → Network.Component S I O) (bound : Nat)
    (cert : ∀ i, Contract (machines i) (spec i) bound)
    (a a' : Boundary Site I E S) (n : Nat)
    (path : run (Network.advance ⟨spec,wire⟩) n a = some a') :
    ∃ visits, n ≤ visits ∧ visits ≤ (bound+2)*n ∧
      run (advance machines wire) visits (.boundary a) = some (.boundary a') := by
  obtain ⟨visits,q,lo,hi,p,e⟩ :=
    (simulation machines wire spec bound cert).simulate path rfl
  cases e
  exact ⟨visits,lo,hi,p⟩

/-- If no local exit ever arises, every successful global microstep
    prefix remains active at the same site, and is exactly a native
    microstep prefix. A missing native step remains a missing global step. -/
theorem active_no_exit (i : Site) (s : Site → S) (a : L)
    (no : ∀ j q, run (machines i).advance j a = some q →
      (machines i).readout q = none) (n : Nat) :
    run (advance machines wire) n (.active i a s) =
      (run (machines i).advance n a).map (fun q => Concrete.active i q s) := by
  induction n generalizing a with
  | zero => rfl
  | succ n ih =>
    have nr := no 0 a rfl
    cases h : (machines i).advance a with
    | none => simp [run,advance,nr,h]
    | some a' =>
      have no' : ∀ j q, run (machines i).advance j a' = some q →
          (machines i).readout q = none := by
        intro j q path
        apply no (j+1) q
        simp [run,h,path]
      simp [run,advance,nr,h,ih a' no']

/-- For an undefined spec crossing no positive concrete prefix reaches
    any boundary. The executor may stop inside or run forever. -/
theorem undefined_no_boundary (spec : Site → Network.Component S I O) (bound : Nat)
    (cert : ∀ i, Contract (machines i) (spec i) bound)
    (i : Site) (p : I) (s : Site → S) (n : Nat)
    (h : (spec i).cross p (s i) = none) (pos : 0 < n)
    (f : Boundary Site I E S) :
    run (advance machines wire) n (.boundary ⟨.inlet i p,s⟩) ≠ some (.boundary f) := by
  cases n with
  | zero => omega
  | succ n =>
    have lift := active_no_exit machines wire i s ((machines i).enter p (s i))
      ((cert i).noExit p (s i) h) n
    change run (advance machines wire) n (.active i ((machines i).enter p (s i)) s) ≠ _
    rw [lift]
    cases run (machines i).advance n ((machines i).enter p (s i)) <;> simp

/-- Reflection of all completed boundary paths, including paths in a
    feedback context and contexts whose specification has partial ports.
    Failed or nonterminating internal attempts cannot fabricate a new
    macro checkpoint, because noExit forbids their readout. -/
theorem reflect_boundary (spec : Site → Network.Component S I O) (bound : Nat)
    (cert : ∀ i, Contract (machines i) (spec i) bound)
    (a f : Boundary Site I E S) (n : Nat)
    (path : run (advance machines wire) n (.boundary a) = some (.boundary f)) :
    ∃ k, run (Network.advance ⟨spec,wire⟩) k a = some f := by
  induction n using Nat.strongRecOn generalizing a with
  | ind n ih =>
    cases n with
    | zero =>
      have e := Option.some.inj path
      cases e
      exact ⟨0,rfl⟩
    | succ n =>
      rcases a with ⟨pos,s⟩
      cases pos with
      | exit e => simp [run,advance] at path
      | inlet i p =>
        cases h : (spec i).cross p (s i) with
        | none =>
          exact (undefined_no_boundary machines wire spec bound cert i p s
            (n+1) h (by omega) f path).elim
        | some v =>
          rcases v with ⟨o,s'⟩
          obtain ⟨k,_,first,_⟩ := crossing machines wire spec bound cert i p s o s' h
          let a' : Boundary Site I E S := ⟨wire i o,Network.update s i s'⟩
          have le : k+2 ≤ n+1 := by
            by_cases ok : k+2 ≤ n+1
            · exact ok
            have lt : n+1 < k+2 := by omega
            obtain ⟨q,pr,nr⟩ := first.internal (n+1) (by omega) lt
            rw [path] at pr
            have e := Option.some.inj pr
            exact (nr (e ▸ (by trivial : ready (.boundary f)))).elim
          have eq : n+1 = (k+2)+(n+1-(k+2)) := by omega
          have tail := path
          conv at tail => lhs; rw [eq]
          rw [run_append,first.result] at tail
          obtain ⟨j,tr⟩ := ih (n+1-(k+2)) (by omega) a' tail
          exact ⟨j+1,by simp [run,Network.advance,h,a',tr]⟩

/-- Equality of sets of completed macro observations in every fixed
    branchless context, under the explicit substitution premises. -/
theorem context_iff (spec : Site → Network.Component S I O) (bound : Nat)
    (cert : ∀ i, Contract (machines i) (spec i) bound)
    (a f : Boundary Site I E S) :
    (∃ n, run (Network.advance ⟨spec,wire⟩) n a = some f) ↔
    (∃ visits, run (advance machines wire) visits (.boundary a) = some (.boundary f)) := by
  constructor
  · rintro ⟨n,p⟩
    obtain ⟨v,_,_,tr⟩ := finite_context machines wire spec bound cert a f n p
    exact ⟨v,tr⟩
  · rintro ⟨v,p⟩
    exact reflect_boundary machines wire spec bound cert a f v p

/-! ## An actual two-primitive realization in a feedback context -/
namespace Example
open Basis

/-- Two retained S/L primitive bits, each visited via Basis.pairStep;
    public readout is only available after the pair agrees again. -/
def pairReadout (q : PairState) : Option ((Mouth × Bool) × Bool) :=
  match q.pos with
  | .outlet m old => if q.a == q.b then some ((m,old),q.a) else none
  | _ => none

def pair : Machine Bool Mouth (Mouth × Bool) PairState :=
  ⟨fun p b => ⟨.inlet p,b,b⟩, pairStep, pairReadout⟩

def pairSpec : Network.Component Bool Mouth (Mouth × Bool) :=
  ⟨fun p b => some (doubleVisit b p)⟩

theorem pair_contract : Contract pair pairSpec 2 := by
  constructor
  · intro p b; rfl
  · intro p b out next eq
    have e : doubleVisit b p = (out,next) := Option.some.inj eq
    cases e
    let last : PairState := ⟨.outlet p b,!b,!b⟩
    have path : run pair.advance 2 (pair.enter p b) = some last := by
      cases p <;> cases b <;> rfl
    refine ⟨2,last,by omega,⟨by decide,path,?_,?_⟩,?_⟩
    · cases p <;> cases b <;> simp [exited,pair,pairReadout,last]
    · intro j pos lt
      have : j = 1 := by omega
      subst j
      cases p <;> cases b <;> exact ⟨_,rfl,by simp [exited,pair,pairReadout]⟩
    · cases p <;> cases b <;> rfl
  · intro p b bad
    cases p <;> cases b <;> contradiction

/-- A one-site context feeds the old-false branch back to the same inlet;
    on old true the token exits. Fixed wiring, not a loop counter. -/
def feedback : Unit → Mouth × Bool → Network.Position Unit Mouth Unit :=
  fun _ (_,old) => if old then .exit () else .inlet () .a

def start : Boundary Unit Mouth Unit Bool :=
  ⟨.inlet () .a,fun _ => false⟩

def inspect : Option (Concrete Unit Mouth Unit Bool PairState) → Option Bool
  | some (.boundary ⟨.exit (),s⟩) => some (s ())
  | _ => none

/-- Every source crossing uses two actual primitive visits. Two external
    dispatch/commit events per crossing make eight events in this replay.
    The initial bit is restored at the exit. -/
theorem feedback_exit :
    inspect (run (advance (fun _:Unit => pair) feedback) 8
      (.boundary start)) = some false := rfl

theorem feedback_no_early_exit (n : Nat) (h : n < 8) :
    inspect (run (advance (fun _:Unit => pair) feedback) n
      (.boundary start)) = none := by
  have casesN : n=0 ∨ n=1 ∨ n=2 ∨ n=3 ∨ n=4 ∨ n=5 ∨ n=6 ∨ n=7 := by omega
  rcases casesN with e|e|e|e|e|e|e|e <;> subst n <;> rfl

/-- A deliberately broken internal pair connection does not commit. -/
def cutPair : Machine Bool Mouth (Mouth × Bool) PairState :=
  {pair with advance := cutPairStep}

theorem cut_blocks :
    run (advance (fun _:Unit => cutPair) feedback) 3 (.boundary start) = none := rfl

/-- Two local realizations of undefined behavior: blocked immediately, or
    continually active. Both have no readout; their internal runs differ. -/
def undefinedSpec : Network.Component Unit Unit Unit := ⟨fun _ _ => none⟩
def failed (loop : Bool) : Machine Unit Unit Unit Unit :=
  ⟨fun _ _ => (),fun _ => if loop then some () else none,fun _ => none⟩

theorem failed_contract (loop : Bool) : Contract (failed loop) undefinedSpec 0 := by
  constructor
  · intros; rfl
  · intro p s o s' h; contradiction
  · intros; rfl

def failureWire : Unit → Unit → Network.Position Unit Unit Unit :=
  fun _ _ => .exit ()
def failedStart : Boundary Unit Unit Unit Unit := ⟨.inlet () (),fun _ => ()⟩

theorem blocked_dead_end :
    run (advance (fun _:Unit => failed false) failureWire) 2 (.boundary failedStart) = none :=
  rfl

theorem divergent_active (n : Nat) :
    run (advance (fun _:Unit => failed true) failureWire) (n+1) (.boundary failedStart) =
      some (.active () () (fun _ => ())) := by
  have stay : ∀ n, run (advance (fun _:Unit => failed true) failureWire) n
      (.active () () (fun _ => ())) = some (.active () () (fun _ => ())) := by
    intro n
    induction n with
    | zero => rfl
    | succ n ih => simpa only [run,advance,failed,Option.map_some,Option.bind_some] using ih
  exact stay n

#print axioms pair_contract
#print axioms feedback_exit
#print axioms feedback_no_early_exit
#print axioms cut_blocks
#print axioms failed_contract
#print axioms blocked_dead_end
#print axioms divergent_active
end Example

#print axioms active_lift
#print axioms first_exit_lift
#print axioms crossing
#print axioms finite_context
#print axioms active_no_exit
#print axioms undefined_no_boundary
#print axioms reflect_boundary
#print axioms context_iff
end PriorArt.Substitution
