import FlatImport
import OneBarrelReceiptAdapter

/-!
# S/L read-write register cell

All state resides at the 16 actual physical shared-switch sites.
Three synchronized pairs carry the data bit: R (0,1), W0 (8,9),
W1 (12,13). Each pair has a destructive branch input and a blind
line input. Auxiliary pairs at 2–7,10–11,14–15 route caller-specific
blind invocations, restoring themselves to one at every boundary.

Read restores R through its appropriate caller-return channel.
Write of the old value restores the addressed writer pair. Write of a
different value has already toggled the writer pair and traverses
blind toggles of both other data copies. No host state read or reset.
-/
namespace MarbleCore.RegisterCell
open PriorArt Certificate Common HierarchicalReceipt ScopedHierarchy
  TypedElaboration FlatImport OneBarrelReceiptAdapter

inductive Operation where
  | read
  | write0
  | write1
  deriving DecidableEq, Repr

def opCode : Operation → Fin 3
  | .read => 0
  | .write0 => 1
  | .write1 => 2

/-- Native integer port representation: 2*i + p is a leaf input;
32+j is external exit j. Every connection is static. -/
def routes : List (List Nat) :=
  [[1,9,2], [7,7,0], [15,5,6], [11,1,4],
   [33,9,10], [32,1,8], [21,13,14], [25,5,12],
   [17,5,18], [23,23,16], [35,21,22], [34,17,20],
   [13,29,26], [31,31,24], [35,29,30], [34,25,28]]

def positionCode (p : Nat) : Position :=
  if p < 32 then .inlet (p/2) (p%2) else .exit (p-32)

def circuit : Circuit :=
  ⟨routes.map (fun r => ⟨sl,r.map positionCode⟩),4⟩

theorem circuit_size : circuit.sites.length = 16 := by decide
theorem circuit_admissible : validSL circuit = true := by decide

def internalBlueprint : Blueprint 32 4 :=
  importValid circuit (by decide) circuit_admissible

/-- Public entries R, W0, W1. The lower layer's unrelated internal ports
are hidden. The boundary wrapper allocates no leaf instances. -/
def entryMap (p : Fin 3) : Fin 32 :=
  if p.val = 0 then 3 else if p.val = 1 then 19 else 27

def blueprint : Blueprint 3 4 :=
  .wrap internalBlueprint entryMap Sum.inr

set_option maxRecDepth 30000
set_option maxHeartbeats 2000000

/-- Restricting the external entry interface without changing exits
cannot change any internal primitive wiring. -/
theorem wrap_entry_only (b : Blueprint i o) (e : Fin j → Fin i) :
    flatten (.wrap b e Sum.inr) = flatten b := by
  unfold flatten
  congr 1
  apply congrArg List.ofFn
  funext s
  unfold flatSite
  congr 1
  apply congrArg List.ofFn
  funext p
  rw [destination]
  cases destination b s p <;> rfl

theorem flatten_exact : flatten blueprint = circuit := by
  rw [blueprint,wrap_entry_only]
  exact flatten_import circuit (by decide) circuit_admissible

theorem count_exact : count blueprint = 16 := by
  change count internalBlueprint = 16
  exact (imported_count 16 4 (by decide) _)


def bit (b : Bool) : Nat := b.toNat
def readyState (b : Bool) : List Nat :=
  [bit b,bit b,1,1,1,1,1,1,bit b,bit b,1,1,bit b,bit b,1,1]

def entry (op : Operation) : Position :=
  positionCode (entryMap (opCode op)).val

theorem enter_exact (op : Operation) :
    encodeEntry (enter blueprint (opCode op)) = entry op := by
  have eq := (balancedExpose 16 (by decide)).input_eq (entryMap (opCode op))
  change
    Position.inlet
      (enter (balancedExpose 16 (by decide)).blueprint (entryMap (opCode op))).1.val
      (enter (balancedExpose 16 (by decide)).blueprint (entryMap (opCode op))).2.val = _
  rw [eq.1,eq.2]
  cases op <;> decide

/-- Decodes the bit at any ready boundary; no use by the operational
transition. Three data pairs and all untouched helper bits are encoded
explicitly, not by a guessed macro result. -/
def newBit (old : Bool) : Operation → Bool
  | .read => old
  | .write0 => false
  | .write1 => true

def exitPort (old : Bool) : Operation → Nat
  | .read => old.toNat
  | .write0 => 2
  | .write1 => 3

def beginState (old : Bool) (op : Operation) : Config :=
  ⟨entry op,readyState old⟩
def finishState (old : Bool) (op : Operation) : Config :=
  ⟨.exit (exitPort old op),readyState (newBit old op)⟩

/-- Exact S and L calls; both counts are equal in this construction. -/
def perKind (old : Bool) : Operation → Nat
  | .read => 6
  | .write0 => if old then 9 else 4
  | .write1 => if old then 4 else 9

def visits (old : Bool) (op : Operation) : Nat := 2*perKind old op
def chargedContacts (old : Bool) (op : Operation) : Nat := 14*perKind old op

/-- Capture exactly n chronological primitive events from the explicit
flat circuit. The end state is derived by the table executor, not an
asserted operation specification. -/
def capture (c : Circuit) : Nat → Config → Option (List Event × Config)
  | 0,s => some ([],s)
  | n+1,s => do
    let (e,t) ← eventStep c s
    let (es,f) ← capture c n t
    return (e::es,f)

