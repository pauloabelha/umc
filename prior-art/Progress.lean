import Network

/-!
# Progress of a finite deterministic traversal

An external exit is an observation, not necessarily a computational halt.
A missing local transition is blocked. A repeated complete configuration
certifies indefinite internal execution. Timeout by itself proves neither.

The finiteness premise is a covering list of *whole configurations* (or
a cover of the reachable configurations), not a bound on the number of
components. In particular this theorem does not decide the unbounded-memory
halting problem.
-/
namespace PriorArt.Progress
open Common

/-- For the trichotomy the starting position must be internal. A caller
starting at a ready checkpoint may perform its first explicit primitive
step before invoking this classifier. -/
def Completes (step : Step S) (ready : S → Prop) (s : S) : Prop :=
  ∃ k t, FirstExit step ready s t k

def Blocked (step : Step S) (ready : S → Prop) (s : S) : Prop :=
  ∃ k t, run step k s = some t ∧ step t = none ∧
    ∀ i, i ≤ k → ∃ u, run step i s = some u ∧ ¬ready u

def Diverges (step : Step S) (ready : S → Prop) (s : S) : Prop :=
  ∀ i, ∃ t, run step i s = some t ∧ ¬ready t

/-- Periodic execution includes the entire retained store. Equal
position alone is insufficient for a loop certificate. -/
def Lasso (step : Step S) (ready : S → Prop) (s : S) : Prop :=
  ∃ i p t, 0 < p ∧ run step i s = some t ∧ run step p t = some t ∧
    ∀ j, j < i+p → ∃ u, run step j s = some u ∧ ¬ready u

private theorem internal_of_not_complete {step : Step S} {ready : S → Prop}
    {s : S} (start : ¬ready s) (no : ¬Completes step ready s)
    {i : Nat} {u : S} (h : run step i s = some u) : ¬ready u := by
  intro r
  obtain ⟨k,t,_,cert⟩ := extract_first start h r
  exact no ⟨k,t,cert⟩

/-- No finite-state premise is needed for the classical trichotomy. -/
theorem classify {step : Step S} {ready : S → Prop} {s : S}
    (start : ¬ready s) :
    Completes step ready s ∨ Blocked step ready s ∨ Diverges step ready s := by
  classical
  by_cases done : Completes step ready s
  · exact Or.inl done
  · right
    by_cases stuck : ∃ k t, run step k s = some t ∧ step t = none
    · obtain ⟨k,t,h,z⟩ := stuck
      exact Or.inl ⟨k,t,h,z,fun i le => by
        obtain ⟨u,hu⟩ := run_prefix h le
        exact ⟨u,hu,internal_of_not_complete start done hu⟩⟩
    · right
      intro n
      induction n with
      | zero => exact ⟨s,rfl,start⟩
      | succ n ih =>
        obtain ⟨u,h,_⟩ := ih
        cases e : step u with
        | none => exact (stuck ⟨n,u,h,e⟩).elim
        | some v =>
          have trace : run step (n+1) s = some v := by
            rw [run_append,h]
            simp [run,e]
          exact ⟨v,trace,internal_of_not_complete start done trace⟩

theorem completes_not_blocked {step : Step S} {ready : S → Prop} {s : S}
    (h : Completes step ready s) (b : Blocked step ready s) : False := by
  obtain ⟨k,t,first⟩ := h
  obtain ⟨l,u,trace,stuck,pre⟩ := b
  by_cases le : k ≤ l
  · obtain ⟨v,hv,nr⟩ := pre k le
    exact nr (Option.some.inj (hv.symm.trans first.result) ▸ first.finishReady)
  · have impossible : run step (l+1) s = none := by
      rw [run_append,trace]
      simp [run,stuck]
    obtain ⟨v,hv⟩ := run_prefix first.result (by omega : l+1 ≤ k)
    rw [impossible] at hv
    cases hv

theorem completes_not_diverges {step : Step S} {ready : S → Prop} {s : S}
    (h : Completes step ready s) (d : Diverges step ready s) : False := by
  obtain ⟨k,t,first⟩ := h
  obtain ⟨u,trace,nr⟩ := d k
  exact nr (Option.some.inj (trace.symm.trans first.result) ▸ first.finishReady)

theorem blocked_not_diverges {step : Step S} {ready : S → Prop} {s : S}
    (b : Blocked step ready s) (d : Diverges step ready s) : False := by
  obtain ⟨k,t,trace,stop,_⟩ := b
  obtain ⟨u,hu,_⟩ := d (k+1)
  rw [run_append,trace] at hu
  simp [run,stop] at hu

