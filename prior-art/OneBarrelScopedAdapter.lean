import OneBarrelReceiptAdapter

/-! A CPU instruction can end at an inlet (the next instruction).
It must not be modeled as a whole-machine exit merely to accommodate
an external-terminal checker. This variant uses the actual named scope. -/
namespace PriorArt.OneBarrelReceiptAdapter
open Certificate HierarchicalReceipt ScopedHierarchy

theorem blueprint_scoped_metered {b : TypedElaboration.Blueprint i o}
    {p : Path} {r : TreeReceipt} {s f : Config} {x : Native}
    (checked : checkTree (TypedElaboration.flatten b) (TypedElaboration.hierarchy b)
      (.call p r) s = some f)
    (same : FullMatches (TypedElaboration.flatten b) s x)
    (d : Nat → Schedule) :
    let c := TypedElaboration.flatten b
    let es := expand (eraseCalls r)
    (∃ sub, atPath (TypedElaboration.hierarchy b) p = some sub ∧
      Common.FirstExit (advance c) (fun z => inside (leaves sub) z = false) s f es.length) ∧
    TypedElaboration.hierarchyReplay b es s = some f ∧
    ∃ y count, Metered c es d x y count ∧ FullMatches c f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) d es.length x = some y ∧
      ((List.range c.sites.length).map count).sum +
          ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =
        (es.map (fun e => cost (e.inlet == 1))).sum +
          ((List.range c.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  have checkedProof := checkTree_sound checked
  have flat : replay (TypedElaboration.flatten b) (expand (eraseCalls r)) s = some f := by
    rw [← expand_exact]
    exact checkedProof.2
  have first : ∃ sub, atPath (TypedElaboration.hierarchy b) p = some sub ∧
      Common.FirstExit (advance (TypedElaboration.flatten b))
        (fun z => inside (leaves sub) z = false) s f (expand (eraseCalls r)).length := by
    cases checkedProof.1 with
    | call scope _ done => exact ⟨_,scope,done⟩
  obtain ⟨y,count,mhist,m⟩ := replay_metered (flatten_shared b) flat same.1 d
  have len := (replay_length flat).trans same.2
  have total := sum_balance mhist (List.range (TypedElaboration.flatten b).sites.length)
  rw [actual_budget flat] at total
  exact ⟨first,(TypedElaboration.replay_flatten b _ _).symm ▸ flat,
    y,count,mhist,⟨m,len⟩,metered_run mhist,total⟩

#print axioms blueprint_scoped_metered
end PriorArt.OneBarrelReceiptAdapter
