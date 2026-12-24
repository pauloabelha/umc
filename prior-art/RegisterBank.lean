import RegisterCell

/-! The w-bit bank exposes a separate named READ/W0/W1 entrance per
bit. Its physical blueprint is made of w disjoint copies of the proved
cell; a call never crosses into another copy. Each read has a distinct
R0/R1 return at the selected bit; writes have separate completion ports.
This is bit-addressed storage, not a whole-word ISA controller. -/
namespace MarbleCore.RegisterBank
open PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy
  TypedElaboration FlatImport OneBarrelReceiptAdapter RegisterCell

def shiftPosition (k : Nat) : Position → Position
  | .inlet s p => .inlet (16*k+s) p
  | .exit p => .exit (4*k+p)

def shiftSite (k : Nat) (s : Site) : Site :=
  ⟨s.component,s.wires.map (shiftPosition k)⟩

def sitesAt (base : Nat) : Nat → List Site
  | 0 => []
  | n+1 => circuit.sites.map (shiftSite base) ++ sitesAt (base+1) n

def bankCircuit (w : Nat) : Circuit :=
  ⟨sitesAt 0 w,4*w⟩

@[simp] theorem sitesAt_length (base w : Nat) :
    (sitesAt base w).length = 16*w := by
  induction w generalizing base with
  | zero => rfl
  | succ w ih =>
    simp [sitesAt,circuit_size,ih]
    omega

@[simp] theorem bank_count (w : Nat) : (bankCircuit w).sites.length = 16*w :=
  sitesAt_length 0 w

theorem sitesAt_split (base pre post : Nat) :
    sitesAt base (pre+1+post) =
      sitesAt base pre ++ circuit.sites.map (shiftSite (base+pre)) ++
      sitesAt (base+pre+1) post := by
  induction pre generalizing base with
  | zero => simp [sitesAt, Nat.add_comm]
  | succ pre ih =>
    have eq : pre+1+1+post = (pre+1+post)+1 := by omega
    rw [eq,sitesAt,ih]
    simp only [sitesAt,List.append_assoc]
    rw [show base+1+pre=base+(pre+1) by omega]

def readyStateBank (bits : List Bool) : List Nat :=
  bits.flatMap readyState

@[simp] theorem readyState_size (b : Bool) : (readyState b).length = 16 := by cases b <;> rfl
@[simp] theorem readyStateBank_length (bits : List Bool) :
    (readyStateBank bits).length = 16*bits.length := by
  induction bits with
  | nil => rfl
  | cons b bs ih =>
    change (readyState b ++ readyStateBank bs).length = _
    simp [ih]
    omega

def liftConfig (pre post : List Bool) (s : Config) : Config :=
  ⟨shiftPosition pre.length s.pos,readyStateBank pre ++ s.state ++ readyStateBank post⟩

def liftEvent (k : Nat) (e : Event) : Event :=
  ⟨16*k+e.site,e.inlet,e.old,e.outlet,e.new,shiftPosition k e.next⟩

/-- Actual local site lookup in the generated disjoint frame. -/
theorem site_lookup (pre post : Nat) (i : Nat) (hi : i < 16) :
    (bankCircuit (pre+1+post)).sites[16*pre+i]? =
      (circuit.sites[i]?).map (shiftSite pre) := by
  change (sitesAt 0 (pre+1+post))[16*pre+i]? = _
  rw [sitesAt_split,List.append_assoc,List.getElem?_append_right]
  · rw [sitesAt_length,show 16*pre+i-16*pre=i by omega,List.getElem?_append_left]
    · simp [List.getElem?_map]
    · simpa [circuit_size] using hi
  · simp