/-- Exact periodicity gives indefinite internal execution. The prefix
covers one full period and the start-to-period lead-in. -/
theorem lasso_diverges {step : Step S} {ready : S → Prop} {s : S}
    (cert : Lasso step ready s) : Diverges step ready s := by
  obtain ⟨i,p,t,pos,arrival,loop,pre⟩ := cert
  intro j
  induction j using Nat.strongRecOn with
  | ind j ih =>
    by_cases early : j < i+p
    · exact pre j early
    · have smaller : j-p < j := by omega
      obtain ⟨u,hu,nr⟩ := ih (j-p) smaller
      have eq : j-p = i + (j-p-i) := by omega
      have tail := hu
      rw [eq,run_append,arrival] at tail
      have big : j = i + (p + (j-p-i)) := by omega
      refine ⟨u,?_,nr⟩
      rw [big,run_append,arrival]
      change run step (p+(j-p-i)) t = some u
      rw [run_append,loop]
      exact tail


/-- Finite pigeonhole principle using a covering list. The cover may contain duplicates. Only membership
through index length (inclusive) is needed. -/
theorem finite_collision [DecidableEq S] (cover : List S) (f : Nat → S)
    (fit : ∀ i, i ≤ cover.length → f i ∈ cover) :
    ∃ i j, i < j ∧ j ≤ cover.length ∧ f i = f j := by
  classical
  generalize size : cover.length = n at *
  induction n using Nat.strongRecOn generalizing cover f with
  | ind n ih =>
    by_cases hit : ∃ j, 0 < j ∧ j ≤ n ∧ f 0 = f j
    · obtain ⟨j,pos,le,eq⟩ := hit
      exact ⟨0,j,pos,le,eq⟩
    · have first : f 0 ∈ cover := fit 0 (by omega)
      have positive : 0 < n := by
        cases cover with
        | nil => simp at first
        | cons a l => simp at size; omega
      let smaller := cover.erase (f 0)
      have len : smaller.length = n-1 := by
        simp [smaller,List.length_erase_of_mem first,size]
      have rest : ∀ j, j ≤ n-1 → f (j+1) ∈ smaller := by
        intro j le
        have mem := fit (j+1) (by omega)
        have ne : f (j+1) ≠ f 0 := by
          intro eq
          exact hit ⟨j+1,by omega,by omega,eq.symm⟩
        exact (List.mem_erase_of_ne ne).mpr mem
      obtain ⟨i,j,lt,le,eq⟩ := ih (n-1) (by omega) smaller (fun k => f (k+1)) len rest
      exact ⟨i+1,j+1,by omega,by omega,eq⟩

/-- A finite internal trace of length at least the covering list's size
contains a period, and all its earlier configurations remain internal.
This is enough for true divergence, even without an executable search. -/
theorem bounded_lasso [DecidableEq S] {step : Step S} {ready : S → Prop} {s : S}
    (cover : List S) (fit : ∀ i u, run step i s = some u → u ∈ cover)
    (trace : ∀ i, i ≤ cover.length → ∃ u, run step i s = some u ∧ ¬ready u) :
    ∃ i p t, 0 < p ∧ i+p ≤ cover.length ∧ run step i s = some t ∧
      run step p t = some t ∧ ∀ j, j < i+p → ∃ u, run step j s = some u ∧ ¬ready u := by
  classical
  let f : Nat → S := fun i => if h : i ≤ cover.length then Classical.choose (trace i h) else s
  have paths : ∀ i, i ≤ cover.length → run step i s = some (f i) := by
    intro i h
    simpa [f,h] using (Classical.choose_spec (trace i h)).1
  obtain ⟨i,j,lt,le,eq⟩ := finite_collision cover f (fun i h => fit i _ (paths i h))
  have arrival := paths i (by omega)
  have loop := paths j le
  have split : j = i + (j-i) := by omega
  conv at loop => lhs; rw [split]
  rw [run_append,arrival,← eq] at loop
  exact ⟨i,j-i,f i,by omega,by omega,arrival,loop,fun k h => trace k (by omega)⟩

theorem finite_diverges_iff [DecidableEq S] {step : Step S} {ready : S → Prop} {s : S}
    (cover : List S) (fit : ∀ i u, run step i s = some u → u ∈ cover) :
    Diverges step ready s ↔ Lasso step ready s := by
  constructor
  · intro d
    obtain ⟨i,p,t,pos,_,a,b,pre⟩ := bounded_lasso cover fit (fun i _ => d i)
    exact ⟨i,p,t,pos,a,b,pre⟩
  · exact lasso_diverges

