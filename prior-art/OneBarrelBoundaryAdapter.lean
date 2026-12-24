import OneBarrelReceiptAdapter

/-! Instruction checkpoints are not in general tree boundaries. The ALU
can be shared by unrelated instructions, and dispatch may return to an
inlet inside the same ancestor scope. A checker therefore accepts a
concrete Boolean checkpoint predicate and stops on its *first positive*
visit, without marking the source checkpoint as a terminal. -/
namespace PriorArt.OneBarrelReceiptAdapter
open Certificate HierarchicalReceipt ScopedHierarchy Common

def nextBoundaryReplay (c : Circuit) (boundary : Config → Bool) :
    List Event → Config → Option Config
  | [], _ => none
  | e::es,s => do
    let t ← checkEvent c e s
    if boundary t then
      if es.isEmpty then some t else none
    else nextBoundaryReplay c boundary es t

theorem nextBoundary_sound {c : Circuit} {boundary : Config → Bool}
    {es : List Event} {s f : Config}
    (h : nextBoundaryReplay c boundary es s = some f) :
    replay c es s = some f ∧
    FirstExit (advance c) (fun z => boundary z = true) s f es.length := by
  induction es generalizing s with
  | nil => simp [nextBoundaryReplay] at h
  | cons e es ih =>
    simp only [nextBoundaryReplay] at h
    cases ht : checkEvent c e s with
    | none => simp [ht] at h
    | some t =>
      have step := (checkEvent_sound ht).2
      cases hb : boundary t with
      | true =>
        cases es with
        | cons next tail => simp [ht,hb] at h
        | nil =>
          simp [ht,hb] at h
          subst f
          refine ⟨by simp [replay,ht],⟨by simp,?_,hb,?_⟩⟩
          · simp [run,step]
          · intro j pos lt
            simp only [List.length_cons,List.length_nil] at lt
            omega
      | false =>
        have tail := ih (by simpa [ht,hb] using h)
        refine ⟨by simp [replay,ht,tail.1],⟨by simp,?_,tail.2.finishReady,?_⟩⟩
        · simpa [run,step] using tail.2.result
        · intro j pos lt
          cases j with
          | zero => omega
          | succ j =>
            cases j with
            | zero => exact ⟨t,by simp [run,step],by simp [hb]⟩
            | succ j =>
              have less : j + 1 < es.length := by simp at lt; omega
              obtain ⟨u,hu,nready⟩ := tail.2.internal (j+1) (by omega) less
              exact ⟨u,by simpa [run,step] using hu,nready⟩

/-- Both the explicit hierarchical receipt and the independently checked
first-positive checkpoint trace must agree. The predicate is supplied by
the declared ISA/architecture, not taken from the checker result. -/
def checkNextBlueprint (b : TypedElaboration.Blueprint i o)
    (boundary : Config → Bool) (r : TreeReceipt) (s f : Config) : Bool :=
  nesting none r &&
  decide (checkTree (TypedElaboration.flatten b) (TypedElaboration.hierarchy b) r s = some f) &&
  decide (nextBoundaryReplay (TypedElaboration.flatten b) boundary
    (expand (eraseCalls r)) s = some f)

/-- The actual typed hierarchy trace reaches the first next declared
checkpoint (initial checkpoint allowed), and native one-barrel execution
refines it at its exact positive leaf count for *every* Delay stream.
All actual sites are matched, and exact modeled contact potential is
summed over the finite circuit without charging physical flight time. -/
theorem next_blueprint_metered {b : TypedElaboration.Blueprint i o}
    {boundary : Config → Bool} {r : TreeReceipt} {s f : Config} {x : Native}
    (checked : checkNextBlueprint b boundary r s f = true)
    (same : FullMatches (TypedElaboration.flatten b) s x)
    (d : Nat → Schedule) :
    let c := TypedElaboration.flatten b
    let es := expand (eraseCalls r)
    Checked c (TypedElaboration.hierarchy b) r s f ∧
    FirstExit (advance c) (fun z => boundary z = true) s f es.length ∧
    TypedElaboration.hierarchyReplay b es s = some f ∧
    ∃ y count, Metered c es d x y count ∧ FullMatches c f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) d es.length x = some y ∧
      ((List.range c.sites.length).map count).sum +
          ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =
        (es.map (fun e => cost (e.inlet == 1))).sum +
          ((List.range c.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  simp only [checkNextBlueprint,Bool.and_eq_true,decide_eq_true_eq] at checked
  have hs := (checkTree_sound checked.1.2).1
  obtain ⟨flat,first⟩ := nextBoundary_sound checked.2
  obtain ⟨y,count,mhist,m⟩ := replay_metered (flatten_shared b) flat same.1 d
  have len := (replay_length flat).trans same.2
  have total := sum_balance mhist (List.range (TypedElaboration.flatten b).sites.length)
  rw [actual_budget flat] at total
  exact ⟨hs,first,(TypedElaboration.replay_flatten b _ _).symm ▸ flat,
    y,count,mhist,⟨m,len⟩,metered_run mhist,total⟩

#print axioms nextBoundary_sound
#print axioms next_blueprint_metered
end PriorArt.OneBarrelReceiptAdapter