/-- Ordinary list-state update at the selected physical address preserves
every bit of the left and right frames. -/
theorem state_lookup (pre post : List Bool) (s : Config) (hlen : s.state.length = 16)
    (i : Nat) (hi : i < 16) :
    (liftConfig pre post s).state[16*pre.length+i]? = s.state[i]? := by
  unfold liftConfig
  rw [List.append_assoc,List.getElem?_append_right]
  · rw [readyStateBank_length,show 16*pre.length+i-16*pre.length=i by omega,
      List.getElem?_append_left (by omega : i < s.state.length)]
  · simp

theorem state_update (pre post : List Bool) (s : Config) (hlen : s.state.length = 16)
    (i x : Nat) (hi : i < 16) :
    ((liftConfig pre post s).state.set (16*pre.length+i) x) =
      readyStateBank pre ++ (s.state.set i x) ++ readyStateBank post := by
  unfold liftConfig
  rw [List.append_assoc,List.set_append_right]
  · rw [readyStateBank_length,show 16*pre.length+i-16*pre.length=i by omega,
      List.set_append_left _ _ (by omega : i < s.state.length),List.append_assoc]
  · simp

/-- Actual one-step lifting. No caller chooses a remote cell at runtime;
the output of every leaf is shifted from its original fixed local wire. -/
theorem event_lift {s t : Config} {e : Event} (hlen : s.state.length = 16)
    (h : eventStep circuit s = some (e,t)) (pre post : List Bool) :
    eventStep (bankCircuit (pre.length+1+post.length)) (liftConfig pre post s) =
      some (liftEvent pre.length e,liftConfig pre post t) ∧ t.state.length = 16 := by
  rcases s with ⟨q,store⟩
  cases q with
  | exit p => simp [eventStep] at h
  | inlet i p =>
    simp only [eventStep] at h
    cases hs : circuit.sites[i]? with
    | none => simp [hs] at h
    | some site =>
      have iLt : i < 16 := by
        have := (List.getElem?_eq_some_iff.mp hs).choose
        rw [circuit_size] at this
        exact this
      cases ho : store[i]? with
      | none => simp [hs,ho] at h
      | some old =>
        cases hr : site.component.rows.find? (fun r => r.inlet == p && r.old == old) with
        | none => simp [hs,ho,hr] at h
        | some row =>
          cases hw : site.wires[row.outlet]? with
          | none => simp [hs,ho,hr,hw] at h
          | some dest =>
            simp [hs,ho,hr,hw] at h
            obtain ⟨rfl,rfl⟩ := h
            have sb := site_lookup pre.length post.length i iLt
            have ob := state_lookup pre post ⟨.inlet i p,store⟩ hlen i iLt
            have su := state_update pre post ⟨.inlet i p,store⟩ hlen i row.new iLt
            simp only [hs,Option.map_some] at sb
            refine ⟨?_,by simpa [List.length_set] using hlen⟩
            simp only [eventStep,liftConfig,shiftPosition]
            rw [sb]
            simp only [bind,Option.bind,shiftSite]
            simp only [liftConfig] at ob su
            rw [ob,ho]
            dsimp only
            rw [hr]
            simp only [List.getElem?_map,hw,Option.map_some]
            rw [su]
            rfl

theorem replay_lift {s f : Config} {es : List Event}
    (hlen : s.state.length = 16) (h : replay circuit es s = some f)
    (pre post : List Bool) :
    replay (bankCircuit (pre.length+1+post.length)) (es.map (liftEvent pre.length))
      (liftConfig pre post s) = some (liftConfig pre post f) := by
  induction es generalizing s with
  | nil =>
    simp [replay] at h
    subst f
    rfl
  | cons e es ih =>
    simp only [replay] at h
    cases z : checkEvent circuit e s with
    | none => simp [z] at h
    | some t =>
      obtain ⟨step,len⟩ := event_lift hlen (checkEvent_sound z).1 pre post
      have q := ih len (by simpa [z] using h)
      have a : checkEvent (bankCircuit (pre.length+1+post.length)) (liftEvent pre.length e)
          (liftConfig pre post s) = some (liftConfig pre post t) := by simp [checkEvent,step]
      simp [List.map_cons,replay,a,q]