/-- Explicit bounded checker. It prioritizes an exposed observation over
the missing step at an external exit. It never labels a timeout as halt. -/
inductive Report (S : Type) where
  | exposed (steps : Nat) (state : S)
  | blocked (steps : Nat) (state : S)
  | pending (steps : Nat) (state : S)
  deriving Repr, DecidableEq

def Report.inc : Report S → Report S
  | .exposed k s => .exposed (k+1) s
  | .blocked k s => .blocked (k+1) s
  | .pending k s => .pending (k+1) s

def scan (step : Step S) (ready : S → Bool) : Nat → S → Report S
  | 0,s =>
    if ready s then .exposed 0 s else
      match step s with
      | none => .blocked 0 s
      | some _ => .pending 0 s
  | fuel+1,s =>
    if ready s then .exposed 0 s else
      match step s with
      | none => .blocked 0 s
      | some t => (scan step ready fuel t).inc

/-- Every proper prefix position exists and remains internal. -/
def Before (step : Step S) (ready : S → Prop) (s : S) (k : Nat) : Prop :=
  ∀ i, i < k → ∃ u, run step i s = some u ∧ ¬ready u

def Report.Valid (step : Step S) (ready : S → Prop) (s : S) (fuel : Nat) : Report S → Prop
  | .exposed k t => k ≤ fuel ∧ run step k s = some t ∧ ready t ∧ Before step ready s k
  | .blocked k t => k ≤ fuel ∧ run step k s = some t ∧ step t = none ∧
      Before step ready s (k+1)
  | .pending k t => k = fuel ∧ run step k s = some t ∧
      (∃ u, step t = some u) ∧ Before step ready s (k+1)

private theorem before_step {step : Step S} {ready : S → Prop} {s t : S} {k : Nat}
    (ns : ¬ready s) (st : step s = some t) (pre : Before step ready t k) :
    Before step ready s (k+1) := by
  intro i lt
  cases i with
  | zero => exact ⟨s,rfl,ns⟩
  | succ j =>
    obtain ⟨u,hu,nr⟩ := pre j (by omega)
    exact ⟨u,by simp [run,st,hu],nr⟩

private theorem valid_inc {step : Step S} {ready : S → Prop} {s t : S} {fuel : Nat} {r : Report S}
    (ns : ¬ready s) (st : step s = some t) (v : r.Valid step ready t fuel) :
    r.inc.Valid step ready s (fuel+1) := by
  cases r with
  | exposed k f =>
    obtain ⟨le,trace,h,pre⟩ := v
    exact ⟨by omega,by simp [run,st,trace],h,before_step ns st pre⟩
  | blocked k f =>
    obtain ⟨le,trace,h,pre⟩ := v
    exact ⟨by omega,by simp [run,st,trace],h,before_step ns st pre⟩
  | pending k f =>
    obtain ⟨le,trace,h,pre⟩ := v
    exact ⟨by omega,by simp [run,st,trace],h,before_step ns st pre⟩

theorem scan_valid (step : Step S) (ready : S → Bool) (fuel : Nat) (s : S) :
    (scan step ready fuel s).Valid step (fun q => ready q = true) s fuel := by
  induction fuel generalizing s with
  | zero =>
    cases r : ready s with
    | true =>
      simp only [scan,r,if_true,Report.Valid]
      exact ⟨by omega,rfl,True.intro,fun _ lt => by omega⟩
    | false =>
      have pre : Before step (fun q => ready q = true) s 1 := by
        intro i lt
        have eq : i = 0 := by omega
        subst i
        exact ⟨s,rfl,by simp [r]⟩
      cases e : step s with
      | none =>
        simp only [scan,r,Bool.false_eq_true,if_false,e,Report.Valid]
        exact ⟨by omega,rfl,True.intro,pre⟩
      | some t =>
        simp only [scan,r,Bool.false_eq_true,if_false,e,Report.Valid]
        exact ⟨True.intro,rfl,⟨t,rfl⟩,pre⟩
  | succ fuel ih =>
    cases r : ready s with
    | true =>
      simp only [scan,r,if_true,Report.Valid]
      exact ⟨by omega,rfl,True.intro,fun _ lt => by omega⟩
    | false =>
      cases e : step s with
      | none =>
        simp only [scan,r,Bool.false_eq_true,if_false,e,Report.Valid]
        refine ⟨by omega,rfl,True.intro,?_⟩
        intro i lt
        have eq : i = 0 := by omega
        subst i
        exact ⟨s,rfl,by simp [r]⟩
      | some t =>
        simp only [scan,r,Bool.false_eq_true,if_false,e]
        exact valid_inc (by simp [r]) e (ih t)


