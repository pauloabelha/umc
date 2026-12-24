import RegisterALUWordTyped

namespace MarbleCore.RegisterALUWord
open PriorArt Certificate Common HierarchicalReceipt RippleSeries RippleMeter
  TypedElaboration OneBarrelReceiptAdapter

/-- Every successful finite step run can be recovered as the literal
ordered primitive receipt. No hidden macro execution. -/
theorem capture_complete {c : Circuit} {s f : Config} {n : Nat}
    (h : run (advance c) n s = some f) :
    ∃ es, RegisterCell.capture c n s = some (es,f) := by
  induction n generalizing s with
  | zero =>
    have eq := Option.some.inj h
    subst f
    exact ⟨[],rfl⟩
  | succ n ih =>
    cases z : eventStep c s with
    | none =>
      have k : advance c s = none := by rw [←eventStep_project,z]; rfl
      simp [run,k] at h
    | some v =>
      rcases v with ⟨e,t⟩
      have k : advance c s = some t := by rw [←eventStep_project,z]; rfl
      obtain ⟨es,hs⟩ := ih (by simpa [run,k] using h)
      exact ⟨e::es,by simp [RegisterCell.capture,z,hs]⟩

theorem contacts_sum (es : List Event) :
    (es.map (fun e => cost (e.inlet == 1))).sum =
      2*es.length+10*RegisterCell.lineCount es := by
  induction es with
  | nil => rfl
  | cons e es ih =>
    by_cases h : e.inlet = 1 <;>
      simp [RegisterCell.lineCount, h, cost,
        MarbleRelay.OneBarrel.cost] at ih ⊢ <;> omega

/-- Literal receipt, exact endpoint, exact distinct call counts and
charged contacts for the complete word traversal. -/
theorem word_receipt (w : Nat) (a b : Operand) (c : Bool) :
    let graph := wordCircuit w
    let s : Config := ⟨entryAdd w c,load w a b⟩
    let f : Config := ⟨.exit (finalCarry w a b c).toNat,load w a (sumOperand w a b c)⟩
    ∃ es, replay graph es s = some f ∧ es.length = wordCost w a b c ∧
      RegisterCell.senseCount es = wordHalf w a b c ∧
      RegisterCell.lineCount es = wordHalf w a b c ∧
      (es.map (fun e => cost (e.inlet == 1))).sum = 14*wordHalf w a b c := by
  dsimp only
  have met := word_meter w w a b c
  obtain ⟨es,cap⟩ := capture_complete (meter_runs met)
  obtain ⟨rr,len⟩ := RegisterCell.capture_replays cap
  have mr := meter_replay rr
  rw [len] at mr
  have eq := Option.some.inj (met.symm.trans mr)
  simp only [Result.mk.injEq,true_and] at eq
  refine ⟨es,rr,len,eq.1.symm,eq.2.symm,?_⟩
  rw [contacts_sum,len,←half_cost,←eq.2]
  omega

