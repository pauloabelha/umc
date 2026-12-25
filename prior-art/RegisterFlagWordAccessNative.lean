import RegisterFlagWordAccess
import RegisterFlagWordNative

namespace MarbleCore.RegisterFlagWord
open PriorArt Certificate Common HierarchicalReceipt RippleSeries RippleMeter
  TypedElaboration OneBarrelReceiptAdapter

/-- External register access retains every other digit and all actual
    native helper residuals of the same bidirectional word graph. -/
theorem access_native (pre post : List PairState) (a b a' b' : Bool)
    (op : Cell) (e : Nat) (h : RegisterFlagLogic.result a b op = (a',b',e)) (ext : e < 8)
    {x : Native} (same : FullMatches (wordCircuit (pre.length+1+post.length))
      ⟨externalEntry pre.length op,encodePairs pre ++ RegisterFlagLogic.pairReady a b ++ encodePairs post⟩ x)
    (schedule : Nat → Schedule) :
    let graph := wordCircuit (pre.length+1+post.length)
    let s : Config := ⟨externalEntry pre.length op,encodePairs pre ++ RegisterFlagLogic.pairReady a b ++ encodePairs post⟩
    let f : Config := ⟨externalExit pre.length e,encodePairs pre ++ RegisterFlagLogic.pairReady a' b' ++ encodePairs post⟩
    let steps := RegisterFlagLogic.visits a b op
    FirstExit (advance graph) (fun s => ready s = true) s f steps ∧
    ∃ es y contacts, replay graph es s = some f ∧ Metered graph es schedule x y contacts ∧
      es.length = steps ∧ FullMatches graph f y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire graph) schedule steps x = some y ∧
      ((List.range graph.sites.length).map contacts).sum +
        ((List.range graph.sites.length).map (fun i => debt (y.stages i 0))).sum =
      7*steps + ((List.range graph.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  let n := pre.length+1+post.length
  have charge : 2*RegisterFlagLogic.perKind a b op+12*RegisterFlagLogic.perKind a b op =
      7*RegisterFlagLogic.visits a b op := by
    unfold RegisterFlagLogic.visits
    omega
  exact ⟨external_first pre post a b a' b' op e h ext,
    native_from_meter n (by dsimp [n]; omega) _ _ _ _ (external_meter n pre post a b a' b' op e h ext)
      charge same schedule⟩

#print axioms access_native
end MarbleCore.RegisterFlagWord