/-- Bounded scan is an exact three-way classifier when supplied a verified
finite reachable-state cover. No time limit or heuristic is used to label
a pending run as divergent: the cover and pigeonhole proof are essential. -/
theorem scan_classifies [DecidableEq S] (step : Step S) (ready : S → Bool) (s : S)
    (start : ready s = false) (cover : List S)
    (fit : ∀ i u, run step i s = some u → u ∈ cover) :
    match scan step ready cover.length s with
    | .exposed k t => FirstExit step (fun q => ready q = true) s t k ∧
        k ≤ cover.length
    | .blocked k t => k ≤ cover.length ∧ run step k s = some t ∧
        step t = none ∧ Before step (fun q => ready q = true) s (k+1)
    | .pending _ _ => ∃ i p t, 0 < p ∧ i+p ≤ cover.length ∧
        run step i s = some t ∧ run step p t = some t ∧
        (∀ j, j < i+p → ∃ u, run step j s = some u ∧ ready u = false) ∧
        Diverges step (fun q => ready q = true) s := by
  have h := scan_valid step ready cover.length s
  cases e : scan step ready cover.length s with
  | exposed k t =>
    rw [e] at h
    obtain ⟨le,p,r,b⟩ := h
    have pos : 0 < k := by
      by_cases z : k = 0
      · subst k
        have eq : s = t := Option.some.inj p
        rw [← eq,start] at r
        cases r
      · omega
    exact ⟨⟨pos,p,r,fun i _ lt => b i lt⟩,le⟩
  | blocked k t =>
    rw [e] at h
    exact h
  | pending k t =>
    rw [e] at h
    obtain ⟨eq,p,_,pre⟩ := h
    subst k
    obtain ⟨i,p,t,pos,le,a,b,states⟩ := bounded_lasso cover fit
      (fun j hj => pre j (by omega))
    exact ⟨i,p,t,pos,le,a,b,fun j hj => by
      obtain ⟨u,hu,nr⟩ := states j hj
      exact ⟨u,hu,Bool.eq_false_iff.mpr nr⟩,
      lasso_diverges ⟨i,p,t,pos,a,b,states⟩⟩

/-- A finite lasso certificate is checked by the actual primitive step.
The only supplied witness is two indices. All state reads are replayed. -/
def checkLoop [DecidableEq S] (step : Step S) (ready : S → Bool) (s : S)
    (i p : Nat) : Bool :=
  p > 0 &&
  match scan step ready (i+p) s, run step i s with
  | .pending _ t, some u => decide (u = t)
  | _,_ => false

theorem checkLoop_sound [DecidableEq S] {step : Step S} {ready : S → Bool} {s : S}
    {i p : Nat} (ok : checkLoop step ready s i p = true) :
    Lasso step (fun q => ready q = true) s := by
  unfold checkLoop at ok
  simp only [Bool.and_eq_true,decide_eq_true_eq] at ok
  obtain ⟨pos,h⟩ := ok
  cases e : scan step ready (i+p) s with
  | exposed k t => simp [e] at h
  | blocked k t => simp [e] at h
  | pending k t =>
    cases r : run step i s with
    | none => simp [e,r] at h
    | some u =>
      simp [e,r] at h
      subst u
      have v := scan_valid step ready (i+p) s
      rw [e] at v
      obtain ⟨eq,trace,_,pre⟩ := v
      subst k
      rw [run_append,r] at trace
      exact ⟨i,p,t,pos,r,trace,fun j lt => pre j (by omega)⟩

/-- Completeness of finite lasso certificates for internal divergence;
the repeat witness occurs by the finite cover bound. -/
theorem checkLoop_complete [DecidableEq S] {step : Step S} {ready : S → Bool} {s : S}
    (cover : List S) (fit : ∀ i u, run step i s = some u → u ∈ cover)
    (d : Diverges step (fun q => ready q = true) s) :
    ∃ i p, i+p ≤ cover.length ∧ checkLoop step ready s i p = true := by
  obtain ⟨i,p,t,pos,le,a,b,states⟩ := bounded_lasso cover fit (fun j _ => d j)
  have full : run step (i+p) s = some t := by rw [run_append,a]; exact b
  have h := scan_valid step ready (i+p) s
  cases e : scan step ready (i+p) s with
  | exposed k u =>
    rw [e] at h
    obtain ⟨_,path,obs,_⟩ := h
    obtain ⟨v,hv,nr⟩ := d k
    exact (nr (Option.some.inj (hv.symm.trans path) ▸ obs)).elim
  | blocked k u =>
    rw [e] at h
    obtain ⟨_,path,stop,pre⟩ := h
    exact (blocked_not_diverges ⟨k,u,path,stop,fun j hj => pre j (by omega)⟩ d).elim
  | pending k u =>
    rw [e] at h
    obtain ⟨eq,path,_,_⟩ := h
    subst k
    have same : u = t := Option.some.inj (path.symm.trans full)
    subst u
    exact ⟨i,p,le,by simp [checkLoop,pos,e,a]⟩