/-- Whole-word dual-face contract on the generated typed blueprint. The
native room run retains all return-stage state across the entire word;
actual contacts plus end debt equal exact charge plus start debt. -/
theorem word_native (n : Nat) (a b : Operand) (c : Bool) {x : Native}
    (same : FullMatches (flatten (wordBlueprint (n+1) (by omega)))
      ⟨entryAdd (n+1) c,load (n+1) a b⟩ x)
    (schedule : Nat → Schedule) :
    let graph := flatten (wordBlueprint (n+1) (by omega))
    let s : Config := ⟨entryAdd (n+1) c,load (n+1) a b⟩
    let f : Config := ⟨.exit (finalCarry (n+1) a b c).toNat,
      load (n+1) a (sumOperand (n+1) a b c)⟩
    FirstExit (advance graph) (fun s => ready s = true) s f (wordCost (n+1) a b c) ∧
    ∃ es y contacts, Metered graph es schedule x y contacts ∧ es.length = wordCost (n+1) a b c ∧
      FullMatches graph f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire graph) schedule es.length x = some y ∧
      ((List.range graph.sites.length).map contacts).sum +
        ((List.range graph.sites.length).map (fun i => debt (y.stages i 0))).sum =
      14*wordHalf (n+1) a b c +
        ((List.range graph.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  obtain ⟨es,rr,len,_,_,charge⟩ := word_receipt (n+1) a b c
  rw [←word_flatten (n+1) (by omega)] at rr
  obtain ⟨y,count,hist,m⟩ := replay_metered
    (flatten_shared (wordBlueprint (n+1) (by omega))) rr same.1 schedule
  have hlen := (replay_length rr).trans same.2
  have total := sum_balance hist
    (List.range (flatten (wordBlueprint (n+1) (by omega))).sites.length)
  rw [actual_budget rr,charge] at total
  exact ⟨by rw [word_flatten]; exact word_first n a b c,es,y,count,hist,len,
    ⟨m,hlen⟩,metered_run hist,total⟩

/-- Every external word register operation also has a native one-barrel
refinement on the same word graph, with all other digits preserved. -/
theorem external_native (pre post : List PairState)
    (a b a' b' : Bool) (op : Cell) (e : Nat)
    (h : RegisterALU.result a b op = (a',b',e)) (ext : e < 8)
    {x : Native}
    (same : FullMatches
      (flatten (wordBlueprint (pre.length+1+post.length) (by omega)))
      ⟨externalEntry pre.length op,
        encodePairs pre ++ RegisterALU.pairReady a b ++ encodePairs post⟩ x)
    (schedule : Nat → Schedule) :
    let n := pre.length+1+post.length
    let graph := flatten (wordBlueprint n (by omega))
    let s : Config := ⟨externalEntry pre.length op,
      encodePairs pre ++ RegisterALU.pairReady a b ++ encodePairs post⟩
    let f : Config := ⟨externalExit pre.length e,
      encodePairs pre ++ RegisterALU.pairReady a' b' ++ encodePairs post⟩
    FirstExit (advance graph) (fun s => ready s = true) s f (RegisterALU.visits a b op) ∧
    ∃ es y contacts, Metered graph es schedule x y contacts ∧
      es.length = RegisterALU.visits a b op ∧ FullMatches graph f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire graph) schedule es.length x = some y ∧
      ((List.range graph.sites.length).map contacts).sum +
        ((List.range graph.sites.length).map (fun i => debt (y.stages i 0))).sum =
      RegisterALU.chargedContacts a b op +
        ((List.range graph.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  let n := pre.length+1+post.length
  have met := external_meter n pre post a b a' b' op e h ext
  obtain ⟨es,cap⟩ := capture_complete (meter_runs met)
  obtain ⟨rr,len⟩ := RegisterCell.capture_replays cap
  have mr := meter_replay rr
  rw [len] at mr
  have eq := Option.some.inj (met.symm.trans mr)
  simp only [Result.mk.injEq,true_and] at eq
  have charge : (es.map (fun e => cost (e.inlet == 1))).sum =
      RegisterALU.chargedContacts a b op := by
    rw [contacts_sum,len,←eq.2]
    simp [RegisterALU.visits,RegisterALU.chargedContacts]
    omega
  change replay (wordCircuit n) _ _ = _ at rr
  rw [←word_flatten n (by omega)] at rr
  obtain ⟨y,count,hist,m⟩ := replay_metered (flatten_shared (wordBlueprint n (by omega))) rr same.1 schedule
  have hlen := (replay_length rr).trans same.2
  have total := sum_balance hist (List.range (flatten (wordBlueprint n (by omega))).sites.length)
  rw [actual_budget rr,charge] at total
  exact ⟨by rw [word_flatten]; exact external_first pre post a b a' b' op e h ext,
    es,y,count,hist,len,⟨m,hlen⟩,metered_run hist,total⟩

#print axioms capture_complete
#print axioms contacts_sum
#print axioms word_receipt
#print axioms word_native
#print axioms external_native
end MarbleCore.RegisterALUWord
