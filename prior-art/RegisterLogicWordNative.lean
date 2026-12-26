import RegisterLogicWordTyped
import RippleNative

namespace MarbleCore.RegisterLogicWord
open PriorArt Certificate Common HierarchicalReceipt RippleSeries RippleMeter
  TypedElaboration OneBarrelReceiptAdapter

def arithmeticStart (n : Nat) (m : Mode) (a b : Operand) (c : Bool) : Config :=
  ⟨encodeEntry (enter (wordBlueprint (n+1) (by omega)) (publicArith (n+1) m c)),
    load (n+1) a b⟩

def arithmeticFinish (n : Nat) (m : Mode) (a b : Operand) (c : Bool) : Config :=
  ⟨.exit (terminal m (finalFlag (n+1) m a b c)),
    load (n+1) a (resultOperand (n+1) m a b c)⟩

/-- For either ADD or SUB in the exact same typed graph, recover the
    actual metered primitive trace and lift it to every native schedule,
    preserving the observed mode-specific carry/borrow terminal, all
    retained data, and every unfinished helper's residual debt. -/
theorem arithmetic_native (n : Nat) (m : Mode) (a b : Operand) (c : Bool)
    {x : Native}
    (same : FullMatches (flatten (wordBlueprint (n+1) (by omega))) (arithmeticStart n m a b c) x)
    (schedule : Nat → Schedule) :
    let graph := flatten (wordBlueprint (n+1) (by omega))
    let s := arithmeticStart n m a b c
    let f := arithmeticFinish n m a b c
    let steps := wordCost (n+1) m a b c
    FirstExit (advance graph) (fun s => ready s = true) s f steps ∧
    ∃ es y contacts, replay graph es s = some f ∧ Metered graph es schedule x y contacts ∧
      es.length = steps ∧ FullMatches graph f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire graph) schedule steps x = some y ∧
      ((List.range graph.sites.length).map contacts).sum +
        ((List.range graph.sites.length).map (fun i => debt (y.stages i 0))).sum =
      7*steps + ((List.range graph.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  let graph := flatten (wordBlueprint (n+1) (by omega))
  let steps := wordCost (n+1) m a b c
  let half := wordHalf (n+1) m a b c
  have met : meter graph steps (arithmeticStart n m a b c) =
      some ⟨arithmeticFinish n m a b c,half,half⟩ := by
    unfold graph steps half arithmeticStart arithmeticFinish
    rw [word_flatten,public_arith]
    exact word_meter _ _ _ _ _ _
  have first : FirstExit (advance graph) (fun s => ready s = true)
      (arithmeticStart n m a b c) (arithmeticFinish n m a b c) steps := by
    unfold graph steps arithmeticStart arithmeticFinish
    rw [word_flatten,public_arith]
    exact word_first _ _ _ _ _
  have sh := flatten_shared (wordBlueprint (n+1) (by omega))
  obtain ⟨es,replayed,len,charged⟩ := RippleNative.meter_events sh met
  change (es.map (fun e => cost (e.inlet == 1))).sum = 2*half+12*half at charged
  have charge : 2*half+12*half = 7*steps := room_cost _ _ _ _ _
  rw [charge] at charged
  obtain ⟨y,contacts,hist,matched⟩ := replay_metered sh replayed same.1 schedule
  have full : FullMatches graph (arithmeticFinish n m a b c) y :=
    ⟨matched,(replay_length replayed).trans same.2⟩
  have total := sum_balance hist (List.range graph.sites.length)
  rw [actual_budget replayed,charged] at total
  have executed := metered_run hist
  rw [len] at executed
  exact ⟨first,es,y,contacts,replayed,hist,len,full,executed,total⟩

theorem access_exit (a b a' b' : Bool) (op : Access) (e : Nat)
    (h : RegisterLogic.result a b (accessOp op) = (a',b',e)) :
    e < 8 ∨ e = 10 := by
  cases op <;> cases a <;> cases b <;> simp [accessOp,RegisterLogic.result] at h <;> omega

def accessStart (pre post : List PairState) (a b : Bool) (op : Access) : Config :=
  ⟨encodeEntry (enter (wordBlueprint (pre.length+1+post.length) (by omega))
      (publicAccess (pre.length+1+post.length) pre.length (by omega) op)),
    encodePairs pre ++ RegisterLogic.pairReady a b ++ encodePairs post⟩

def accessFinish (pre post : List PairState) (a' b' : Bool) (e : Nat) : Config :=
  ⟨externalExit pre.length (resultPort e),
    encodePairs pre ++ RegisterLogic.pairReady a' b' ++ encodePairs post⟩

/-- Every named typed per-digit read/write/logic operation actually uses
    that digit's retained RegCell pair in the same ADD/SUB word graph.
    All other digits and their caller-marker ready state are preserved. -/
theorem access_native (pre post : List PairState) (a b a' b' : Bool)
    (op : Access) (e : Nat) (h : RegisterLogic.result a b (accessOp op) = (a',b',e))
    {x : Native}
    (same : FullMatches (flatten (wordBlueprint (pre.length+1+post.length) (by omega))) (accessStart pre post a b op) x)
    (schedule : Nat → Schedule) :
    let n := pre.length+1+post.length
    let graph := flatten (wordBlueprint n (by omega))
    let s := accessStart pre post a b op
    let f := accessFinish pre post a' b' e
    let steps := RegisterLogic.visits a b (accessOp op)
    FirstExit (advance graph) (fun s => ready s = true) s f steps ∧
    ∃ es y contacts, replay graph es s = some f ∧ Metered graph es schedule x y contacts ∧
      es.length = steps ∧ FullMatches graph f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire graph) schedule steps x = some y ∧
      ((List.range graph.sites.length).map contacts).sum +
        ((List.range graph.sites.length).map (fun i => debt (y.stages i 0))).sum =
      RegisterLogic.chargedContacts a b (accessOp op) +
        ((List.range graph.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  let n := pre.length+1+post.length
  let graph := flatten (wordBlueprint n (by omega))
  let steps := RegisterLogic.visits a b (accessOp op)
  let half := RegisterLogic.perKind a b (accessOp op)
  have ext := access_exit a b a' b' op e h
  have met : meter graph steps (accessStart pre post a b op) =
      some ⟨accessFinish pre post a' b' e,half,half⟩ := by
    unfold graph steps half accessStart accessFinish
    rw [word_flatten, public_access]
    exact external_meter n pre post a b a' b' (accessOp op) e h ext
  have first : FirstExit (advance graph) (fun s => ready s = true)
      (accessStart pre post a b op) (accessFinish pre post a' b' e) steps := by
    unfold graph steps accessStart accessFinish
    rw [word_flatten,public_access]
    exact external_first pre post a b a' b' (accessOp op) e h ext
  have sh := flatten_shared (wordBlueprint n (by omega))
  obtain ⟨es,replayed,len,charged⟩ := RippleNative.meter_events sh met
  change (es.map (fun e => cost (e.inlet == 1))).sum = 2*half+12*half at charged
  have charge : 2*half+12*half = RegisterLogic.chargedContacts a b (accessOp op) := by
    unfold half RegisterLogic.chargedContacts
    omega
  rw [charge] at charged
  obtain ⟨y,contacts,hist,matched⟩ := replay_metered sh replayed same.1 schedule
  have full : FullMatches graph (accessFinish pre post a' b' e) y :=
    ⟨matched,(replay_length replayed).trans same.2⟩
  have total := sum_balance hist (List.range graph.sites.length)
  rw [actual_budget replayed,charged] at total
  have executed := metered_run hist
  rw [len] at executed
  exact ⟨first,es,y,contacts,replayed,hist,len,full,executed,total⟩

#print axioms arithmetic_native
#print axioms access_exit
#print axioms access_native
end MarbleCore.RegisterLogicWord