/-- Network output readiness is decoded only from its literal port. -/
def portReady (q : Network.Config Site Input Exit State) : Bool :=
  match q.position with | .exit _ => true | .inlet _ _ => false

theorem portReady_iff (q : Network.Config Site Input Exit State) :
    portReady q = true ↔ Network.exposed q := by
  rcases q with ⟨p,s⟩
  cases p <;> simp [portReady,Network.exposed]

/-- Blockage at an internal inlet is a missing primitive transition,
not a successful terminal readout, even if an external exit label would
otherwise be a halt/capacity/error. -/
theorem network_blocked_inlet [DecidableEq Site]
    (c : Network.Circuit Site Input Output Exit State)
    {q : Network.Config Site Input Exit State}
    (internal : portReady q = false) (stop : Network.advance c q = none) :
    ∃ i p, q.position = .inlet i p ∧ (c.component i).cross p (q.retained i) = none := by
  rcases q with ⟨p,s⟩
  cases p with
  | exit x => simp [portReady] at internal
  | inlet i p =>
    refine ⟨i,p,rfl,?_⟩
    cases e : (c.component i).cross p (s i) with
    | none => rfl
    | some v => simp [Network.advance,e] at stop

/-- Network exit labels are preserved. Interpretation as true halt,
capacity exhaustion, depletion or fault is the chosen observation
function, not part of the progress classifier. -/
theorem exposed_label (q : Network.Config Site Input Exit State)
    (h : portReady q = true) : ∃ x, q.position = .exit x := by
  rcases q with ⟨p,s⟩
  cases p with
  | exit x => exact ⟨x,rfl⟩
  | inlet i p => simp [portReady] at h

/-! ## Tiny genuine cycle and fault examples

One persistent Boolean carries state. An inlet crossing flips it and
loops back to the inlet. The same inlet is visited each time, but a full
configuration repeats only after two visits. The external label (true
or false) remains distinct even though neither can step onward.
-/
namespace Examples
open Network

def toggle : Circuit Unit Unit Unit Bool Bool :=
  ⟨fun _ => ⟨fun _ old => some ((),!old)⟩,
   fun _ _ => .inlet () ()⟩

def start : Config Unit Unit Bool Bool := ⟨.inlet () (),fun _ => false⟩
def opposite : Config Unit Unit Bool Bool := ⟨.inlet () (),fun _ => true⟩

example : advance toggle start = some opposite := rfl
example : advance toggle opposite = some start := rfl
example : scan (advance toggle) portReady 2 start = .pending 2 start := rfl

theorem toggle_diverges : Diverges (advance toggle) (fun q => portReady q = true) start := by
  apply lasso_diverges
  refine ⟨0,2,start,by decide,rfl,rfl,?_⟩
  intro j lt
  have h : j = 0 ∨ j = 1 := by omega
  rcases h with rfl | rfl
  · exact ⟨start,rfl,by decide⟩
  · exact ⟨opposite,rfl,by decide⟩

def jam : Circuit Unit Unit Unit Bool Bool :=
  ⟨fun _ => ⟨fun _ _ => none⟩,fun _ _ => .inlet () ()⟩

example : scan (advance jam) portReady 2 start = .blocked 0 start := rfl

def exits (label : Bool) : Circuit Unit Unit Unit Bool Bool :=
  ⟨fun _ => ⟨fun _ old => some ((),old)⟩,fun _ _ => .exit label⟩

example (label : Bool) : scan (advance (exits label)) portReady 5 start =
    .exposed 1 ⟨.exit label,fun _ => false⟩ := rfl

end Examples

#print axioms Examples.toggle_diverges
#print axioms classify
#print axioms completes_not_blocked
#print axioms completes_not_diverges
#print axioms blocked_not_diverges
#print axioms lasso_diverges
#print axioms finite_collision
#print axioms bounded_lasso
#print axioms finite_diverges_iff
#print axioms scan_valid
#print axioms scan_classifies
#print axioms checkLoop_sound
#print axioms checkLoop_complete
#print axioms network_blocked_inlet
#print axioms exposed_label

end PriorArt.Progress