@[simp] theorem liftReady (pre post : List Bool) (s : Config) :
    ready (liftConfig pre post s) = ready s := by
  rcases s with ⟨p,s⟩
  cases p <;> rfl

/-- Lift a successful local first exit to the actual disjoint register
netlist, preserving positive length and no premature exit. -/
theorem first_lift {s f : Config} {n : Nat} (hlen : s.state.length = 16)
    (h : FirstExit (advance circuit) (fun s => ready s = true) s f n)
    (pre post : List Bool) :
    FirstExit (advance (bankCircuit (pre.length+1+post.length)))
      (fun s => ready s = true) (liftConfig pre post s) (liftConfig pre post f) n := by
  -- Prove literal n-step execution for all prefixes via event-level lifting.
  have runLift : ∀ (k : Nat) (a b : Config), a.state.length = 16 →
      run (advance circuit) k a = some b →
      run (advance (bankCircuit (pre.length+1+post.length))) k (liftConfig pre post a) =
        some (liftConfig pre post b) := by
    intro k
    induction k with
    | zero =>
      intro a b _ eq
      have eq' := Option.some.inj eq
      subst b
      rfl
    | succ k ih =>
      intro a b len runh
      simp only [run] at runh
      cases z : eventStep circuit a with
      | none =>
        have hz : advance circuit a = none := by rw [← eventStep_project,z]; rfl
        simp [hz] at runh
      | some v =>
        rcases v with ⟨e,t⟩
        have hz : advance circuit a = some t := by rw [←eventStep_project,z]; rfl
        obtain ⟨target,hlen'⟩ := event_lift len z pre post
        have hs : advance (bankCircuit (pre.length+1+post.length))
            (liftConfig pre post a) = some (liftConfig pre post t) := by
          rw [←eventStep_project,target]; rfl
        have path := ih t b hlen' (by simpa [hz] using runh)
        simp [run,hs,path]
  refine ⟨h.positive,runLift _ _ _ hlen h.result,by simpa using h.finishReady,?_⟩
  intro j jp jl
  obtain ⟨t,path,nr⟩ := h.internal j jp jl
  exact ⟨liftConfig pre post t,runLift _ _ _ hlen path,by simpa using nr⟩

/-- Parameterized exact ready-bank frame, including all physical helper
lever states and both data replicas not being called. -/
theorem bank_honesty (pre post : List Bool) (old : Bool) (op : Operation) :
    let c := bankCircuit (pre.length+1+post.length)
    let s := liftConfig pre post (beginState old op)
    let f := liftConfig pre post (finishState old op)
    FirstExit (advance c) (fun s => ready s = true) s f (visits old op) ∧
    f.state = readyStateBank (pre ++ newBit old op :: post) ∧
    ∃ es, replay c es s = some f ∧ es.length = visits old op ∧
      senseCount es = perKind old op ∧ lineCount es = perKind old op ∧
      (es.map (fun e => cost (e.inlet == 1))).sum = chargedContacts old op := by
  dsimp only
  obtain ⟨first,es,rr,len,cs,cl,charged⟩ := honesty old op
  rw [flatten_exact] at first rr
  have size : (beginState old op).state.length = 16 := readyState_size old
  refine ⟨first_lift size first pre post,?_,es.map (liftEvent pre.length),
    replay_lift size rr pre post,by simpa using len,?_,?_,?_⟩
  · simp [liftConfig,finishState,readyStateBank,List.flatMap_append,List.append_assoc]
  · simpa [senseCount,List.filter_map,liftEvent,Function.comp_def] using cs
  · simpa [lineCount,List.filter_map,liftEvent,Function.comp_def] using cl
  · simpa [List.map_map,liftEvent,Function.comp_def] using charged

#print axioms sitesAt_split
#print axioms event_lift
#print axioms replay_lift
#print axioms first_lift
#print axioms bank_honesty
end MarbleCore.RegisterBank