theorem capture_replays {c : Circuit} {n : Nat} {s f : Config} {es : List Event}
    (h : capture c n s = some (es,f)) :
    replay c es s = some f ∧ es.length = n := by
  induction n generalizing s es with
  | zero =>
    simp [capture] at h
    obtain ⟨rfl,rfl⟩ := h
    exact ⟨rfl,rfl⟩
  | succ n ih =>
    simp only [capture] at h
    cases z : eventStep c s with
    | none => simp [z] at h
    | some v =>
      rcases v with ⟨e,t⟩
      cases k : capture c n t with
      | none => simp [z,k] at h
      | some tail =>
        rcases tail with ⟨l,u⟩
        simp [z,k] at h
        obtain ⟨rfl,rfl⟩ := h
        have q := ih k
        have q' : checkEvent c e s = some t := by simp [checkEvent,z]
        exact ⟨by simp [replay,q',q.1],by simp [q.2]⟩

def senseCount (es : List Event) : Nat := (es.filter (fun e => e.inlet == 0)).length
def lineCount (es : List Event) : Nat := (es.filter (fun e => e.inlet == 1)).length

def audit (old : Bool) (op : Operation) : Bool :=
  let initial := beginState old op
  let final := finishState old op
  check circuit ⟨initial,final,visits old op⟩ &&
    match capture circuit (visits old op) initial with
    | none => false
    | some (es,f) =>
      decide (f = final) &&
      decide (senseCount es = perKind old op) &&
      decide (lineCount es = perKind old op) &&
      decide ((es.map (fun e => cost (e.inlet == 1))).sum = chargedContacts old op)

theorem audited (old : Bool) (op : Operation) : audit old op = true := by
  cases old <;> cases op <;> decide +kernel

/-- Concrete transition preserves every non-data lever's ready value.
All six cases have exact first exit and exact distinct entrance counts;
the timeline is the literal primitive trace. -/
theorem honesty (old : Bool) (op : Operation) :
    FirstExit (advance (flatten blueprint)) (fun s => ready s = true)
      (beginState old op) (finishState old op) (visits old op) ∧
    ∃ es, replay (flatten blueprint) es (beginState old op) = some (finishState old op) ∧
      es.length = visits old op ∧
      senseCount es = perKind old op ∧ lineCount es = perKind old op ∧
      (es.map (fun e => cost (e.inlet == 1))).sum = chargedContacts old op := by
  rw [flatten_exact]
  have h := audited old op
  simp only [audit,Bool.and_eq_true] at h
  have first := check_sound h.1
  cases z : capture circuit (visits old op) (beginState old op) with
  | none => simp [z] at h
  | some v =>
    rcases v with ⟨es,f⟩
    simp only [z,Bool.and_eq_true,decide_eq_true_eq] at h
    have rr := capture_replays z
    have eq := h.2.1.1.1
    subst f
    exact ⟨first,es,rr.1,rr.2,h.2.1.1.2,h.2.1.2,h.2.2⟩

/-- Sequential external use can begin at any declared input. Only the
control token is relaunched; no retained bit is initialized between
operations. Hence a second operation starts at exactly the new ready
state reached by the previous operation. -/
theorem two_calls (old : Bool) (op next : Operation) :
    run (advance (flatten blueprint)) (visits old op) (beginState old op) =
      some (finishState old op) ∧
    run (advance (flatten blueprint)) (visits (newBit old op) next)
      ⟨entry next,(finishState old op).state⟩ =
      some (finishState (newBit old op) next) :=
  ⟨(honesty old op).1.result,(honesty (newBit old op) next).1.result⟩

/-- Adversarial helper scheduling is inherited from the checked Gate 0
adapter. The actual number of contacts plus final outstanding debt
equals chargedContacts plus initial debt; no schedule-independent
claim is made about mechanical travel time or raw unamortized contacts. -/
theorem native_honesty (old : Bool) (op : Operation) {x : Native}
    (same : FullMatches (flatten blueprint) (beginState old op) x)
    (schedule : Nat → Schedule) :
    let c := flatten blueprint
    ∃ es y contact, Metered c es schedule x y contact ∧
      es.length = visits old op ∧ FullMatches c (finishState old op) y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) schedule es.length x = some y ∧
      ((List.range c.sites.length).map contact).sum +
        ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =
      chargedContacts old op +
        ((List.range c.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  obtain ⟨_,es,rr,len,_,_,charged⟩ := honesty old op
  obtain ⟨y,cnt,hist,m⟩ := replay_metered (flatten_shared blueprint) rr same.1 schedule
  have hlen := (replay_length rr).trans same.2
  have total := sum_balance hist (List.range (flatten blueprint).sites.length)
  rw [actual_budget rr,charged] at total
  exact ⟨es,y,cnt,hist,len,⟨m,hlen⟩,metered_run hist,total⟩

#print axioms flatten_exact
#print axioms count_exact
#print axioms enter_exact
#print axioms capture_replays
#print axioms audited
#print axioms honesty
#print axioms two_calls
#print axioms native_honesty
end MarbleCore.RegisterCell
